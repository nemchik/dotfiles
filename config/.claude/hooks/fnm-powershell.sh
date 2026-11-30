#!/usr/bin/env bash
# PreToolUse hook for the PowerShell tool. The tool runs pwsh -NoProfile, and
# CLAUDE_ENV_FILE cannot carry PATH to PowerShell on Windows (see
# docs/adr/0002). Prepend the shared fnm setup (fnm.ps1, next to the PowerShell
# profile) to each command, with one fnm env cache per session.
# Needs jq; without fnm or jq the command runs unchanged.
command -v fnm >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0
jq -c '
    .tool_input as $in
    | ("claude-fnm-" + .session_id + ".ps1") as $cacheName
    | ("$__fnmPs1 = Join-Path (Split-Path $PROFILE) \"fnm.ps1\"; "
        + "if (Test-Path -LiteralPath $__fnmPs1) { . $__fnmPs1 -EnvCache (Join-Path ([IO.Path]::GetTempPath()) \"" + $cacheName + "\") }\n") as $prefix
    | {
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            updatedInput: ($in + { command: ($prefix + $in.command) })
        }
    }
'
