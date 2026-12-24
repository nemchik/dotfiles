# Claude Code's tools get Node from shared fnm files, and npm from corepack

Repos pin Node and npm exactly in `devEngines` (`runtime` with `onFail: error`, `packageManager` with `onFail: warn`) and keep a matching `.nvmrc`. Claude Code's Bash and PowerShell tools kept running the fnm default Node, because neither loads the shell setup a terminal does, so npm refused to run.

fnm setup now lives in one POSIX file, `config/.fnmrc` (linked to `~/.fnmrc`), and one PowerShell file, `config/PowerShell/fnm.ps1`. Each sets the fnm variables for the current shell only, evaluates `fnm env --use-on-cd` with fnm's `cd` hook as shipped, switches to the starting folder's version with `--install-if-missing`, and makes sure the active Node's `npm` is corepack's shim.

- **Bash tool:** Claude Code sources `~/.bashrc` in a non-interactive shell and snapshots the result, but the snapshot keeps only functions, aliases and PATH and drops every other exported variable. `.bashrc` sources `~/.fnmrc` above its interactive check, so the snapshot carries fnm's `cd` alias and function. Without `FNM_MULTISHELL_PATH` that alias fails on every `cd`, so a SessionStart hook (`config/.claude/hooks/fnm-bash.sh`) sources `~/.fnmrc` in the folder the session starts in and writes to `CLAUDE_ENV_FILE`, which Claude Code sources before each Bash command: exports of the `FNM_*` variables and `COREPACK_ENABLE_DOWNLOAD_PROMPT`, and a PATH prefix for that same multishell folder. A session's Bash calls share that one folder, and fnm's `cd` hook switches it. Claude Code drops every backslash when it loads that file, escaped or not, so the hook writes Windows paths with forward slashes (`cygpath -m`) inside single quotes.
- **PowerShell tool:** it runs `pwsh -NoProfile`, and nothing makes it load a profile. A PreToolUse hook (`config/.claude/hooks/fnm-powershell.sh`) prepends a line that runs `fnm.ps1` with a per-session env cache, so a session reuses one `fnm_multishells` folder. fnm's PowerShell output sets PATH to a full value, so the cache replaces that line with one that puts the multishell folder in front of each call's own PATH.
- **Git hooks:** `~/.config/husky/init.sh` only sources `~/.fnmrc`. lefthook hooks get Node through a `LEFTHOOK_BIN` wrapper instead (ADR 0003).
- **npm:** fnm installs the npm bundled with each Node (npm 11 on Node 24), and npm cannot switch itself. Corepack's `npm` shim (`corepack enable npm`) follows `devEngines.packageManager` per project. Node 25 and later don't bundle corepack, so the setup runs `npm install --global corepack` first when it is missing. `COREPACK_ENABLE_DOWNLOAD_PROMPT=0` stops corepack asking before it downloads an npm version, which a tool without a terminal could not answer.

## Considered Options

- **`CLAUDE_ENV_FILE` for PowerShell:** PowerShell receives only plain assignments, and on Windows none whose value contains `/` or `\`, so neither PATH nor `FNM_MULTISHELL_PATH` can reach it. Bash uses it (above), alongside fnm's `cd` alias from the snapshot, so Node still switches on `cd`.
- **Writing the fnm variables as Windows user variables** from the PowerShell profile: every process started afterwards inherits them, though only shells that run the fnm setup use them, and that setup already sets them for itself. The registry write also slowed each profile load.
- **Turning off the PowerShell tool** (`CLAUDE_CODE_USE_POWERSHELL_TOOL=0`): no hook needed, but loses the tool.
- **Own `cd` functions with `--install-if-missing`:** fnm has no environment variable for it. fnm's hook is used as shipped instead. In bash, a wrapper runs before it to give a subshell its own multishell (ADR 0004).
- **`npm install --global npm@x` into each Node install:** two repos on the same Node can pin different npm versions.

## Consequences

- In Claude's tools, `cd` into a repo whose Node isn't installed fails with fnm's error (no prompt without a terminal); `fnm install` fixes it. A terminal prompts instead.
- Commands that target another folder without changing into it (`git -C`, `npm --prefix`) use the current folder's Node.
- In PowerShell only `cd` switches; `Set-Location` and `Push-Location` don't.
- The corepack npm step runs when a shell starts, not on `cd`. A `cd` to an installed Node that never had `corepack enable npm` keeps its bundled npm until a shell starts there: the next PowerShell call, or the next Bash session.
- A session's PowerShell calls share one `fnm_multishells` folder, and so do its Bash calls, so parallel calls in different repos can switch Node under each other. A `cd` inside a bash subshell no longer does: the subshell gets its own multishell (ADR 0004).
- The hook runs at each SessionStart (start, resume, `/clear`, compaction), in the current folder at that moment, and Bash's corepack npm step runs only then. Each run makes a fresh multishell and replaces the lines an earlier run wrote, and keeps any others. Appending them instead made the file grow with each compaction, until Claude Code on Windows refused to run Bash commands.
- The first Bash call after a SessionStart in a repo whose Node isn't installed waits for the hook to install it.
- The Bash hook writes nothing without `CLAUDE_ENV_FILE`, `~/.fnmrc` or fnm, when `fnm env` makes no new multishell, when `~/.fnmrc` changed PATH other than by prepending, or when a value holds a `'` (it can't be escaped without a backslash). The Bash tool then runs the snapshot's PATH, whose fnm `cd` alias fails.
- On Windows, the Bash hook needs `cygpath` (Git Bash has it). Without it, the fnm paths lose their backslashes and fnm treats them as relative folders.
- The PowerShell hook needs `jq`; without it, PowerShell commands run on the default Node. Setup installs `jq` on every platform, so the package lists stay the same everywhere.
- The `FNM_*` and `COREPACK_ENABLE_DOWNLOAD_PROMPT` Windows user variables that earlier profiles wrote stay until removed by hand. They hold the same values the setup sets, so they do no harm.
- `settings.json` is tracked for the hook, so the personal preferences in it (plugins, theme, notifications) are tracked too, and changes Claude Code writes to it show up as diffs.
- Claude Code matches permission rules against the rewritten PowerShell command, which starts with the fnm line, so a prefix rule such as `PowerShell(git status:*)` may no longer match.
- A PowerShell command that has to start with `using`, `param(...)` or `#requires` fails to parse once the fnm line is in front of it. Put such code in a script file and run that.
- The PowerShell hook uses the session id for the env cache only when it has letters, digits and dashes (it goes into a PowerShell string). Without such an id, each PowerShell call makes its own `fnm_multishells` folder.
- If corepack's npm can't be set up (installing corepack or `corepack enable npm` fails), the setup warns and tries again at the next shell start or PowerShell call.
- The per-session cache files (`claude-fnm-<session>.ps1` in the temp folder) and the `fnm_multishells` folders of both hooks are not cleaned up.
