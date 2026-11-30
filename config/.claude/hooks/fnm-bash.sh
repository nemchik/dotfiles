#!/usr/bin/env bash
# SessionStart hook for the Bash tool. The tool's shell snapshot keeps the
# functions, aliases and PATH that ~/.bashrc sets up through ~/.fnmrc, but drops
# every other exported variable, so fnm's cd alias fails without
# FNM_MULTISHELL_PATH (see docs/adr/0002). Run ~/.fnmrc in the hook's folder and
# write its variables to CLAUDE_ENV_FILE, which Claude Code sources before each
# Bash command.
# Without CLAUDE_ENV_FILE, ~/.fnmrc or fnm, it does nothing.
[[ -n "${CLAUDE_ENV_FILE:-}" && -f "${HOME}/.fnmrc" ]] || exit 0

path_before="${PATH}"
# Hook stdout becomes session context, so keep it quiet.
# shellcheck source=/dev/null
. "${HOME}/.fnmrc" >/dev/null
# ~/.fnmrc may have put a script-installed fnm on PATH, so check after it.
command -v fnm >/dev/null 2>&1 || exit 0
# ~/.fnmrc only prepends to PATH; if it didn't, write nothing rather than a bad PATH.
[[ "${PATH}" == *"${path_before}" && "${PATH}" != "${path_before}" ]] || exit 0

{
    # Keep in step with the exports in ~/.fnmrc.
    for name in $(compgen -e | grep '^FNM_') COREPACK_ENABLE_DOWNLOAD_PROMPT; do
        printf 'export %s=%q\n' "${name}" "${!name}"
    done
    # What ~/.fnmrc put in front of PATH: this multishell and a script-installed fnm.
    # shellcheck disable=SC2016 # ${PATH} expands when the file is sourced.
    printf 'export PATH=%q"${PATH}"\n' "${PATH%"${path_before}"}"
} >>"${CLAUDE_ENV_FILE}"
