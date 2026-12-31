#!/usr/bin/env bash
# Setup for Unraid, where root is the normal user and /root is rebuilt in RAM at
# every boot. The User Scripts plugin runs this at first array start; see
# docs/adr/0008 for what differs from setup.sh and why.
set -Eeuo pipefail
IFS=$'\n\t'

# Linked into ~/.config.
declare -a config_dirs=(
    "git"
    "husky"
    "lefthook"
)

# Copied into ~, as "source:destination", so shells still work when the array is
# stopped. Unraid's own .bash_profile would stop bash from reading .profile.
declare -a shell_files=(
    ".bashrc:.bashrc"
    ".fnmrc:.fnmrc"
    ".profile:.profile"
    ".profile:.bash_profile"
)

# Only what Unraid doesn't ship. un-get reinstalls these at every boot itself.
declare -a packages=(
    shellcheck-bin
    shfmt
)

gh_dir="/mnt/user/appdata/gh"
backup_dir="${HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# The repo's files win here, so an existing item only moves out of the way.
back_up() {
    [[ -e "$1" || -L "$1" ]] || return 0
    mkdir -p "${backup_dir}" && mv -v "$1" "${backup_dir}/"
}

link_item() {
    local source="$1" destination="$2"
    [[ "$(readlink "${destination}")" == "${source}" ]] && return 0
    back_up "${destination}" && ln -sv "${source}" "${destination}"
}

copy_item() {
    local source="$1" destination="$2"
    [[ ! -L "${destination}" ]] && cmp -s "${source}" "${destination}" && return 0
    back_up "${destination}" && cp -v "${source}" "${destination}"
}

# The GitHub login and the local Git config, which live in appdata.
setup_gh() {
    [[ -d "${gh_dir%/*}" ]] || {
        echo "${gh_dir%/*} is not available; skipped the gh and Git links." >&2
        return 1
    }
    mkdir -p "${gh_dir}" && chmod 700 "${gh_dir}" || return 1
    if [[ ! -e "${gh_dir}/gitconfig" ]]; then
        install -m 600 /dev/null "${gh_dir}/gitconfig" || return 1
    fi
    link_item "${gh_dir}" "${HOME}/.config/gh" && link_item "${gh_dir}/gitconfig" "${HOME}/.gitconfig"
}

setup_files() {
    local item failed=0
    mkdir -p "${HOME}/.config"
    # First, so nothing below can cost this machine its GitHub login.
    setup_gh || failed=1
    for item in "${config_dirs[@]}"; do
        link_item "${PWD}/config/${item}" "${HOME}/.config/${item}" || failed=1
    done
    for item in "${shell_files[@]}"; do
        copy_item "${PWD}/config/${item%%:*}" "${HOME}/${item#*:}" || failed=1
    done
    return "${failed}"
}

# Prints an installer script. Retries because the network can come up after the array.
fetch_installer() {
    curl -fsSL --retry 12 --retry-delay 5 --retry-all-errors "$1"
}

install_starship() {
    local installer
    [[ -x /usr/local/bin/starship ]] && return 0
    installer="$(fetch_installer https://starship.rs/install.sh)" && sh -s -- --yes <<<"${installer}"
}

# Gives fnm the Node version that Unraid ships, as its default.
install_fnm() {
    local installer version staging fnm_dir="${HOME}/.local/share/fnm"
    # The full path, since plain "node" can be fnm's own.
    version="$(/usr/local/bin/node --version)" || return 1
    if [[ -x "${fnm_dir}/fnm" ]]; then
        "${fnm_dir}/fnm" --fnm-dir "${fnm_dir}" install "${version}" &&
            "${fnm_dir}/fnm" --fnm-dir "${fnm_dir}" default "${version}"
        return
    fi
    # fnm goes in place last: with fnm but no Node, .fnmrc would put corepack's
    # shims over the npm that Unraid ships.
    staging="$(mktemp -d)" &&
        installer="$(fetch_installer https://fnm.vercel.app/install)" &&
        bash -s -- --skip-shell --install-dir "${staging}" <<<"${installer}" &&
        "${staging}/fnm" --fnm-dir "${fnm_dir}" install "${version}" &&
        "${staging}/fnm" --fnm-dir "${fnm_dir}" default "${version}" &&
        mv "${staging}/fnm" "${fnm_dir}/fnm" &&
        rmdir "${staging}"
}

main() {
    # shellcheck source=/dev/null
    if [[ "$(. /etc/os-release && echo "${ID}")" != "unraid-os" || "${EUID}" -ne 0 ]]; then
        echo "setup-unraid.sh only runs on Unraid, as root. Use setup.sh elsewhere." >&2
        exit 1
    fi

    # Paths above are relative to the repo, wherever setup was started from.
    cd "$(dirname "${BASH_SOURCE[0]}")"

    case "${1:-}" in
        "") ;;
        packages)
            un-get update
            un-get install "${packages[@]}"
            exit 0
            ;;
        *)
            echo "Usage: $0 [packages]" >&2
            exit 1
            ;;
    esac

    # A failed step doesn't stop the others.
    local failed=0
    setup_files || failed=1
    install_starship || { echo "Installing starship failed." >&2 && failed=1; }
    install_fnm || { echo "Installing fnm or its Node failed." >&2 && failed=1; }
    exit "${failed}"
}

main "$@"
