#!/usr/bin/env bash
# Dependency installation — one mechanism for every supported platform.
# Homebrew/Linuxbrew runs on Fedora, Debian, Ubuntu, Pop!_OS, Arch, and
# macOS alike, so the entire CLI tool list installs identically
# everywhere via deps/Brewfile. No per-distro tool-install branching.

install_deps() {
    mkdir -p "$HOME/.local/bin"
    export PATH="$HOME/.local/bin:$PATH"

    install_homebrew
    install_brew_packages

    [ "$PLATFORM" = "macos" ] && install_macos_extras

    ok "Dependencies installed"
}

install_homebrew() {
    if command -v brew &>/dev/null; then
        ok "Homebrew already installed"
        return
    fi

    # Homebrew refuses to run as root
    if [ "$(id -u)" -eq 0 ]; then
        error "Homebrew cannot be installed as root. Re-run as a normal user."
    fi

    # Homebrew requires git + a C toolchain + curl — the one place this
    # script still needs to know which package manager it's talking to,
    # since Homebrew itself doesn't exist yet to install them.
    local missing_prereqs
    missing_prereqs=$(check_commands_present git gcc make curl) || true
    if [ -n "$missing_prereqs" ]; then
        info "Installing Homebrew prerequisites: $missing_prereqs"
        case "$DISTRO" in
            fedora)
                maybe_sudo dnf install -y git gcc gcc-c++ make curl
                ;;
            debian|ubuntu|popos)
                maybe_sudo apt update && maybe_sudo apt install -y git build-essential curl
                ;;
            arch)
                maybe_sudo pacman -Sy --needed --noconfirm base-devel git curl
                ;;
        esac
    fi

    info "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    # Add to path for this session
    if [ "$PLATFORM" = "linux" ]; then
        eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
    fi

    # The installer above doesn't guarantee success — verify before continuing,
    # rather than letting install_brew_packages() fail confusingly later.
    command -v brew &>/dev/null || error "Homebrew installation failed — brew not found on PATH after running the installer."

    # Set performance env vars for this session (repo shell configs handle persistence)
    export HOMEBREW_NO_AUTO_UPDATE=1
    export HOMEBREW_INSTALL_FROM_API=1

    ok "Homebrew installed"
}

install_brew_packages() {
    info "Installing packages from Brewfile..."
    cd "$DOTFILES_DIR" || error "Could not cd to \$DOTFILES_DIR ($DOTFILES_DIR)"

    brew bundle --file=deps/Brewfile || error "brew bundle failed — see output above."

    # Ensure proper permissions for shared scripts
    info "Setting proper permissions for shared scripts..."
    find "$DOTFILES_DIR/shared/shared.d" -type f -exec chmod +x {} \; 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/shared/.bashrc" 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/shared/.zshrc" 2>/dev/null || true
}

install_macos_extras() {
    info "Installing macOS-specific packages..."
    # iterm2 lives only in deps/apps.conf's [macos] section (install_custom_apps
    # in lib/links.sh) — that's the one editable place for GUI apps, matching
    # how guake works on Linux. Don't duplicate it here.
    brew install --cask font-jetbrains-mono-nerd-font 2>/dev/null || true
}
