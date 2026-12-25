# Moves a Windows machine set up before December 2026 to the current layout. Safe to run twice.
# Delete this file once every machine is migrated.
#
# In PowerShell 7, from this clone:
# 1. If you haven't pulled yet: git fetch; git checkout origin/main -- migrate.ps1
# 2. ./migrate.ps1
# 3. git pull --rebase --autostash
# 4. ./setup.ps1

Set-Location $PSScriptRoot
$gitconfig = Join-Path $env:USERPROFILE ".gitconfig"
$pulled = !(Test-Path config/.gitconfig)

# Links into this repo that setup no longer makes. After a pull they point to nothing, and Git fails on a broken ~/.gitconfig link.
$old_links = ".gitconfig", ".gitattributes", ".lefthookrc" |
    ForEach-Object { Get-Item -LiteralPath (Join-Path $env:USERPROFILE $_) -Force -ErrorAction SilentlyContinue } |
    Where-Object { $_.LinkType -and @($_.Target)[0] -like "*\config\$($_.Name)" }
$linked = $old_links.Name -contains ".gitconfig"

# Tools wrote this machine's Git settings through the link, so they are uncommitted edits to config/.gitconfig.
$edits = $linked -and !$pulled -and (git status --porcelain -- config/.gitconfig)
if ($edits) {
    git stash push --message "old ~/.gitconfig" -- config/.gitconfig
    if ($LASTEXITCODE) { throw "Could not stash config/.gitconfig, so nothing was changed." }
}

$old_links | Remove-Item -Force -Verbose
if (!$linked) { return }
New-Item -ItemType File -Path $gitconfig | Out-Null

if ($pulled) {
    # The pull that broke Git stashed those edits, then lost track of the stash. List the newest lost one again.
    # It can be from an earlier pull if this one had no edits, so the settings need a look.
    $edits = (git fsck --no-reflogs --unreachable 2>$null) -replace '^unreachable \w+ ' |
        git log --stdin --no-walk -1 --format=%H --grep='^On .*: autostash$' -- config/.gitconfig
    if ($edits) { git stash store --message "autostash lost by git pull" $edits }
}

if ($edits) {
    $shared = git config --blob 'stash@{0}^:config/.gitconfig' --list
    git config --blob 'stash@{0}:config/.gitconfig' --list | Where-Object { $_ -cnotin $shared } | ForEach-Object {
        $key, $value = $_ -split "=", 2
        git config --file $gitconfig --add $key $value
    }
    Write-Output "Copied these settings to $gitconfig; check them. 'git stash list' still has all the edits."
    git config --file $gitconfig --list
}
