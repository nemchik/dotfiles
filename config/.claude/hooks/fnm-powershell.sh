#!/usr/bin/env bash
# PreToolUse hook for the PowerShell tool. The tool runs pwsh -NoProfile, and
# CLAUDE_ENV_FILE cannot carry PATH to PowerShell on Windows (see
# docs/adr/0002). Prepend the shared fnm setup (fnm.ps1, next to the PowerShell
# profile) to each command, without its output: errors would repeat on every
# command. The Bash hook shows them when a session starts, and cd shows fnm's.
# Needs jq; without fnm or jq the command runs unchanged.
command -v fnm >/dev/null 2>&1 || exit 0
command -v jq >/dev/null 2>&1 || exit 0
jq -c '
    "& { $f = Join-Path (Split-Path $PROFILE) \"fnm.ps1\"; if (Test-Path -LiteralPath $f) { & $f *> $null } }\n" as $prefix
    | {
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            updatedInput: (.tool_input | .command = $prefix + .command)
        }
    }
'
