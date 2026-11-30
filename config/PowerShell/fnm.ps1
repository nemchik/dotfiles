# fnm setup shared by the PowerShell profile and Claude Code's PowerShell hook
# (~/.claude/hooks/fnm-powershell.sh). The POSIX twin is config/.fnmrc.
#
# Run it with `&`, not dot-sourced: everything it sets is global or an
# environment variable, so its own variables stay out of the caller's scope.
#
# -EnvCache: a file that keeps this session's fnm env. The hook passes one per
# Claude session, so its calls share one fnm_multishells folder instead of
# creating a new one per call. Passing it also marks a hook call, which skips
# the slow write of the variables as Windows user variables (the profile does it).
param([string]$EnvCache)

if (-not (Get-Command fnm -ErrorAction SilentlyContinue)) { return }

$fnmVars = @{
    FNM_COREPACK_ENABLED            = "true"
    FNM_RESOLVE_ENGINES             = "true"
    FNM_VERSION_FILE_STRATEGY       = "recursive"
    COREPACK_ENABLE_DOWNLOAD_PROMPT = "0"
}
foreach ($name in $fnmVars.Keys) {
    Set-Item -Path "env:$name" -Value $fnmVars[$name]
    # The profile also keeps them as user variables; the hook skips the slow registry write.
    if (-not $EnvCache) { [Environment]::SetEnvironmentVariable($name, $fnmVars[$name], "User") }
}

$multishellLine = '\$env:FNM_MULTISHELL_PATH = "(.+)"'
$fnmEnv = $null
if ($EnvCache -and (Test-Path -LiteralPath $EnvCache)) {
    $fnmEnv = Get-Content -LiteralPath $EnvCache
    # Rebuild the cache if its multishell folder has been cleaned up.
    if (-not ((($fnmEnv -join "`n") -match $multishellLine) -and (Test-Path -LiteralPath $Matches[1]))) {
        $fnmEnv = $null
    }
}
if (-not $fnmEnv) {
    $fnmEnv = fnm env --use-on-cd --shell powershell
    # fnm env sets PATH to a full value. The cache keeps only the multishell
    # folder, put in front of whatever PATH a later call starts with.
    if ($EnvCache -and (($fnmEnv -join "`n") -match $multishellLine)) {
        $fnmEnv = @("`$env:PATH = `"$($Matches[1])$([IO.Path]::PathSeparator)`" + `$env:PATH") +
            ($fnmEnv | Where-Object { $_ -notmatch '^\$env:PATH = ' })
        # Two first calls can race to write it; either copy is fine.
        try { Set-Content -LiteralPath $EnvCache -Value $fnmEnv -ErrorAction Stop } catch { }
    }
}
$fnmEnv | Out-String | Invoke-Expression

# use-on-cd only fires on cd, so also switch for a shell that starts in a repo.
fnm use --install-if-missing --silent-if-unchanged *> $null
# A fresh install is only picked up by the next call, so switch again.
fnm use --silent-if-unchanged *> $null

# npm comes from corepack, which follows devEngines.packageManager. Once per
# Node install; Node 25+ no longer bundles corepack, so install it first.
$isCorepackNpm = {
    $npm = (Get-Command npm -ErrorAction SilentlyContinue).Source
    $npm -and (Select-String -Quiet -SimpleMatch corepack -LiteralPath $npm)
}
if (-not (& $isCorepackNpm)) {
    # A missing command errors before *> $null applies, so check first.
    $has = { param($name) [bool](Get-Command $name -ErrorAction SilentlyContinue) }
    if (-not (& $has corepack) -and (& $has npm)) { npm install --global corepack *> $null }
    if (& $has corepack) { corepack enable npm *> $null }
    if (-not (& $isCorepackNpm)) {
        Write-Warning "fnm.ps1: could not set up corepack's npm for Node $(node -v 2> $null); npm stays at the bundled version."
    }
}

# Don't hand fnm's exit codes to whatever runs next (the hook's command).
$global:LASTEXITCODE = $null
