#!/usr/bin/env sh

# https://typicode.github.io/husky/how-to.html#node-version-managers-and-guis
if [ -f "${HOME}/.fnmrc" ]; then
    # shellcheck source=/dev/null
    . "${HOME}/.fnmrc"
fi
