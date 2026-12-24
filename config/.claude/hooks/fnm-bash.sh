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
multishell_before="${FNM_MULTISHELL_PATH:-}"
# Hook stdout becomes session context, so keep it quiet.
# shellcheck source=/dev/null
. "${HOME}/.fnmrc" >/dev/null
# ~/.fnmrc may have put a script-installed fnm on PATH, so check after it.
command -v fnm >/dev/null 2>&1 || exit 0
# Write nothing unless fnm env made a new multishell (one inherited from the
# terminal that started Claude Code doesn't count) and only prepended to PATH.
[[ -n "${FNM_MULTISHELL_PATH:-}" && "${FNM_MULTISHELL_PATH}" != "${multishell_before}" ]] || exit 0
[[ "${PATH}" == *"${path_before}" && "${PATH}" != "${path_before}" ]] || exit 0

# What ~/.fnmrc put in front of PATH: this multishell and a script-installed fnm.
path_prefix="${PATH%"${path_before}"}"
# Keep in step with the exports in ~/.fnmrc.
mapfile -t names < <(compgen -e | grep '^FNM_')
names+=(COREPACK_ENABLE_DOWNLOAD_PROMPT)
# A ' can't be escaped without a backslash, which Claude Code drops (below).
for name in "${names[@]}" path_prefix; do
    [[ "${!name}" != *\'* ]] || exit 0
done

# SessionStart fires again on resume, /clear and compaction, with the same file.
# Keep only what this hook didn't write: repeated blocks grow until Claude Code
# on Windows refuses to run Bash commands.
kept=""
if [[ -f "${CLAUDE_ENV_FILE}" ]]; then
    kept="$(grep -Ev "^export ((FNM_[A-Z_]+|COREPACK_ENABLE_DOWNLOAD_PROMPT)='|PATH='[^']*fnm_multishells)" "${CLAUDE_ENV_FILE}")"
fi

{
    [[ -z "${kept}" ]] || printf '%s\n' "${kept}"
    # Claude Code drops backslashes when it loads the file, even escaped ones, so
    # write Windows paths with forward slashes and quote with single quotes.
    for name in "${names[@]}"; do
        value="${!name}"
        if [[ "${value}" == *\\* ]] && command -v cygpath >/dev/null 2>&1; then
            value="$(cygpath -m "${value}")"
        fi
        printf "export %s='%s'\n" "${name}" "${value}"
    done
    printf "export PATH='%s'\"\${PATH}\"\n" "${path_prefix}"
} >"${CLAUDE_ENV_FILE}"
