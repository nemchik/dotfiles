#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

# setup.sh for Unraid, where root is the normal user and /root is rebuilt at every boot (docs/adr/0008).

declare -a packages=(
    shellcheck-bin
    shfmt
)

declare -a config_dirs=(
    "git"
    "husky"
    "lefthook"
)

declare -a home_files=(
    ".bashrc"
    ".fnmrc"
    ".profile"
)

install_packages() {
    echo -e "\u001b[7m Installing packages...\u001b[0m"
    un-get update || true
    for package in "${packages[@]}"; do
        un-get install "${package}" <<<"y" || true
    done
}

install_starship() {
    echo -e "\u001b[7m Installing starship...\u001b[0m"
    curl -fsSL https://starship.rs/install.sh | sh -s -- --yes
}

# Installs fnm with the Node version that Unraid ships as its default.
install_fnm() {
    echo -e "\u001b[7m Installing fnm...\u001b[0m"
    local temp_dir="${HOME}/.cache/fnm" node_version
    node_version="$(/usr/local/bin/node --version)"
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell --install-dir "${temp_dir}"
    "${temp_dir}/fnm" install "${node_version}"
    "${temp_dir}/fnm" default "${node_version}"
    # Last, because .fnmrc changes Unraid's own npm if it finds fnm without a Node.
    mv "${temp_dir}/fnm" "${HOME}/.local/share/fnm/fnm"
}

install_extras() {
    # The network can come up after the array.
    curl -fsS --retry 12 --retry-delay 5 --retry-all-errors -o /dev/null https://github.com || true
    install_starship || true
    install_fnm
}

backup_dir="${HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# Moves an existing item to the backup folder. Unlike in setup.sh, the repo's files always win.
backup_item() {
    local source="$1" destination="$2"
    [[ -e "${destination}" || -L "${destination}" ]] || return 0
    [[ "${destination}" -ef "${source}" ]] && return 0
    cmp -s "${source}" "${destination}" && return 0
    mkdir -p "${backup_dir}"
    mv -v "${destination}" "${backup_dir}/"
}

link_item() {
    backup_item "$1" "$2"
    ln -sfnv "$1" "$2"
}

copy_item() {
    backup_item "$1" "$2"
    cp -v "$1" "$2"
}

setup_symlinks() {
    echo -e "\u001b[7m Setting up symlinks... \u001b[0m"
    mkdir -p "${HOME}/.config"
    link_item /mnt/user/appdata/gh "${HOME}/.config/gh"
    link_item /mnt/user/appdata/gh/gitconfig "${HOME}/.gitconfig"
    for dir in "${config_dirs[@]}"; do
        link_item "${PWD}/config/${dir}" "${HOME}/.config/${dir}"
    done
    # Copies, so shells still work when the array is stopped.
    for file in "${home_files[@]}"; do
        copy_item "${PWD}/config/${file}" "${HOME}/${file}"
    done
    # Unraid's own .bash_profile stops bash from reading .profile.
    copy_item "${PWD}/config/.profile" "${HOME}/.bash_profile"
}

setup_dotfiles() {
    echo -e "\u001b[7m Setting up dotfiles... \u001b[0m"
    # Links come first, so a failed download can't prevent them.
    setup_symlinks
    install_packages
    install_extras
    echo -e "\u001b[7m Done! \u001b[0m"
}

main() {
    # shellcheck source=/dev/null
    source /etc/os-release
    if [[ "${ID}" != "unraid-os" ]]; then
        echo "This is not Unraid. Run setup.sh instead." >&2
        exit 1
    fi

    # Paths below are relative to the repo, wherever setup was started from.
    cd "$(dirname "${BASH_SOURCE[0]}")"

    case "${1:-}" in
        -a | --all | a | all) setup_dotfiles ;;
        -i | --install | i | install)
            install_packages
            install_extras
            ;;
        -s | --symlinks | s | symlinks) setup_symlinks ;;
        *) echo "Usage: $0 all|install|symlinks" ;;
    esac
    exit 0
}

main "$@"
