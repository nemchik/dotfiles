# Moves a Windows home set up before December 2026 to the current layout. Safe to run twice.
# migrate.sh does the same on Linux and WSL. Delete both once every machine is migrated.
#
# In each clone of this repo (on Windows, use PowerShell 7):
# 1. If you haven't pulled yet: git fetch; git -c core.autocrlf=input checkout origin/main -- migrate.ps1 migrate.sh
# 2. On Windows: ./migrate.ps1. On Linux and WSL: ./migrate.sh. If both use this clone, run both before going on.
# 3. git pull --rebase --autostash
# 4. On Windows: ./setup.ps1. On Linux and WSL: ./setup.sh symlinks

Set-Location $PSScriptRoot
$old = "config/.gitconfig"
$gitconfig = Join-Path $env:USERPROFILE ".gitconfig"
$links = ".gitconfig", ".gitattributes", ".lefthookrc" |
    ForEach-Object { Get-Item -LiteralPath (Join-Path $env:USERPROFILE $_) -Force -ErrorAction SilentlyContinue } |
    Where-Object { $_.LinkType -and @($_.Target)[0] -like "*\config\$($_.Name)" }

if ($links.Name -contains ".gitconfig") {
    $new = New-TemporaryFile
    $env:GIT_CONFIG_GLOBAL = $new # Git fails if the old ~/.gitconfig link is broken
    try {
        # Tools wrote this machine's settings through the link: as edits, or as a new file if that was after the pull.
        git diff --quiet HEAD -- $old
        if ($LASTEXITCODE) {
            git stash push --message autostash -- $old
            if ($LASTEXITCODE) { throw "Could not stash $old, so nothing was changed." }
        }
        if ((Test-Path $old) -and !(git ls-files $old)) { Copy-Item $old $new }

        # Take the edits from the newest stash that has them: the one above, or one that a pull or the other script made.
        $stash = @(git for-each-ref --format='%(objectname)' refs/stash) +
            ((git fsck --no-reflogs --unreachable 2>$null) -replace '^unreachable \w+ ') |
            git log --stdin --no-walk -1 --format=%H --grep='^On .*: autostash$' -- $old
        if ($stash) {
            if ($stash -ne (git rev-parse --quiet --verify refs/stash)) { git stash store --message autostash $stash }
            $shared = git config --blob "${stash}^:$old" --list
            git config --blob "${stash}:$old" --list | Where-Object { $_ -cnotin $shared } | ForEach-Object {
                $key, $value = $_ -split "=", 2
                git config --file $new --add $key $value
            }
        }
    }
    finally { Remove-Item Env:GIT_CONFIG_GLOBAL }

    Remove-Item -LiteralPath $gitconfig -Force
    Move-Item $new $gitconfig
    Write-Output "These settings are now in ~/.gitconfig; check them. 'git stash list' may still have the original edits."
    git config --file $gitconfig --list
}
$links | Where-Object Name -ne ".gitconfig" | Remove-Item -Force -Verbose
