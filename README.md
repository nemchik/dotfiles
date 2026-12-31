# dotfiles

## Setup

Run as yourself, never as root or administrator, except on [Unraid](#unraid). The Git config needs Git 2.35 or later.

- Linux, Termux: `./setup.sh` (menu), or `./setup.sh all`, `install` or `symlinks`. In a Codespace it runs everything automatically.
- Windows: `./setup.ps1`. Turn on Developer Mode first (Settings > System > For developers) so symbolic links work without administrator rights.

Close Claude Code before the first setup on a machine, because `~/.claude` gets merged and linked.

Before your first commit on a new machine, you need the SSH signing key `~/.ssh/id_ed25519` (add its public key to GitHub as a signing key) and VS Code, which Git uses as its editor.

Setup installs `jq` (winget on Windows, the package manager elsewhere). Claude Code's PowerShell hook needs it to give that tool each repo's Node; see [docs/adr/0002](docs/adr/0002-node-version-in-claude-code-tools.md).

## Unraid

Run `./setup-unraid.sh all` as root instead of `setup.sh`; `install` and `symlinks` work here too. It links the Git, husky and lefthook config, copies the shell files, and installs the missing packages with un-get, starship, and fnm with the Node version Unraid ships. Before the first run:

- Set `core.fsmonitor` to `false` and `core.editor` to `nano` in `/mnt/user/appdata/gh/gitconfig`, which becomes `~/.gitconfig`. Git's file monitoring doesn't work on `/mnt/user`, and VS Code isn't there.
- Create the signing key in `/root/.ssh`, which is on the flash drive. Without it, commits fail.
- Disable any other user script that links `~/.config/gh` or `~/.gitconfig`, because setup now does that and the two could clash at boot.

Nothing in `/root` survives a reboot, so have the User Scripts plugin run it, with the schedule "At First Array Start Only":

```bash
/mnt/user/git/nemchik/dotfiles/setup-unraid.sh all
```

- Run `./setup-unraid.sh symlinks` after a pull or an edit that changes a shell file, because those are copies.
- Setup leaves `~/.claude` alone: the Claude Code plugin links it to `/mnt/user/appdata/claude-code/.claude`, which is linked by hand to `config/.claude`. Never run `git clean -fdx` in this clone, because it would delete Claude Code's login and history.

See [docs/adr/0008](docs/adr/0008-unraid-has-its-own-setup-script.md).

## Links

Setup links each item in `config/` into your home folder (`config_dirs` go to `~/.config`). When the destination already exists, setup:

1. Copies it over the repo copy, so its differences show up as unstaged changes in this clone. Review them in VS Code. A Codespace skips this step, so the repo's files win.
2. Moves the original to `~/.dotfiles-backup/<timestamp>/`. Backups are never deleted automatically.
3. Creates the link.

If the copy or the move fails, setup warns and leaves that item unlinked. When copying a folder on Windows, junctions inside it stay junctions, but symbolic links are copied as their contents.

## Git config

The shared Git config is `config/git/`, linked to `~/.config/git/`. `~/.gitconfig` is the local Git config: untracked, for this machine only, and it overrides the shared one. Setup creates it empty if it's missing and otherwise leaves it alone. `git config --global`, `git maintenance register` and installers write there, so they never change the repo. See [docs/adr/0001](docs/adr/0001-shared-git-config-at-xdg-path.md).

`git config --global --list` shows only `~/.gitconfig`. To see every setting and the file it comes from, run `git config --list --show-origin`.

On a machine set up before December 2026, follow the steps at the top of [migrate.ps1](migrate.ps1) before pulling. They cover Windows, Linux and WSL.

## Repo standard

[docs/repo-standard.md](docs/repo-standard.md) states how my repos set up AI tooling (skills, plugins, `AGENTS.md`, ignore lines) and line endings. [`templates/repo/`](templates/repo/) holds the files to start a repo from.

## Machine-local links

Some folders under `config/.claude/work/` or `config/.claude/oss/` live elsewhere, for example in a synced cloud folder that doubles as their backup. Link them once by hand on the machines that need them. Their contents are gitignored. On Windows:

```powershell
New-Item -ItemType Junction -Path config\.claude\work\acme -Target "$env:OneDriveCommercial\claude\acme"
```
