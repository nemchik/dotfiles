#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

declare -a common_packages=(
    curl
    git
    grep
    htop
    jq
    ncdu
    rsync
    sed
    shellcheck
    shfmt
    tmux
    unzip
    wget
)

declare -a config_dirs=(
    "git"
    "husky"
    "lefthook"
)

declare -a home_files=(
    ".dotfilesrc"
    ".fnmrc"
)

backup_dir="${HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

notice() {
    echo -e "\u001b[7m ${1} \u001b[0m"
}

install_packages() {
    notice "Installing packages..."
    case "${ID}" in
        arch | manjaro)
            # -S without -y: a refresh without -u is a partial upgrade.
            sudo pacman -S --needed --noconfirm "${common_packages[@]}" github-cli || true
            ;;
        debian | kali | pop | ubuntu)
            sudo apt -y update || true
            sudo apt -y install "${common_packages[@]}" gh xz-utils || true
            ;;
        fedora | fedora-asahi-remix) sudo dnf -y install "${common_packages[@]}" gh || true ;;
        Android) pkg install -y "${common_packages[@]}" getconf gh openssh termux-tools || true ;;
        unraid-os)
            # At boot, the network can come up after the array.
            curl -fsS -o /dev/null --retry 12 --retry-delay 5 --retry-all-errors https://github.com || true
            un-get update || true
            # Unraid ships the rest. One at a time, because un-get stops at a package it already has.
            un-get install shellcheck-bin <<<"y" || true
            un-get install shfmt <<<"y" || true
            ;;
        *)
            echo "Unknown system: ${ID}. No packages were installed." >&2
            exit 1
            ;;
    esac
}

install_fnm() {
    notice "Installing fnm..."
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell || echo "Failed to install fnm." >&2
    if [[ "${ID}" == "unraid-os" ]]; then
        # Unraid ships its own Node, so fnm's default is the same version.
        local node_version
        node_version=$(/usr/local/bin/node --version || true)
        "${HOME}/.local/share/fnm/fnm" install "${node_version}" || echo "Failed to install Node ${node_version}." >&2
        "${HOME}/.local/share/fnm/fnm" default "${node_version}" || true
    fi
}

install_fonts() {
    notice "Installing fonts..."
    local fonts_dir="${HOME}/.local/share/fonts"
    mkdir -p "${fonts_dir}"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/GeistMono.tar.xz | tar -xJ -C "${fonts_dir}" || echo "Failed to install GeistMono." >&2
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz | tar -xJ -C "${fonts_dir}" || echo "Failed to install NerdFontsSymbolsOnly." >&2
}

install_starship() {
    notice "Installing starship..."
    curl -fsSL https://starship.rs/install.sh | sh -s -- --yes || echo "Failed to install starship." >&2
}

install_extras() {
    install_fnm
    install_starship
    if [[ "${ID}" != "unraid-os" ]]; then
        install_fonts
    fi
}

# The repo's files win. An existing item moves to the backup folder and is replaced by a link.
# Each "|| return" stops there, so an item that could not be saved is never replaced.
link_item() {
    local source="${1}"
    local destination="${2}"
    if [[ "${destination}" -ef "${source}" ]]; then
        return
    fi
    if [[ -d "${destination}" ]]; then
        # Bring in what the repo doesn't have. "cp -n" would do it in one, but Rust coreutils and BusyBox skip files.
        mkdir -p "${backup_dir}/repo" || return
        cp -a "${source}" "${backup_dir}/repo/" || return
        cp -a "${destination}/." "${source}/" || return
        cp -a "${backup_dir}/repo/${source##*/}/." "${source}/" || return
    fi
    # -L also finds a link that points to nothing.
    if [[ -e "${destination}" ]] || [[ -L "${destination}" ]]; then
        mkdir -p "${backup_dir}" || return
        mv -v "${destination}" "${backup_dir}/" || return
    fi
    ln -sv "${source}" "${destination}"
}

