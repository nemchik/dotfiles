# Claude Code's tools get Node from shared fnm files, and npm from corepack

Repos pin Node and npm exactly in `devEngines` (`runtime` with `onFail: error`, `packageManager` with `onFail: warn`) and keep a matching `.nvmrc`. Claude Code's Bash and PowerShell tools kept running the fnm default Node, because neither loads the shell setup a terminal does, so npm refused to run.

fnm setup now lives in one POSIX file, `config/.fnmrc` (linked to `~/.fnmrc`), and one PowerShell file, `config/PowerShell/fnm.ps1`. Each sets the fnm variables for the current shell only, evaluates `fnm env --use-on-cd` with fnm's `cd` hook as shipped (in bash, behind the wrapper of ADR 0004), switches to the starting folder's version if it is installed, and enables corepack's `npm` and `pnpm` shims on a Node that has its bundled `npm`.

- **Bash tool:** Claude Code sources `~/.bashrc` in a non-interactive shell and snapshots the result, but the snapshot keeps only functions, aliases and PATH and drops every other exported variable. `.bashrc` loads `~/.dotfilesrc` (ADR 0009), which sources `~/.fnmrc` above its interactive check, so the snapshot carries fnm's `cd` alias and function. Without `FNM_MULTISHELL_PATH` that alias fails on every `cd`, so a SessionStart hook (`config/.claude/hooks/fnm-bash.sh`) sources `~/.fnmrc` in the folder the session starts in and overwrites `CLAUDE_ENV_FILE`, which Claude Code sources before each Bash command, with four values: `FNM_MULTISHELL_PATH`, `FNM_VERSION_FILE_STRATEGY`, `COREPACK_ENABLE_DOWNLOAD_PROMPT` and a PATH prefix for that same multishell folder. fnm's defaults cover the rest. Claude Code drops every backslash when it loads that file, escaped or not, so the hook takes the multishell folder from PATH, where Git Bash writes it with forward slashes.
- **PowerShell tool:** it runs `pwsh -NoProfile`, and nothing makes it load a profile. A PreToolUse hook (`config/.claude/hooks/fnm-powershell.sh`) prepends a line that runs `fnm.ps1`, so each call gets its own `fnm_multishells` folder.
- **Git hooks:** `~/.config/husky/init.sh` only sources `~/.fnmrc`. lefthook hooks get Node through a `LEFTHOOK_BIN` wrapper instead (ADR 0003).
- **npm:** fnm installs the npm bundled with each Node (npm 11 on Node 24), and npm cannot switch itself. Corepack's shims (`corepack enable npm pnpm`) follow `devEngines.packageManager` per project. Node 25 and later don't bundle corepack, so the setup runs `npm install --global corepack` first when it is missing. `COREPACK_ENABLE_DOWNLOAD_PROMPT=0` stops corepack asking before it downloads an npm version, which a tool without a terminal could not answer.

Amended 2026-12-24:

- **Bash hook:** it kept other hooks' lines in `CLAUDE_ENV_FILE`. Reopened because Claude Code gives each hook its own file.
- **Installing a missing Node at shell start:** reopened because a failed install held up every shell start for about 30 seconds and said nothing.
- **`FNM_COREPACK_ENABLED` and `FNM_RESOLVE_ENGINES`:** reopened because the first makes `fnm install` fail on Node 25 and later, which have no corepack, and the second is fnm's default.
- **PowerShell env cache:** reopened because it took a third of `fnm.ps1` and made parallel calls switch Node under each other.

## Considered Options

- **`CLAUDE_ENV_FILE` for PowerShell:** PowerShell receives only plain assignments, and on Windows none whose value contains `/` or `\`, so neither PATH nor `FNM_MULTISHELL_PATH` can reach it. Bash uses it (above), alongside fnm's `cd` alias from the snapshot, so Node still switches on `cd`.
- **Writing the fnm variables as Windows user variables** from the PowerShell profile: every process started afterwards inherits them, though only shells that run the fnm setup use them, and that setup already sets them for itself. The registry write also slowed each profile load.
- **Turning off the PowerShell tool** (`CLAUDE_CODE_USE_POWERSHELL_TOOL=0`): no hook needed, but loses the tool.
- **`npm install --global npm@x` into each Node install:** two repos on the same Node can pin different npm versions.

## Consequences

- When a repo's Node isn't installed, a new shell runs fnm's default Node and shows fnm's error; `fnm install` fixes it. A `cd` there changes folder, shows the error and keeps the current Node; a terminal first asks whether to install it. In bash that `cd` fails, so `cd <repo> && npm test` stops there; in PowerShell it goes on.
- In a Claude session, the Bash hook passes that error to Claude at each SessionStart. The PowerShell hook hides it and the corepack warning, because it runs before every command.
- Commands that target another folder without changing into it (`git -C`, `npm --prefix`) use the current folder's Node.
- In PowerShell only `cd` switches; `Set-Location` and `Push-Location` don't.
- The corepack step runs when a shell starts, not on `cd`. A `cd` to an installed Node without corepack's shims keeps its bundled npm until a shell starts there: the next PowerShell call, or the next Bash session.
- A session's Bash calls share one `fnm_multishells` folder, so parallel calls in different repos can switch Node under each other.
- The Bash hook runs at each SessionStart (start, resume, `/clear`, compaction), in the current folder at that moment, and Bash's corepack step runs only then. Each run makes a fresh multishell. The file must not grow from run to run: Claude Code on Windows refuses to run Bash commands when it gets too long.
- The Bash hook writes nothing without `CLAUDE_ENV_FILE`, `~/.fnmrc` or fnm. The Bash tool then runs the snapshot's PATH, whose fnm `cd` alias fails.
- The PowerShell hook needs `jq`; without it, PowerShell commands run on the default Node. Setup installs `jq` on every platform, so the package lists stay the same everywhere.
- The `FNM_*` and `COREPACK_ENABLE_DOWNLOAD_PROMPT` Windows user variables that earlier profiles wrote stay until removed by hand. Remove `FNM_COREPACK_ENABLED` if it is still `true`: it brings back the failing install on Node 25 and later.
- `settings.json` is tracked for the hook, so the personal preferences in it (plugins, theme, notifications) are tracked too, and changes Claude Code writes to it show up as diffs.
- Claude Code matches permission rules against the rewritten PowerShell command, which starts with the fnm line, so a prefix rule such as `PowerShell(git status:*)` may no longer match.
- A PowerShell command that has to start with `using`, `param(...)` or `#requires` fails to parse once the fnm line is in front of it. Put such code in a script file and run that.
- If corepack can't be set up (installing it or `corepack enable` fails), the setup warns and tries again at the next shell start or PowerShell call.
- The `fnm_multishells` folders are not cleaned up: one per shell, SessionStart and PowerShell call.
