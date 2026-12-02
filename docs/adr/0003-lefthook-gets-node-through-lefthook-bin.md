# lefthook hooks get Node through a `LEFTHOOK_BIN` wrapper, not a per-repo `rc`

Each repo used to turn on `rc: ~/.lefthookrc` in an untracked `lefthook-local.yml`. lefthook writes `rc` into the hook scripts when it installs them, and every worktree shares those scripts. A linked worktree has no untracked `lefthook-local.yml`, so the first hook it runs rewrites the shared hooks without the `rc` line, and the next run in the main checkout puts it back. A hook that runs without `rc` uses the Node of whatever ran git. That can be a shell in another repo, so `npm` fails `devEngines`. Git hooks do not "inherit the right Node".

Instead, a user-level variable `LEFTHOOK_BIN` points at a wrapper, `config/lefthook/bin.sh`, linked to `~/.config/lefthook/bin.sh`. Every lefthook hook script runs `LEFTHOOK_BIN` before it looks for lefthook anywhere else. The wrapper:

1. Sources `~/.fnmrc` in the folder git runs the hook from, which is the worktree root, so the hook gets that worktree's Node in an fnm multishell of its own.
2. Unsets `LEFTHOOK_BIN`.
3. Runs `lefthook` from PATH, as the hook script tries first, then the repo's `node_modules/.bin/lefthook`: the worktree's own, else the main worktree's, because `post-checkout` in a new worktree runs before anything installs `node_modules` there. If none exists, it fails with lefthook's own message.

On Windows, `setup.ps1` sets `LEFTHOOK_BIN` once as a Windows user variable so every process that runs git sees it. `config/.profile` exports it on Linux and macOS. `config/.lefthookrc` and the per-repo `lefthook-local.yml` files go away.

## Considered Options

- **Commit `rc` to each repo's `lefthook.yml`:** puts personal setup into shared work repos.
- **Keep the per-repo `rc` and set `LEFTHOOK_NO_AUTO_INSTALL`:** stops worktrees rewriting the hooks, but turns off hook syncing everywhere, needs lefthook 2.2.4 or later, and still needs a file in each repo.
- **Copy `lefthook-local.yml` into new worktrees** (`.worktreeinclude` or a wrapper around `git worktree add`): `post-checkout` runs inside `git worktree add`, before any copy.
- **A user-level lefthook config or an rc variable:** lefthook has neither. Its only config sources are the repo's own files, `extends`, `remotes` and `LEFTHOOK_CONFIG`, and `rc` exists only in the hook script.
- **Detecting when a hook runs in another repo than the shell's:** not needed, because the wrapper always switches to the hook folder's Node.

## Consequences

- `LEFTHOOK_BIN` has to reach whatever runs git. macOS GUI git clients don't read `.profile`, so their hooks run on the default Node.
- Running `lefthook run` by hand, outside a hook script, skips the wrapper and uses the shell's Node.
- Hook output starts with fnm's `Using Node vX` line whenever the hook's Node differs from the caller's.
- Each hook run makes an `fnm_multishells` folder that is never cleaned up, like the shells in ADR 0002.
- Hooks still holding the old `rc` line keep working, since the line skips a missing file, until `lefthook install` rewrites them.
- Husky needs no change. Husky 9 sources `~/.config/husky/init.sh` on every hook run, not at install time. A fresh worktree of a husky repo has no hooks until `npm install` generates `.husky/_`.
- In Claude Code's Bash tool, `cd` inside a `( … )` subshell used to switch the whole session's Node. ADR 0004 gives the subshell its own multishell.
