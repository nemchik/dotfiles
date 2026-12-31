# Unraid has its own setup script

On Unraid, root is the normal user, `/root` is rebuilt in RAM from stock files at every boot, and the clone and `/mnt/user/appdata` are only there while the array is started. `setup.sh` refuses root, copies existing files over the repo's, and links everything once. So Unraid gets `setup-unraid.sh`, which the User Scripts plugin runs at first array start and which can be run again at any time. `setup.sh` and `setup.ps1` stay as they are. The script keeps the structure and arguments of `setup.sh`, so Unraid can later become one more system there.

- **The repo's files win.** The files already in `/root` are Unraid's stock ones, back at every boot. Copying them over the repo's, as `setup.sh` does, would change the clone each time.
- **Shell files are copied, the rest is linked.** With the array stopped, linked shell files would dangle and leave a bare shell. `.profile` is also copied to `.bash_profile`, because bash reads Unraid's stock `.bash_profile` instead of `.profile`.
- **fnm and starship are installed into RAM at every boot.** fnm's default Node is the version Unraid ships. fnm is put in place only after that Node is installed, because `.fnmrc` would otherwise put corepack's shims over Unraid's own npm.
- **One script makes all the links**, including `~/.config/gh` and `~/.gitconfig`, which point into appdata. User Scripts starts its boot scripts without waiting for each other, so separate scripts could run in the wrong order.
- **`~/.claude` is not touched.** The Claude Code plugin links it to its appdata folder at every boot. That appdata folder is itself a link to `config/.claude`, made once by hand.

## Considered Options

- **An Unraid branch in `setup.sh`**: one script, and the long-term goal, but it changes how links and backups work, which every system shares.
- **Keeping fnm and starship in appdata**: no downloads at boot, but shells would lose them when the array stops.
- **Linking the tracked items one by one inside `~/.claude`**: keeps the runtime files out of the clone, but every new tracked item needs its own link.

## Consequences

- After a pull or an edit to a shell file, run `setup-unraid.sh symlinks` again. Edits made in `/root` itself are lost at the next run or boot.
- The GitHub login at boot depends on this clone being in place, on a branch that has `setup-unraid.sh`.
- Claude Code's login and history live in the clone, as on every other machine. `.gitignore` keeps them out of commits, but deleting the clone or running `git clean -fdx` deletes them.
- User Scripts loads `~/.bashrc` only for its "Run Script" button, and those scripts no longer get `/etc/profile`, which the stock `.bashrc` loads. Boot, scheduled and background scripts never load it and don't have `/usr/local/bin` on PATH, so a script that needs Node should call `/usr/local/bin/node`.
- In a login shell, `.profile` puts `~/.local/bin` first, so `claude` skips the Claude Code plugin's launcher in `/usr/local/bin`. That launcher applies the account chosen on the plugin's settings page, which matters only with more than one account; run `/usr/local/bin/claude` then.
