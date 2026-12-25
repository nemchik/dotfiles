# Moves a home folder set up before December 2026 to the current layout. Delete both migrate scripts once every machine is done.
# In each clone, before pulling:
# 1. git fetch
# 2. Windows (PowerShell 7): git show origin/main:migrate.ps1 | Out-String | Invoke-Expression
#    Linux or WSL: git show origin/main:migrate.sh | bash
#    If Windows and WSL share the clone, run both.
# 3. If it printed an error, stop. Otherwise check the settings it printed, then: git checkout -- config/.gitconfig
# 4. git pull --autostash
# 5. Windows: ./setup.ps1. Linux or WSL: ./setup.sh symlinks

$gitconfig = Get-Item "$HOME/.gitconfig" -Force -ErrorAction SilentlyContinue
if ($gitconfig.Target -like "*\config\.gitconfig") {
    $shared = git config --blob HEAD:config/.gitconfig --list
    if (!$shared) { throw "Not in the clone, or it was already pulled. Nothing was changed. Your settings may be in 'git stash list'." }
    $settings = git config --file $gitconfig.FullName --list | Where-Object { $_ -cnotin $shared }
    $gitconfig.Delete()
    New-Item $gitconfig.FullName | Out-Null
    foreach ($setting in $settings) {
        $key, $value = $setting -split "=", 2
        git config --file $gitconfig.FullName --add $key $value
    }
    git config --file $gitconfig.FullName --list
}
Get-Item "$HOME/.gitattributes", "$HOME/.lefthookrc" -Force -ErrorAction SilentlyContinue | Where-Object Target -like "*\config\.*" | Remove-Item
