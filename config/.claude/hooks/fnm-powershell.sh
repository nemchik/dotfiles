#!/usr/bin/env bash
# PreToolUse hook for the PowerShell tool. The tool runs pwsh -NoProfile, and
# CLAUDE_ENV_FILE cannot carry PATH to PowerShell on Windows (see
# docs/adr/0002). Prepend the shared fnm setup (fnm.ps1, next to the PowerShell
# profile) to each command, with one fnm env cache per session (none if the
# input has no session id, or one with characters other than letters, digits
# and dashes, since it goes into a PowerShell string).
# Needs jq; without fnm or jq the command runs unchanged.
command -v fnm >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0
jq -c '
    .tool_input as $in
    | (if ((.session_id // "") | test("^[A-Za-z0-9-]+$") | not) then ""
        else " -EnvCache (Join-Path ([IO.Path]::GetTempPath()) \"claude-fnm-" + .session_id + ".ps1\")" end) as $cacheArg
    | ("& { $f = Join-Path (Split-Path $PROFILE) \"fnm.ps1\"; if (Test-Path -LiteralPath $f) { & $f" + $cacheArg + " } }\n") as $prefix
    | {
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            updatedInput: ($in + { command: ($prefix + $in.command) })
        }
    }
'
