# A `cd` in a subshell gets its own fnm multishell

A shell's fnm multishell is a link that fnm's `cd` hook re-points with `fnm use`. A bash subshell inherits the parent's `FNM_MULTISHELL_PATH`, so `(cd <repo> && …)` re-points the parent's link, and the parent and everything after it run on that repo's Node. In Claude Code's Bash tool this switches the whole session's Node. A subshell looks isolated, so the switch goes unnoticed: on 2026-11-30 it made another repo's git hooks run on the wrong Node and hid a failure (#23).

`~/.fnmrc` now wraps fnm's `cd` hook in bash. The first `cd` in a shell whose `$BASH_SUBSHELL` is deeper than the level where its current multishell was made creates a new multishell for that subshell, then runs fnm's hook as shipped, with its output on stderr so `dir=$(cd <repo> && pwd)` gets only the path. This covers every kind of subshell: `( … )`, `$( … )`, pipeline stages and `&` jobs. Later `cd`s in the same subshell reuse its multishell, and a nested subshell gets its own. Terminals get the fix too, and the Bash tool gets it through its snapshot of `~/.bashrc`.

Amended 2026-12-24: the wrapper no longer puts the new multishell on the parent's Node first. Reopened because fnm's hook picks a version on every `cd`, so that Node was replaced straight away.

## Considered Options

- **Only document it in ADR 0002:** nothing to build, but the failure stays hidden, and a note doesn't change how commands get written.
- **A new multishell for each Bash tool call:** this targets parallel calls (ADR 0002), not subshells. A subshell inside one call still shares that call's link, and Node would stop carrying over from a `cd` in one call to the next.
- **Removing the subshell's multishell when it exits:** needs a `trap … EXIT`, which would overwrite the command's own EXIT trap or be overwritten by it.

## Consequences

- Each subshell that runs `cd` leaves one more `fnm_multishells` link, never cleaned up, like the shells in ADR 0002. A loop over many repos leaves one per repo.
- When the `cd` fails or the target's Node isn't installed, the subshell runs fnm's default Node, not the parent's.
- If fnm can't make the multishell, the `cd` can still switch the parent's Node.
- Parallel Bash tool calls in different repos still share one multishell (ADR 0002); this ADR doesn't change that.
- PowerShell is unaffected: `& { … }` runs in the same process, where `cd` already moves the caller, and a child `pwsh -NoProfile` has no fnm `cd` hook.
- A shell without `$BASH_VERSION`, such as dash, doesn't get the wrapper. Git hooks don't either: husky's `init.sh` and lefthook's `bin.sh` source `~/.fnmrc`, but husky runs the hook in a new `sh` process and `bin.sh` hands over to lefthook with `exec`, so functions and aliases don't reach the hook's commands.
