# Coding standards

Judgement calls for review. Formatting and lint rules live in `.editorconfig` and tooling, not here.

## Setup scripts (`setup.sh`, `setup.ps1`)

The scripts stay small and uniform: every linked item goes through the same code path.

- **New items go in the existing lists** (`config_dirs`, `home_files`). An item that needs different handling changes the shared helper for every item, not a branch for that one item.
- **Behaviour changes apply to every item alike**, in both scripts, so `setup.sh` and `setup.ps1` stay parallel. `setup-unraid.sh` is separate and needn't match them ([ADR 0008](docs/adr/0008-unraid-has-its-own-setup-script.md)).
- **The scripts read no config files and take no new flags.** Data lives in the arrays at the top of each script; the menu and arguments stay as they are.
- **Keep each script close to its original size and shape.** A new function or a growth of more than a few lines needs a one-line reason in the PR body; flag one without a reason as Speculative Generality.

## How the agent's own tools run (`config/.claude/hooks/`, `config/.claude/settings.json`, and the files they load: `.bashrc`, `config/.fnmrc`, `config/PowerShell/fnm.ps1`)

- **Here, the real check that [`config/.claude/CLAUDE.md`](config/.claude/CLAUDE.md)'s "Evidence comes from the real thing" asks for is a new Claude Code session.** The Bash snapshot keeps PATH but drops the other exported variables, and `CLAUDE_ENV_FILE` loses its backslashes; neither shows when the files are sourced, or the hook is run, by hand.
