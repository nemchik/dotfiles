# A `cd` in a subshell gets its own fnm multishell

A shell's fnm multishell is a link that fnm's `cd` hook re-points with `fnm use`. A bash subshell inherits the parent's `FNM_MULTISHELL_PATH`, so `(cd <repo> && …)` re-points the parent's link, and the parent and everything after it run on that repo's Node. In Claude Code's Bash tool this switches the whole session's Node. A subshell looks isolated, so the switch goes unnoticed: on 2026-11-30 it made another repo's git hooks run on the wrong Node and hid a failure (#23).

`~/.fnmrc` now wraps fnm's `cd` hook in bash. The first `cd` in a shell whose `$BASH_SUBSHELL` is deeper than the level where its current multishell was made creates a new multishell for that subshell, puts it on the parent's Node (fnm links a new multishell to its default), then runs fnm's hook as shipped. This covers every kind of subshell: `( … )`, `$( … )`, pipeline stages and `&` jobs. Later `cd`s in the same subshell reuse its multishell, and a nested subshell gets its own. Since `~/.fnmrc` is shared, terminals get the fix too, and the Bash tool gets it through its snapshot of `~/.bashrc`, which keeps the wrapper function.

## Considered Options

- **Only document it in ADR 0002:** nothing to build, but the failure stays hidden, and a note doesn't change how commands get written.
- **A new multishell for each Bash tool call:** this targets parallel calls (ADR 0002), not subshells. A subshell inside one call still shares that call's link, and Node would stop carrying over from a `cd` in one call to the next.
- **Removing the subshell's multishell when it exits:** needs a `trap … EXIT`, which would overwrite the command's own EXIT trap or be overwritten by it.

## Consequences

- Each subshell that runs `cd` leaves one more `fnm_multishells` link, never cleaned up, like the shells in ADR 0002. A loop over many repos leaves one per repo.
- If the subshell's multishell can't be created, the `cd` still happens without a Node switch: the subshell keeps the parent's Node and prints a warning to stderr. The parent's Node never changes.
- Parallel Bash tool calls in different repos still share one multishell (ADR 0002); this ADR doesn't change that.
- PowerShell is unaffected: `& { … }` runs in the same process, where `cd` already moves the caller, and a child `pwsh -NoProfile` has no fnm `cd` hook.
- A plain POSIX `sh` such as dash has no `$BASH_VERSION`, so the wrapper isn't set up there. On Git for Windows, `sh` is bash in POSIX mode, so the shells that husky's `init.sh` and lefthook's `bin.sh` run in get the wrapper too, and a `cd` in a subshell there no longer switches the hook's Node.
- If the new multishell can't be put on the parent's Node, the subshell starts on fnm's default and a warning goes to stderr.
