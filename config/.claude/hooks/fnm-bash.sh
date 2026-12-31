#!/usr/bin/env bash
# SessionStart hook for the Bash tool. The tool's shell snapshot keeps the
# functions, aliases and PATH that ~/.bashrc sets up through ~/.dotfilesrc and
# ~/.fnmrc, but drops every other exported variable, so fnm's cd alias fails
# without FNM_MULTISHELL_PATH (see docs/adr/0002). Run ~/.fnmrc in the hook's
# folder and write what the tool needs to CLAUDE_ENV_FILE, which Claude Code
# sources before each Bash command.
[[ -n "${CLAUDE_ENV_FILE:-}" && -f "${HOME}/.fnmrc" ]] || exit 0

path_before="${PATH}"
# Hook stdout becomes session context, so Claude sees a switch from fnm's
# default Node, or fnm's error when the repo's Node isn't installed.
# shellcheck source=/dev/null
. "${HOME}/.fnmrc" 2>&1

# fnm env puts its multishell first on PATH, with /bin except on Windows.
multishell="${PATH%%:*}"
[[ "${multishell}" == */fnm_multishells/* ]] || exit 0

# Overwrite: SessionStart fires again on resume, /clear and compaction with the
# same file, and each hook has a file of its own. Claude Code drops backslashes
# when it loads the file, so take the multishell from PATH, which has none.
cat >"${CLAUDE_ENV_FILE}" <<EOF
export FNM_MULTISHELL_PATH='${multishell%/bin}'
export FNM_VERSION_FILE_STRATEGY='${FNM_VERSION_FILE_STRATEGY}'
export COREPACK_ENABLE_DOWNLOAD_PROMPT='${COREPACK_ENABLE_DOWNLOAD_PROMPT}'
export PATH='${PATH%"${path_before}"}'"\${PATH}"
EOF
