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
    ".bashrc"
    ".claude"
    ".fnmrc"
    ".profile"
)

backup_dir="${HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

notice() {
    echo -e "\u001b[7m ${1} \u001b[0m"
}

install_packages() {
    notice "Installing packages..."
    # Termux has no os-release. Its uname -o prints Android.
    ID=$(uname -o)
    if [[ -e /etc/os-release ]]; then
        # shellcheck source=/dev/null
        source /etc/os-release
    fi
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
        *)
            echo "Unknown system: ${ID}. No packages were installed." >&2
            exit 1
            ;;
    esac
}

install_fnm() {
    notice "Installing fnm..."
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
}

install_fonts() {
    notice "Installing fonts..."
    local fonts_dir="${HOME}/.local/share/fonts"
    mkdir -p "${fonts_dir}"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/GeistMono.tar.xz | tar -xJ -C "${fonts_dir}"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz | tar -xJ -C "${fonts_dir}"
}

install_starship() {
    notice "Installing starship..."
    curl -fsSL https://starship.rs/install.sh | sh -s -- --yes
}

install_extras() {
    install_fnm
    install_fonts
    install_starship
}

# An existing item is copied over the repo's, moved to the backup folder, then linked.
# Each "|| return" stops there, so an item that could not be saved is never replaced.
link_item() {
    local source="${1}"
    local destination="${2}"
    if [[ "${destination}" -ef "${source}" ]]; then
        return
    fi
    # A Codespace only has the image's defaults, so the repo's files win there.
    if [[ -e "${destination}" ]] && [[ "${CODESPACES:-}" != "true" ]]; then
        # -H copies what a link points to. -T merges a folder into the repo's instead of nesting it.
        cp -aHT "${destination}" "${source}" || return
    fi
    # -L also finds a link that points to nothing.
    if [[ -e "${destination}" ]] || [[ -L "${destination}" ]]; then
        mkdir -p "${backup_dir}" || return
        mv -v "${destination}" "${backup_dir}/" || return
    fi
    ln -sv "${source}" "${destination}"
}

setup_symlinks() {
    notice "Setting up symlinks..."
    # Without a ~/.gitconfig, Git writes --global changes into the repo (docs/adr/0001).
    if [[ ! -e "${HOME}/.gitconfig" ]] && [[ ! -L "${HOME}/.gitconfig" ]]; then
        touch "${HOME}/.gitconfig"
    fi
    mkdir -p "${HOME}/.config"
    for dir in "${config_dirs[@]}"; do
        link_item "${PWD}/config/${dir}" "${HOME}/.config/${dir}" || echo "Failed to link ${HOME}/.config/${dir}. See the error above." >&2
    done
    for file in "${home_files[@]}"; do
        link_item "${PWD}/config/${file}" "${HOME}/${file}" || echo "Failed to link ${HOME}/${file}. See the error above." >&2
    done
    if [[ -d "${backup_dir}" ]]; then
        notice "Originals are in ${backup_dir}. Review the unstaged changes in this repo."
    fi
}

setup_dotfiles() {
    # Links come first, so a failed download can't prevent them.
    setup_symlinks
    install_packages
    install_extras
    notice "Done!"
}

show_menu() {
    echo -e "\u001b[32;1m Setting up your env with dotfiles...\u001b[0m"
    echo -e " \u001b[37;1m\u001b[4mSelect an option:\u001b[0m"
    echo -e "  \u001b[34;1m (0) Setup Everything \u001b[0m"
    echo -e "  \u001b[34;1m (1) Install Packages \u001b[0m"
    echo -e "  \u001b[34;1m (2) Install Extras \u001b[0m"
    echo -e "  \u001b[34;1m (3) Setup Symlinks \u001b[0m"
    echo -e "  \u001b[31;1m (*) Anything else to exit \u001b[0m"
    echo -en "\u001b[32;1m ==> \u001b[0m"

    read -r option
    case "${option}" in
        0) setup_dotfiles ;;
        1) install_packages ;;
        2) install_extras ;;
        3) setup_symlinks ;;
        *) echo -e "\u001b[31;1m alvida and adios! \u001b[0m" ;;
    esac
}

main() {
    if [[ "${EUID}" -eq 0 ]]; then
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
        *) show_menu ;;
    esac
    exit 0
}

main "$@"
