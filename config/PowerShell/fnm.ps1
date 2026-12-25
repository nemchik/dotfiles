# fnm setup shared by the PowerShell profile and Claude Code's PowerShell hook
# (~/.claude/hooks/fnm-powershell.sh). The POSIX twin is config/.fnmrc.
#
# Run it with `&`, not dot-sourced: everything it sets is global or an
# environment variable, so its own variables stay out of the caller's scope.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingInvokeExpression', '', Justification = 'fnm env prints PowerShell code that sets the session environment')]
param()

if (-not (Get-Command fnm -ErrorAction SilentlyContinue)) { return }

$env:FNM_VERSION_FILE_STRATEGY = "recursive"
$env:COREPACK_ENABLE_DOWNLOAD_PROMPT = "0"
fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression

# fnm env already switched to this folder's Node, but says nothing if it isn't
# installed. This shows fnm's error; without a terminal on stdout, fnm doesn't
# stop to ask whether to install it.
fnm use --silent-if-unchanged > $null

# npm and pnpm come from corepack, which follows devEngines.packageManager.
# Once per Node install; Node 25+ no longer bundles corepack, so install it
# first. Look beside npm, since PATH can hold an older Node's corepack.
$npm = (Get-Command npm -ErrorAction SilentlyContinue).Source
if ($npm -and -not (Select-String -Quiet -SimpleMatch corepack -LiteralPath $npm)) {
    $corepack = Join-Path (Split-Path $npm) "corepack"
    if (-not (Test-Path -LiteralPath $corepack)) { npm install --global corepack *> $null }
    if (Test-Path -LiteralPath $corepack) { corepack enable npm pnpm *> $null }
    if (-not (Select-String -Quiet -SimpleMatch corepack -LiteralPath $npm)) {
        Write-Warning "fnm.ps1: could not set up corepack for Node $(node -v); npm stays at the bundled version."
    }
}

# Don't hand fnm's exit codes to whatever runs next (the hook's command).
$global:LASTEXITCODE = $null
