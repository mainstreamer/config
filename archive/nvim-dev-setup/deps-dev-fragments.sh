#!/usr/bin/env bash
# Archived dev-only fragments removed from lib/deps.sh and lib/links.sh
# on 2026-09-04 when --dev mode was deleted. Not sourced by anything —
# reference only, for reuse in a future project.

# ------------------------------------------------------------------------------
# From install_arch_packages() in lib/deps.sh — dev package additions
# ------------------------------------------------------------------------------
#   packages="$packages nodejs npm php composer python python-pip \
#       go gopls rust rust-analyzer pyright"
#
#   # Dev-only: typescript-language-server via npm
#   if command -v npm &>/dev/null; then
#       maybe_sudo npm install -g typescript typescript-language-server 2>/dev/null || \
#           npm install -g --prefix "$HOME/.local" typescript typescript-language-server 2>/dev/null || true
#   fi
#
#   # AUR extra (via yay/paru)
#   if [ -n "$aur_helper" ]; then
#       info "Installing AUR packages via $aur_helper..."
#       $aur_helper -S --noconfirm phpactor 2>/dev/null || warn "phpactor AUR install failed"
#   fi

# ------------------------------------------------------------------------------
# From install_ubuntu_packages() in lib/deps.sh — dev package installer
# (called install_ubuntu_dev_packages(), which lived in devtools.sh — see
# devtools.sh in this folder for the full function body)
# ------------------------------------------------------------------------------
#   maybe_sudo apt install -y \
#       nodejs npm php php-cli composer python3 python3-pip golang-go
#   npm install -g typescript typescript-language-server
#   pip3 install --user pyright
#   go install golang.org/x/tools/gopls@latest

# ------------------------------------------------------------------------------
# install_linux_extras() — full function body, formerly in lib/deps.sh,
# called unconditionally from install_deps() when DEV_MODE=true
# ------------------------------------------------------------------------------
# install_linux_extras() {
#     info "Installing Linux-specific packages..."
#
#     # phpactor via composer
#     if command -v composer &>/dev/null && ! command -v phpactor &>/dev/null; then
#         composer global require phpactor/phpactor 2>/dev/null || warn "phpactor install failed"
#     fi
#
#     # GUI tools (needs sudo)
#     case "$DISTRO" in
#         fedora)
#             maybe_sudo dnf install -y guake feh dconf 2>/dev/null || warn "Some dnf packages failed"
#             ;;
#         debian|ubuntu|popos)
#             maybe_sudo apt install -y guake feh dconf-cli 2>/dev/null || warn "Some apt packages failed"
#             ;;
#         arch)
#             maybe_sudo pacman -S --noconfirm guake feh dconf 2>/dev/null || warn "Some pacman packages failed"
#             ;;
#     esac
#
#     install_nerd_fonts   # see devtools.sh
#     configure_guake      # see devtools.sh
# }

# ------------------------------------------------------------------------------
# From link_configs() in lib/links.sh — nvim standard/dev marker file
# ------------------------------------------------------------------------------
#   if [ "$DEV_MODE" != true ]; then
#       touch "$HOME/.config/nvim/.standard"
#   else
#       rm -f "$HOME/.config/nvim/.standard"
#   fi
#
# init.lua read this (or NVIM_STANDARD=1 env var) to decide whether to
# require('config.lazy-standard') instead of the full dev config.
