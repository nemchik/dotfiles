# shellcheck shell=bash
# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# fnm comes before the interactive check, so non-interactive shells such as
# Claude Code's Bash tool use the Node version a repo asks for.
if [[ -f "${HOME}/.fnmrc" ]]; then
  # shellcheck source=/dev/null
  . "${HOME}/.fnmrc"
fi

# If not running interactively, don't do anything
case $- in
*i*) ;;
*) return ;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# make less more friendly for non-text input files, see lesspipe(1)
[[ -x /usr/bin/lesspipe ]] && eval "$(SHELL=/bin/sh lesspipe || true)"

# enable color support of ls and also add handy aliases
if [[ -x /usr/bin/dircolors ]]; then
  if test -r ~/.dircolors; then
    eval "$(dircolors -b ~/.dircolors || true)"
  else
    eval "$(dircolors -b || true)"
  fi
  alias ls='ls --color=auto'
  alias grep='grep --color=auto'
  alias fgrep='fgrep --color=auto'
  alias egrep='egrep --color=auto'
fi

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
if [[ -f ~/.bash_aliases ]]; then
  # shellcheck source=/dev/null
  . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    # shellcheck source=/dev/null
    . /usr/share/bash-completion/bash_completion
  elif [[ -f /etc/bash_completion ]]; then
    # shellcheck source=/dev/null
    . /etc/bash_completion
  fi
fi

# starship
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash || true)"
fi

# fnm completions (the rest of fnm is set up at the top, from ~/.fnmrc)
if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm completions || true)"
fi
