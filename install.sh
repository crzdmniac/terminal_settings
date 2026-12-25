#!/usr/bin/env bash
# Idempotent terminal environment installer (Zsh + Oh My Zsh + Starship + modern CLI tools).
# Works on Debian/Ubuntu (including Ubuntu 24.04), Fedora/RHEL (dnf), and macOS.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/crzdmniac/terminal_settings/main/install.sh | bash
set -euo pipefail

REPO_RAW_BASE="${TERMINAL_SETTINGS_RAW_BASE:-https://raw.githubusercontent.com/crzdmniac/terminal_settings/main}"
SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*" >&2; }

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
fi

fetch_repo_file() {
    local rel_path="$1"
    local dest="$2"
    mkdir -p "$(dirname "$dest")"
    if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/$rel_path" ]; then
        cp "$SCRIPT_DIR/$rel_path" "$dest"
    else
        curl -fsSL "$REPO_RAW_BASE/$rel_path" -o "$dest"
    fi
}

install_packages_debian() {
    log "Installing base packages via apt..."
    $SUDO apt-get update -qq
    $SUDO apt-get install -y -qq curl git zsh htop btop fzf bat ca-certificates

    # fastfetch is in Ubuntu 24.10+/Debian 13+ apt, but not Ubuntu 24.04 default repos.
    if ! command -v fastfetch >/dev/null 2>&1; then
        if apt-cache show fastfetch >/dev/null 2>&1; then
            log "Installing fastfetch via apt..."
            $SUDO apt-get install -y -qq fastfetch
        else
            local arch deb_arch tmp_deb
            arch="$(uname -m)"
            case "$arch" in
                x86_64|amd64)  deb_arch="amd64" ;;
                aarch64|arm64) deb_arch="aarch64" ;;
                *) deb_arch="" ;;
            esac
            if [ -n "$deb_arch" ]; then
                log "Installing latest fastfetch (.deb for ${deb_arch}) from GitHub..."
                tmp_deb="$(mktemp /tmp/fastfetch-XXXXXX.deb)"
                if curl -fsSL "https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-${deb_arch}.deb" -o "$tmp_deb"; then
                    $SUDO dpkg -i "$tmp_deb" || $SUDO apt-get install -f -y -qq
                else
                    warn "Could not download fastfetch .deb; continuing without fastfetch."
                fi
                rm -f "$tmp_deb"
            else
                warn "Unsupported arch ($arch) for fastfetch .deb; skipping fastfetch."
            fi
        fi
    fi
}

install_packages_fedora() {
    log "Installing base packages via dnf..."
    $SUDO dnf install -y -q curl git zsh ca-certificates util-linux-user

    local opt_pkgs=(htop btop fzf bat fastfetch)
    if ! $SUDO dnf install -y -q "${opt_pkgs[@]}"; then
        warn "Some optional packages were unavailable via dnf; installing available ones..."
        local pkg
        for pkg in "${opt_pkgs[@]}"; do
            $SUDO dnf install -y -q "$pkg" || warn "Could not install $pkg via dnf; skipping."
        done
    fi
}

install_packages_macos() {
    if ! command -v brew >/dev/null 2>&1; then
        warn "Homebrew not found; skipping package install."
        return 0
    fi
    log "Installing packages via Homebrew..."
    brew install git curl htop btop fzf bat fastfetch starship || true
}

install_starship() {
    if command -v starship >/dev/null 2>&1; then
        log "Starship already installed: $(starship --version)"
        return 0
    fi
    log "Installing Starship prompt..."
    if [ -n "$SUDO" ]; then
        curl -fsSL https://starship.rs/install.sh | $SUDO sh -s -- -y >/dev/null
    else
        mkdir -p "$HOME/.local/bin"
        curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin" >/dev/null
    fi
}

install_oh_my_zsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        log "Oh My Zsh already installed."
    else
        log "Installing Oh My Zsh (unattended)..."
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
            sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    fi

    local custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
    mkdir -p "$custom/plugins"

    local plugin repo dir
    for entry in \
        "zsh-autosuggestions|https://github.com/zsh-users/zsh-autosuggestions.git" \
        "zsh-syntax-highlighting|https://github.com/zsh-users/zsh-syntax-highlighting.git"
    do
        plugin="${entry%%|*}"
        repo="${entry##*|}"
        dir="$custom/plugins/$plugin"
        if [ -d "$dir/.git" ]; then
            log "Updating plugin: $plugin"
            git -C "$dir" pull --ff-only -q || true
        else
            log "Installing plugin: $plugin"
            git clone --depth=1 -q "$repo" "$dir"
        fi
    done
}

install_configs() {
    if [ -f "$HOME/.zshrc" ] && [ ! -f "$HOME/.zshrc.pre-terminal-settings.bak" ]; then
        cp "$HOME/.zshrc" "$HOME/.zshrc.pre-terminal-settings.bak"
        log "Backed up existing ~/.zshrc to ~/.zshrc.pre-terminal-settings.bak"
    fi

    log "Installing ~/.zshrc and ~/.config/starship.toml..."
    fetch_repo_file "files/zshrc" "$HOME/.zshrc"
    fetch_repo_file "files/starship.toml" "$HOME/.config/starship.toml"
}

set_default_shell() {
    if [[ "${SHELL:-}" == */zsh ]]; then
        log "Default shell is already ${SHELL}."
        return 0
    fi
    local zsh_bin
    zsh_bin="$(command -v zsh || true)"
    if [ -z "$zsh_bin" ]; then
        warn "zsh not found in PATH; skipping shell change."
        return 0
    fi
    log "Setting default shell for $USER to $zsh_bin..."
    if [ -n "$SUDO" ]; then
        $SUDO chsh -s "$zsh_bin" "$USER"
    else
        chsh -s "$zsh_bin" "$USER" || warn "Run 'chsh -s $zsh_bin' manually to finish switching shells."
    fi
}

main() {
    case "$(uname -s)" in
        Linux)
            if command -v apt-get >/dev/null 2>&1; then
                install_packages_debian
            elif command -v dnf >/dev/null 2>&1; then
                install_packages_fedora
            else
                warn "Unsupported Linux package manager; please install zsh, git, curl, fzf, btop, bat, fastfetch manually."
            fi
            install_starship
            ;;
        Darwin)
            install_packages_macos
            ;;
        *)
            warn "Unsupported OS: $(uname -s)"
            ;;
    esac

    install_oh_my_zsh
    install_configs
    set_default_shell

    log "Done! Start a new shell or run: exec zsh"
}

main "$@"
