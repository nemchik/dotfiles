#!/usr/bin/env sh
# lefthook's hook scripts run "$LEFTHOOK_BIN" before they look anywhere else
# for lefthook. Setup points LEFTHOOK_BIN here, so every hook runs on the Node
# that fnm resolves for the worktree git runs it in (docs/adr/0003).

# Git runs hooks from the worktree root, so fnm switches to that worktree's Node.
if [ -f "${HOME}/.fnmrc" ]; then
    # shellcheck source=/dev/null
    . "${HOME}/.fnmrc"
fi

# lefthook itself must not find its way back here.
unset LEFTHOOK_BIN

# The same order the hook script uses: PATH, then the repo's own install.
if command -v lefthook >/dev/null 2>&1; then
    exec lefthook "$@"
fi
local_bin="$(git rev-parse --show-toplevel)/node_modules/.bin/lefthook"
if [ -x "${local_bin}" ]; then
    exec "${local_bin}" "$@"
fi

# lefthook's own message from its hook script.
echo "Can't find lefthook in PATH"
echo "ERROR: Operation is aborted due to lefthook settings."
echo "Make sure lefthook is available in your environment and re-try."
echo "To skip these checks use --no-verify git argument or set LEFTHOOK=0 env variable."
exit 1
