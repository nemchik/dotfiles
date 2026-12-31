# The system's own shell files load ~/.dotfilesrc

The repo used to track `.bashrc` and `.profile` and link them over the system's. Nearly all of it was Ubuntu's stock text, it hid what other systems put in theirs, and installers that add lines to `~/.bashrc` changed the repo. Now each system keeps its own files. Setup adds one line to them that loads `~/.dotfilesrc`, which holds only my own setup in plain `sh` syntax, for sh, bash and zsh.

- **It loads once per shell.** `DOTFILES_LOADED` makes a second load do nothing. It is not exported, or a shell started from another would have no `cd` alias or prompt.
- **The line goes first.** Ubuntu's `.bashrc` stops early in a non-interactive shell, and Claude Code's Bash tool needs fnm there (ADR 0002). starship still wins, because it sets the prompt each time one is shown.
- **On Unraid it goes last**, because the stock `.bashrc` loads `/etc/profile`, which resets PATH.
- **`setup.sh` adds it to `.bashrc`, `.profile` and, if there is one, `.bash_profile`**, which bash reads instead of `.profile`. A missing file starts as a copy from `/etc/skel`, if that has one. `setup.ps1` creates only `.bashrc`, because Git Bash then writes a `.bash_profile` that loads it.

## Considered Options

- **Keep linking the two files:** the same shell everywhere, but the problems above stay.
- **Export `DOTFILES_LOADED`:** see above.

## Consequences

- History settings, colours and `ls` aliases are whatever the system has. Git Bash and Alpine have few.
- `sh` parses the whole file, so syntax that only bash or zsh knows can't go in it, even behind a check.
- zsh works once `~/.zshrc` loads the file, but setup doesn't add that line.
- On a machine set up before this, `~/.bashrc` and `~/.profile` lead nowhere after a pull, so new shells are plain until setup runs again and replaces them.
