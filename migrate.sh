#!/usr/bin/env bash
# Moves a Linux or WSL home set up before December 2026 to the current layout. Safe to run twice.
# migrate.ps1 does the same on Windows and has the steps. Delete both once every machine is migrated.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
export GIT_CONFIG_GLOBAL=/dev/null # the old ~/.gitconfig link may be broken
old=config/.gitconfig

if [[ "$(readlink "${HOME}/.gitconfig")" == */"${old}" ]]; then
    new=$(mktemp)
    # Tools wrote this machine's settings through the link: as edits, or as a new file if that was after the pull.
    git diff --quiet HEAD -- "${old}" || git stash push --message autostash -- "${old}"
    if [[ -e "${old}" && -z "$(git ls-files "${old}")" ]]; then cp "${old}" "${new}"; fi

    # Take the edits from the newest stash that has them: the one above, or one that a pull or the other script made.
    stash=$({
        git for-each-ref --format='%(objectname)' refs/stash
        git fsck --no-reflogs --unreachable 2>/dev/null | sed 's/^unreachable [a-z]* //'
    } | git log --stdin --no-walk -1 --format=%H --grep='^On .*: autostash$' -- "${old}")
    if [[ -n "${stash}" ]]; then
        git config --blob "${stash}:${old}" --list |
            { grep -vxFf <(git config --blob "${stash}^:${old}" --list) || true; } |
            while read -r setting; do git config --file "${new}" --add "${setting%%=*}" "${setting#*=}"; done
    fi
    # Those edits conflict with the pull. They're in the stash, so drop the conflict.
    if [[ -n "$(git ls-files --unmerged config/git/config)" ]]; then git checkout HEAD -- config/git/config; fi

    mv -f "${new}" "${HOME}/.gitconfig"
    echo "These settings are now in ~/.gitconfig; check them. 'git stash list' may still have the original edits."
    git config --file "${HOME}/.gitconfig" --list
fi

for file in .gitattributes .gitconfig-codespaces .lefthookrc; do
    if [[ "$(readlink "${HOME}/${file}")" == */config/"${file}" ]]; then rm -v "${HOME}/${file}"; fi
done
