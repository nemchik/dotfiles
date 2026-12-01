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

# PATH first, as in the hook script, then the repo's npm install: this
# worktree's, else the main worktree's, since post-checkout in a new worktree
# runs before anything installs node_modules there.
if command -v lefthook >/dev/null 2>&1; then
    exec lefthook "$@"
fi
for worktree in "$(git rev-parse --show-toplevel)" "$(git worktree list --porcelain | sed -n '1s/^worktree //p')"; do
    if [ -x "${worktree}/node_modules/.bin/lefthook" ]; then
        exec "${worktree}/node_modules/.bin/lefthook" "$@"
    fi
done

# lefthook's own message from its hook script.
echo "Can't find lefthook in PATH"
echo "ERROR: Operation is aborted due to lefthook settings."
echo "Make sure lefthook is available in your environment and re-try."
echo "To skip these checks use --no-verify git argument or set LEFTHOOK=0 env variable."
exit 1