# The system keeps its own shell files. One line in them loads ~/.dotfilesrc (docs/adr/0009).
load_dotfilesrc() {
    local file="${1}"
    # shellcheck disable=SC2016 # the shell that reads the line expands it
    local line='if [ -f "${HOME}/.dotfilesrc" ]; then . "${HOME}/.dotfilesrc"; fi'
    # A link to nothing is left from when the repo tracked these files.
    if [[ -L "${file}" ]] && [[ ! -e "${file}" ]]; then
        rm -v "${file}" || return
    fi
    if [[ ! -e "${file}" ]]; then
        cp "/etc/skel/${file##*/}" "${file}" 2>/dev/null || touch "${file}" || return
    fi
    if grep -qF ".dotfilesrc" "${file}"; then
        return
    fi
    mkdir -p "${backup_dir}" || return
    cp -L "${file}" "${backup_dir}/" || return
    if [[ "${ID}" == "unraid-os" ]]; then
        # Last, because Unraid's .bashrc loads /etc/profile, which resets PATH.
        printf '\n%s\n' "${line}" >>"${file}" || return
    else
        # First, because Ubuntu's .bashrc stops early in a non-interactive shell.
        { echo "${line}" && cat "${backup_dir}/${file##*/}"; } >"${file}" || return
    fi
    echo "Added ~/.dotfilesrc to ${file}"
}

setup_symlinks() {
    notice "Setting up symlinks..."
    mkdir -p "${HOME}/.config"
    if [[ "${ID}" == "unraid-os" ]]; then
        # The GitHub login and ~/.gitconfig live in appdata, because /root is rebuilt at every boot.
        link_item /mnt/user/appdata/gh "${HOME}/.config/gh" || true
        link_item /mnt/user/appdata/gh/gitconfig "${HOME}/.gitconfig" || true
    else
        # On Unraid, the Claude Code plugin makes this link.
        link_item "${PWD}/config/.claude" "${HOME}/.claude" || true
    fi
    # Without a ~/.gitconfig, Git writes --global changes into the repo (docs/adr/0001).
    if [[ ! -e "${HOME}/.gitconfig" ]] && [[ ! -L "${HOME}/.gitconfig" ]]; then
        touch "${HOME}/.gitconfig"
    fi
    for dir in "${config_dirs[@]}"; do
        link_item "${PWD}/config/${dir}" "${HOME}/.config/${dir}" || true
    done
    for file in "${home_files[@]}"; do
        link_item "${PWD}/config/${file}" "${HOME}/${file}" || true
    done
    load_dotfilesrc "${HOME}/.bashrc" || true
    load_dotfilesrc "${HOME}/.profile" || true
    # Where there is one, bash reads it instead of .profile.
    if [[ -e "${HOME}/.bash_profile" ]]; then
        load_dotfilesrc "${HOME}/.bash_profile" || true
    fi
    if [[ -d "${backup_dir}" ]]; then
        notice "Originals are in ${backup_dir}. Check git status for files they added to this repo."
    fi
}

setup_dotfiles() {
    # Links come first, so a failed download can't prevent them.
    setup_symlinks
    install_packages
    install_extras
    notice "Done!"
}

main() {
    # Termux has no os-release. Its uname -o prints Android.
    ID=$(uname -o)
    if [[ -e /etc/os-release ]]; then
        # shellcheck source=/dev/null
        source /etc/os-release
    fi

    # On Unraid, root is the normal user.
    if [[ "${EUID}" -eq 0 ]] && [[ "${ID}" != "unraid-os" ]]; then
        echo "Run setup.sh as yourself, not as root. It uses sudo where it needs it." >&2
        exit 1
    fi

    cd "$(dirname "${BASH_SOURCE[0]}")"

    if [[ "${CODESPACES:-}" == "true" ]]; then
        setup_dotfiles
        exit 0
    fi

    case "${1:-}" in
        -a | --all | a | all) setup_dotfiles ;;
        -i | --install | i | install)
            install_packages
            install_extras
            ;;
        -s | --symlinks | s | symlinks) setup_symlinks ;;
        *)
            echo "Usage: setup.sh all | install | symlinks" >&2
            exit 1
            ;;
    esac
    exit 0
}

main "$@"
