#!/usr/bin/env bash
# The Linux and WSL twin of migrate.ps1, which has the steps.
set -euo pipefail

if [[ "$(readlink ~/.gitconfig)" == */config/.gitconfig ]]; then
    shared=$(git config --blob HEAD:config/.gitconfig --list) || {
        echo "Not in the clone, or it was already pulled. Nothing was changed. Your settings may be in 'git stash list'." >&2
        exit 1
    }
    settings=$(git config --file ~/.gitconfig --list | grep -vxF "${shared}" || true)
    rm ~/.gitconfig
    touch ~/.gitconfig
    while read -r setting; do
        [[ -z "${setting}" ]] || git config --file ~/.gitconfig --add "${setting%%=*}" "${setting#*=}"
    done <<<"${settings}"
    git config --file ~/.gitconfig --list
fi
for file in ~/.gitattributes ~/.gitconfig-codespaces ~/.lefthookrc; do
    if [[ "$(readlink "${file}")" == */config/.* ]]; then rm "${file}"; fi
done
