# Unraid is one more system in setup.sh

On Unraid, root is the normal user, `/root` is rebuilt in RAM from stock files at every boot, and the clone and `/mnt/user/appdata` are only there while the array is started. `setup.sh` handles it like any other system, and the User Scripts plugin runs it at first array start. What differs there:

- **Root is allowed.** Everywhere else, setup refuses it.
- **The repo's files win**, as in a Codespace. The files already in `/root` are Unraid's stock ones, back at every boot, so copying them over the repo's would change the clone each time.
- **`~/.config/gh` and `~/.gitconfig` link into appdata.** User Scripts starts its boot scripts without waiting for each other, so a separate script for these could run in the wrong order.
- **`~/.bash_profile` links to `.profile`**, because bash reads Unraid's stock `.bash_profile` instead of `.profile`.
- **`~/.claude` is not touched.** The Claude Code plugin links it to its appdata folder at every boot, usually after setup runs. That appdata folder is itself a link to `config/.claude`, made once by hand.
- **fnm's default Node is the version Unraid ships**, installed again at every boot, like starship. Packages come from un-get. There are no fonts.

## Considered Options

- **A separate `setup-unraid.sh`**: kept these differences out of `setup.sh`, but repeated most of it.
- **Copying the shell files instead of linking them**: shells would keep their setup while the array is stopped, but every edit or pull would need another run.
- **Keeping fnm and starship in appdata**: no downloads at boot, but one more pair of paths to maintain.
- **Linking the tracked items one by one inside `~/.claude`**: keeps the runtime files out of the clone, but every new tracked item needs its own link.

## Consequences

- While the array is stopped, the links lead nowhere, so a new shell is a plain one, and User Scripts prints a "No such file" error before a script.
- The GitHub login at boot depends on this clone being in place, on a branch whose `setup.sh` supports Unraid.
- Claude Code's login and history live in the clone, as on every other machine. `.gitignore` keeps them out of commits, but deleting the clone or running `git clean -fdx` deletes them.
- User Scripts loads `~/.bashrc` only for its "Run Script" button, and those scripts no longer get `/etc/profile`, which the stock `.bashrc` loads. Boot, scheduled and background scripts never load it and don't have `/usr/local/bin` on PATH, so a script that needs Node should call `/usr/local/bin/node`.
- If fnm is installed but its Node isn't, the next shell puts corepack's shims over the npm that Unraid ships, until the next reboot. That can happen in the few seconds between the two installs, or when only the second one fails.
- In a login shell, `.profile` puts `~/.local/bin` first, so `claude` skips the Claude Code plugin's launcher in `/usr/local/bin`. That launcher applies the account chosen on the plugin's settings page, which matters only with more than one account; run `/usr/local/bin/claude` then.
