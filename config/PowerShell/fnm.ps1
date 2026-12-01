# fnm setup shared by the PowerShell profile and Claude Code's PowerShell hook
# (~/.claude/hooks/fnm-powershell.sh). The POSIX twin is config/.fnmrc.
#
# Run it with `&`, not dot-sourced: everything it sets is global or an
# environment variable, so its own variables stay out of the caller's scope.
#
# -EnvCache: a file that keeps this session's fnm env. The hook passes one per
# Claude session, so its calls share one fnm_multishells folder instead of
# creating a new one per call.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingInvokeExpression', '', Justification = 'fnm env prints PowerShell code that sets the session environment')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingEmptyCatchBlock', '', Justification = 'the env-cache write can race; either copy is fine')]
param([string]$EnvCache)

if (-not (Get-Command fnm -ErrorAction SilentlyContinue)) { return }

$nodeVars = @{
    FNM_COREPACK_ENABLED            = "true"
    FNM_RESOLVE_ENGINES             = "true"
    FNM_VERSION_FILE_STRATEGY       = "recursive"
    COREPACK_ENABLE_DOWNLOAD_PROMPT = "0"
}
foreach ($name in $nodeVars.Keys) {
    Set-Item -Path "env:$name" -Value $nodeVars[$name]
}

$multishellPattern = '\$env:FNM_MULTISHELL_PATH = "(.+)"'
$fnmEnv = $null
if ($EnvCache -and (Test-Path -LiteralPath $EnvCache)) {
    $fnmEnv = Get-Content -LiteralPath $EnvCache
    # Rebuild the cache if its multishell folder has been cleaned up.
    if (-not ((($fnmEnv -join "`n") -match $multishellPattern) -and (Test-Path -LiteralPath $Matches[1]))) {
        $fnmEnv = $null
    }
}
if (-not $fnmEnv) {
    $fnmEnv = fnm env --use-on-cd --shell powershell
    # fnm env sets PATH to a full value. The cache keeps only the multishell
    # folder, put in front of whatever PATH a later call starts with.
    if ($EnvCache -and (($fnmEnv -join "`n") -match $multishellPattern)) {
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
    $hasCommand = { param($name) [bool](Get-Command $name -ErrorAction SilentlyContinue) }
    if (-not (& $hasCommand corepack) -and (& $hasCommand npm)) { npm install --global corepack *> $null }
    if (& $hasCommand corepack) { corepack enable npm *> $null }
    if (-not (& $isCorepackNpm)) {
        Write-Warning "fnm.ps1: could not set up corepack's npm for Node $(node -v 2> $null); npm stays at the bundled version."
    }
}

# Don't hand fnm's exit codes to whatever runs next (the hook's command).
$global:LASTEXITCODE = $null
