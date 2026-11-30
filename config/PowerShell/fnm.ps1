# fnm setup shared by the PowerShell profile and Claude Code's PowerShell hook
# (~/.claude/hooks/fnm-powershell.sh). The POSIX twin is config/.fnmrc.
#
# -EnvCache: a file that keeps this session's fnm env. The hook passes one per
# Claude session, so its calls share one fnm_multishells folder instead of
# creating a new one per call.
param([string]$EnvCache)

if (-not (Get-Command fnm -ErrorAction SilentlyContinue)) { return }

$env:FNM_COREPACK_ENABLED = "true"
$env:FNM_RESOLVE_ENGINES = "true"
$env:FNM_VERSION_FILE_STRATEGY = "recursive"
$env:COREPACK_ENABLE_DOWNLOAD_PROMPT = "0"

if (-not $EnvCache) {
    $fnmEnv = fnm env --use-on-cd --shell powershell
}
elseif (Test-Path -LiteralPath $EnvCache) {
    $fnmEnv = Get-Content -LiteralPath $EnvCache
}
else {
    # fnm env sets PATH to a full value. The cache keeps only the multishell
    # folder, put in front of whatever PATH a later call starts with.
    $fnmEnv = fnm env --use-on-cd --shell powershell
    $multishell = ($fnmEnv | Select-String '^\$env:FNM_MULTISHELL_PATH = "(.+)"').Matches[0].Groups[1].Value
    $fnmEnv = @("`$env:PATH = `"$multishell$([IO.Path]::PathSeparator)`" + `$env:PATH") +
        ($fnmEnv | Where-Object { $_ -notmatch '^\$env:PATH = ' })
    Set-Content -LiteralPath $EnvCache -Value $fnmEnv
}
$fnmEnv | Out-String | Invoke-Expression

# use-on-cd only fires on cd, so also switch for a shell that starts in a repo.
fnm use --install-if-missing --silent-if-unchanged *> $null
# A fresh install is only picked up by the next call, so switch again.
fnm use --silent-if-unchanged *> $null

# npm comes from corepack, which follows devEngines.packageManager. Once per
# Node install; Node 25+ no longer bundles corepack, so install it first.
$npm = (Get-Command npm -ErrorAction SilentlyContinue).Source
if (-not ($npm -and (Select-String -Quiet -SimpleMatch corepack -LiteralPath $npm))) {
    if (-not (Get-Command corepack -ErrorAction SilentlyContinue)) { npm install --global corepack *> $null }
    corepack enable npm *> $null
}

# Don't hand fnm's exit codes to whatever runs next (the hook's command).
$global:LASTEXITCODE = $null
