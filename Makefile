# Makefile for epicli management
# ================================
#
# Install:      curl -fsSL https://tldr.icu/i | bash
# Local dev:    make install, make test

SHELL := /bin/bash
DOTFILES_DIR := $(shell pwd)
BACKUP_DIR := $(HOME)/.epicli-backups
TIMESTAMP := $(shell date +%Y%m%d-%H%M%S)

# Detect platform
UNAME := $(shell uname -s)
ifeq ($(UNAME),Darwin)
    PLATFORM := macos
else
    PLATFORM := linux
endif

.PHONY: help install install-remote install-deps install-links install-apps \
        backup rollback list-backups test test-unit test-lint test-integration \
        uninstall clean \
        starship-preset fonts guake-config \
        bump-patch bump-minor bump-major deploy archive sign

# Colors
CYAN := \033[1;36m
GREEN := \033[1;32m
YELLOW := \033[1;33m
WHITE := \033[1;37m
DIM := \033[2m
RESET := \033[0m

# =============================================================================
# HELP
# =============================================================================
help:
	@printf "\n"
	@printf "$(CYAN)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RESET)\n"
	@printf "$(WHITE)  epicli$(RESET)  $(DIM)platform: $(PLATFORM)$(RESET)\n"
	@printf "$(CYAN)━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━$(RESET)\n"
	@printf "\n"
	@printf "$(YELLOW)INSTALL:$(RESET) $(GREEN)curl -fsSL https://tldr.icu/i | bash$(RESET)\n"
	@printf "$(YELLOW)REMOTE$(RESET) $(DIM)(fresh system)$(RESET)\n"
	@printf "  $(GREEN)make install-remote$(RESET)          Install from GitHub (no sudo required)\n"
	@printf "\n"
	@printf "$(YELLOW)LOCAL$(RESET) $(DIM)(development)$(RESET)\n"
	@printf "  $(GREEN)make install$(RESET)                 Full local install (deps + links)\n"
	@printf "  $(GREEN)make install-deps$(RESET)            Install packages only\n"
	@printf "  $(GREEN)make install-links$(RESET)           Create symlinks only\n"
	@printf "  $(GREEN)make install-apps$(RESET)            Install apps from deps/apps.conf\n"
	@printf "  $(GREEN)make test$(RESET)                    Dry-run, show what would happen\n"
	@printf "  $(GREEN)make test-lint$(RESET)               shellcheck install.sh + lib/*.sh\n"
	@printf "  $(GREEN)make test-unit$(RESET)               Run unit tests (tests/run.sh)\n"
	@printf "  $(GREEN)make test-integration$(RESET)        Run install.sh in a Docker container\n"
	@printf "  $(DIM)  DISTRO=fedora:latest|debian:latest|ubuntu:latest|archlinux:latest$(RESET)\n"
	@printf "\n"
	@printf "$(YELLOW)BACKUP & ROLLBACK$(RESET)\n"
	@printf "  $(GREEN)make backup$(RESET)                  Create backup of current config\n"
	@printf "  $(GREEN)make rollback$(RESET)                Restore most recent backup\n"
	@printf "  $(GREEN)make rollback DATE=xxx$(RESET)       Restore specific backup\n"
	@printf "  $(GREEN)make list-backups$(RESET)            List available backups\n"
	@printf "\n"
	@printf "$(YELLOW)CUSTOMIZATION$(RESET)\n"
	@printf "  $(GREEN)make starship-preset$(RESET)         Install starship theme\n"
	@printf "  $(DIM)  PRESET=gruvbox-rainbow      (default)$(RESET)\n"
	@printf "  $(DIM)  PRESET=tokyo-night          Popular presets: pastel-powerline,$(RESET)\n"
	@printf "  $(DIM)                              nerd-font-symbols, pure-preset$(RESET)\n"
	@printf "\n"
	@printf "$(YELLOW)UTILITIES$(RESET)\n"
	@printf "  $(GREEN)make fonts$(RESET)                   Install Nerd Fonts (Linux)\n"
	@printf "  $(GREEN)make guake-config$(RESET)            Apply guake config (Linux)\n"
	@printf "  $(GREEN)make uninstall$(RESET)               Remove all symlinks\n"
	@printf "  $(GREEN)make clean$(RESET)                   Remove build artifacts\n"
	@printf "\n"
	@printf "$(YELLOW)VERSIONING$(RESET)\n"
	@printf "  $(GREEN)make version$(RESET)                 Show current version\n"
	@printf "  $(GREEN)make bump-patch$(RESET)              Bump patch (2.0.0 -> 2.0.1)\n"
	@printf "  $(GREEN)make bump-minor$(RESET)              Bump minor (2.0.0 -> 2.1.0)\n"
	@printf "  $(GREEN)make bump-major$(RESET)              Bump major (2.0.0 -> 3.0.0)\n"
	@printf "  $(GREEN)make archive$(RESET)                 Create master.tar.gz\n"
	@printf "  $(GREEN)make sign$(RESET)                    Sign install.sh → install.sh.sig\n"
	@printf "  $(GREEN)make deploy$(RESET)                  Sign + deploy to server (script + sig + archive)\n"
	@printf "  $(GREEN)make patch$(RESET)                  Bump patch, deploy to server, push (triggers GH release + Homebrew)\n"
	@printf "  $(GREEN)make minor$(RESET)                  Bump minor version (same flow)\n"
	@printf "  $(GREEN)make major$(RESET)                  Bump major version (same flow)\n"
	@printf "  $(DIM)  SERVER=tldr.icu DEPLOY_PATH=/srv/dotfiles$(RESET)\n"
	@printf "\n"

# =============================================================================
# REMOTE - Install from GitHub
# =============================================================================
install-remote:
	@echo "Installing from GitHub..."
	curl -fsSL https://tldr.icu/i | bash

# =============================================================================
# LOCAL - Development install
# =============================================================================
# --skip-verify: these run the local (possibly uncommitted) working tree,
# which won't match whatever signature is currently deployed — see
# docs/INSTALL_FLOW.md's verify_signature() section.
install: backup
	@echo "Running local install..."
	@$(DOTFILES_DIR)/install.sh --skip-verify

install-deps:
	@echo "Installing dependencies only..."
	@$(DOTFILES_DIR)/install.sh --deps-only --skip-verify

install-links: backup
	@echo "Creating symlinks only..."
	@$(DOTFILES_DIR)/install.sh --stow-only --skip-verify

install-apps:
	@echo "Installing apps from deps/apps.conf..."
	@$(DOTFILES_DIR)/install.sh --apps-only --skip-verify

# =============================================================================
# TESTING
# =============================================================================
test:
	@echo ""
	@echo "=== DRY RUN - What would happen ==="
	@echo ""
	@echo "Platform: $(PLATFORM)"
	@echo "Config dir: $(DOTFILES_DIR)"
	@echo ""
	@echo "Configs to install (copied, not symlinked):"
	@echo "  ~/.bashrc <- $(DOTFILES_DIR)/shared/.bashrc"
	@echo "  ~/.zshrc <- $(DOTFILES_DIR)/shared/.zshrc"
	@echo "  ~/.shared.d <- $(DOTFILES_DIR)/shared/shared.d"
	@echo "  ~/.config/nvim <- $(DOTFILES_DIR)/nvim"
	@echo "  ~/.config/starship.toml <- $(DOTFILES_DIR)/shared/themes/starship.toml"
	@echo ""
	@echo "Current state:"
	@[ -e ~/.bashrc ] && echo "  ~/.bashrc exists (will be backed up on first install)" || echo "  ~/.bashrc missing (fresh install)"
	@[ -e ~/.config/nvim ] && echo "  ~/.config/nvim exists (will be backed up on first install)" || echo "  ~/.config/nvim missing (fresh install)"
	@echo ""
	@echo "Apps from deps/apps.conf [$(PLATFORM)] — see 'make install-apps' to preview/install:"
	@sed -n '/^\[$(PLATFORM)\]/,/^\[/p' deps/apps.conf 2>/dev/null | sed '1d;/^\[/d' | grep -v '^#' | grep -v '^$$' | head -10 | while read app; do \
		if command -v $$app &>/dev/null; then \
			echo "  $$app (installed)"; \
		else \
			echo "  $$app (will install)"; \
		fi; \
	done || echo "  (none configured)"
	@echo ""

test-unit:
	@bash tests/run.sh

test-lint:
	@shellcheck install.sh lib/*.sh

# Run the real installer end-to-end inside a throwaway Docker container.
# DISTRO picks the image; defaults to Arch since its tool-install
# mechanism changed the most in the Homebrew-everywhere unification.
DISTRO ?= archlinux:latest

test-integration:
	@echo "Running integration test in $(DISTRO)..."
	@docker run --rm -v "$(DOTFILES_DIR):/repo:z" -w /repo "$(DISTRO)" \
		bash tests/integration/run.sh

# =============================================================================
# BACKUP & ROLLBACK
# =============================================================================
# Uses the same "v<version>-<timestamp>" naming as install.sh's own
# pre-overwrite backups, so both write into one consistent $(BACKUP_DIR).
BACKUP_NAME = v$(VERSION)-$(TIMESTAMP)

backup:
	@mkdir -p $(BACKUP_DIR)/$(BACKUP_NAME)
	@echo "Creating backup at $(BACKUP_DIR)/$(BACKUP_NAME)..."
	@[ -f ~/.bashrc ] && [ ! -L ~/.bashrc ] && cp ~/.bashrc $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -f ~/.zshrc ] && [ ! -L ~/.zshrc ] && cp ~/.zshrc $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -f ~/.bash_profile ] && [ ! -L ~/.bash_profile ] && cp ~/.bash_profile $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -f ~/.profile ] && [ ! -L ~/.profile ] && cp ~/.profile $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -d ~/.bashrc.d ] && [ ! -L ~/.bashrc.d ] && cp -r ~/.bashrc.d $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -d ~/.zshrc.d ] && [ ! -L ~/.zshrc.d ] && cp -r ~/.zshrc.d $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -d ~/.shared.d ] && [ ! -L ~/.shared.d ] && cp -r ~/.shared.d $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -d ~/.config/nvim ] && [ ! -L ~/.config/nvim ] && cp -r ~/.config/nvim $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@[ -f ~/.config/starship.toml ] && [ ! -L ~/.config/starship.toml ] && cp ~/.config/starship.toml $(BACKUP_DIR)/$(BACKUP_NAME)/ || true
	@echo "Backup complete: $(BACKUP_DIR)/$(BACKUP_NAME)"
	@echo "$(BACKUP_NAME)" > $(BACKUP_DIR)/.latest

# Restores exactly the set of files `backup` saves, one-to-one.
rollback:
	@if [ -n "$(DATE)" ]; then \
		RESTORE_DIR="$(BACKUP_DIR)/$(DATE)"; \
	elif [ -f $(BACKUP_DIR)/.latest ]; then \
		RESTORE_DIR="$(BACKUP_DIR)/$$(cat $(BACKUP_DIR)/.latest)"; \
	else \
		echo "No backup found. Use 'make list-backups' to see available backups."; \
		exit 1; \
	fi; \
	if [ ! -d "$$RESTORE_DIR" ]; then \
		echo "Backup not found: $$RESTORE_DIR"; \
		exit 1; \
	fi; \
	echo "Restoring from $$RESTORE_DIR..."; \
	[ -f "$$RESTORE_DIR/.bashrc" ] && rm -f ~/.bashrc && cp "$$RESTORE_DIR/.bashrc" ~/ && echo "  Restored .bashrc"; \
	[ -f "$$RESTORE_DIR/.zshrc" ] && rm -f ~/.zshrc && cp "$$RESTORE_DIR/.zshrc" ~/ && echo "  Restored .zshrc"; \
	[ -f "$$RESTORE_DIR/.bash_profile" ] && rm -f ~/.bash_profile && cp "$$RESTORE_DIR/.bash_profile" ~/ && echo "  Restored .bash_profile"; \
	[ -f "$$RESTORE_DIR/.profile" ] && rm -f ~/.profile && cp "$$RESTORE_DIR/.profile" ~/ && echo "  Restored .profile"; \
	[ -d "$$RESTORE_DIR/.bashrc.d" ] && rm -rf ~/.bashrc.d && cp -r "$$RESTORE_DIR/.bashrc.d" ~/ && echo "  Restored .bashrc.d"; \
	[ -d "$$RESTORE_DIR/.zshrc.d" ] && rm -rf ~/.zshrc.d && cp -r "$$RESTORE_DIR/.zshrc.d" ~/ && echo "  Restored .zshrc.d"; \
	[ -d "$$RESTORE_DIR/.shared.d" ] && rm -rf ~/.shared.d && cp -r "$$RESTORE_DIR/.shared.d" ~/ && echo "  Restored .shared.d"; \
	[ -d "$$RESTORE_DIR/nvim" ] && rm -rf ~/.config/nvim && cp -r "$$RESTORE_DIR/nvim" ~/.config/ && echo "  Restored nvim"; \
	[ -f "$$RESTORE_DIR/starship.toml" ] && rm -f ~/.config/starship.toml && cp "$$RESTORE_DIR/starship.toml" ~/.config/ && echo "  Restored starship.toml"; \
	echo "Rollback complete."

list-backups:
	@echo "Available backups in $(BACKUP_DIR):"
	@ls -1 $(BACKUP_DIR) 2>/dev/null | grep -v '.latest' | sort -r || echo "  (none)"
	@echo ""
	@[ -f $(BACKUP_DIR)/.latest ] && echo "Latest: $$(cat $(BACKUP_DIR)/.latest)" || true

# =============================================================================
# NVIM ONLY
# =============================================================================
# There's no standalone "nvim only" install path — the real installer
# copies (not symlinks) nvim alongside shell/starship/mc as one step.
# Use 'make install-links' for the equivalent, correct behavior.

# =============================================================================
# FONTS (Linux)
# =============================================================================
fonts:
ifeq ($(PLATFORM),linux)
	@echo "Installing Hack Nerd Font..."
	@mkdir -p $(HOME)/.local/share/fonts
	@if fc-list 2>/dev/null | grep -qi "Hack.*Nerd"; then \
		echo "Hack Nerd Font already installed"; \
	else \
		curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Hack.zip" -o /tmp/Hack-nerd-font.zip && \
		unzip -o /tmp/Hack-nerd-font.zip -d $(HOME)/.local/share/fonts/HackNerdFont 2>/dev/null && \
		rm -f /tmp/Hack-nerd-font.zip && \
		fc-cache -fv $(HOME)/.local/share/fonts 2>/dev/null && \
		echo "Hack Nerd Font installed"; \
	fi
else
	@echo "Nerd Fonts on macOS: brew install --cask font-hack-nerd-font"
endif

# =============================================================================
# GUAKE CONFIG (Linux)
# =============================================================================
guake-config:
ifeq ($(PLATFORM),linux)
	@if command -v guake &>/dev/null; then \
		if command -v dconf &>/dev/null; then \
			echo "Applying guake configuration..."; \
			dconf load /apps/guake/ < $(DOTFILES_DIR)/settings/linux/guake.dconf && \
			echo "Guake config applied"; \
		else \
			echo "dconf not found - install with: sudo apt install dconf-cli"; \
		fi; \
	else \
		echo "guake not installed"; \
	fi
else
	@echo "guake-config is Linux only"
endif

# =============================================================================
# UNINSTALL
# =============================================================================
# Delegates to the real uninstall flow (lib/cli.sh's cmd_uninstall) —
# configs are real copied files now, not symlinks, so a plain `rm` here
# would silently do nothing; cmd_uninstall already handles this correctly.
uninstall:
	@$(DOTFILES_DIR)/install.sh uninstall

# =============================================================================
# STARSHIP PRESET
# =============================================================================
PRESET ?= gruvbox-rainbow

starship-preset:
	@printf "$(CYAN)Installing starship preset: $(YELLOW)$(PRESET)$(RESET)\n"
	@starship preset $(PRESET) -o $(DOTFILES_DIR)/shared/themes/starship.toml
	@printf "$(GREEN)Done!$(RESET) Theme applied to shared/themes/starship.toml (the default theme)\n"
	@printf "$(DIM)Browse presets: https://starship.rs/presets/$(RESET)\n"

# =============================================================================
# CLEAN
# =============================================================================
clean:
	@rm -f *.tar.gz
	@echo "Cleaned build artifacts"

# =============================================================================
# VERSION MANAGEMENT
# =============================================================================
VERSION := $(shell grep '^VERSION=' install.sh | cut -d'"' -f2)

version:
	@echo "Current version: $(VERSION)"

patch:
	@./scripts/bump-version.sh patch

minor:
	@./scripts/bump-version.sh minor

major:
	@./scripts/bump-version.sh major

# Deploy to server
SERVER ?= tldr.icu
DEPLOY_PATH ?= /srv/dotfiles
ARCHIVE_NAME ?= master.tar.gz
SIGNING_KEY ?= $(HOME)/.epicli-signing.pem

# sign: sign install.sh and master.tar.gz with the local Ed25519 private key
sign:
	@if [ ! -f "$(SIGNING_KEY)" ]; then \
		echo "ERROR: signing key not found at $(SIGNING_KEY)"; \
		echo "Generate one with:"; \
		echo "  openssl genpkey -algorithm ed25519 -out $(SIGNING_KEY)"; \
		echo "  chmod 600 $(SIGNING_KEY)"; \
		echo "  openssl pkey -in $(SIGNING_KEY) -pubout   # copy into install.sh SIGNING_PUBLIC_KEY"; \
		exit 1; \
	fi
	@openssl pkeyutl -sign -inkey "$(SIGNING_KEY)" -out install.sh.sig -rawin -in install.sh
	@openssl pkeyutl -sign -inkey "$(SIGNING_KEY)" -out $(ARCHIVE_NAME).sig -rawin -in $(ARCHIVE_NAME)
	@printf "Signed: install.sh.sig (%s bytes)\n" "$$(wc -c < install.sh.sig)"
	@printf "Signed: $(ARCHIVE_NAME).sig (%s bytes)\n" "$$(wc -c < $(ARCHIVE_NAME).sig)"
	@openssl pkeyutl -verify -pubin \
		-inkey <(openssl pkey -in "$(SIGNING_KEY)" -pubout 2>/dev/null) \
		-sigfile install.sh.sig -rawin -in install.sh 2>/dev/null \
		&& echo "Self-check install.sh: OK" || (echo "Self-check install.sh FAILED"; exit 1)
	@openssl pkeyutl -verify -pubin \
		-inkey <(openssl pkey -in "$(SIGNING_KEY)" -pubout 2>/dev/null) \
		-sigfile $(ARCHIVE_NAME).sig -rawin -in $(ARCHIVE_NAME) 2>/dev/null \
		&& echo "Self-check $(ARCHIVE_NAME): OK" || (echo "Self-check $(ARCHIVE_NAME) FAILED"; exit 1)

deploy: archive sign
	@echo "Deploying v$(VERSION) to $(SERVER):$(DEPLOY_PATH)..."
	@scp install.sh install.sh.sig latest $(ARCHIVE_NAME) $(ARCHIVE_NAME).sig root@do:$(DEPLOY_PATH)/
	@ssh root@do "cp $(DEPLOY_PATH)/master.tar.gz $(DEPLOY_PATH)/v$(VERSION).tar.gz && cp $(DEPLOY_PATH)/master.tar.gz.sig $(DEPLOY_PATH)/v$(VERSION).tar.gz.sig"
	@rm -f $(ARCHIVE_NAME) install.sh.sig $(ARCHIVE_NAME).sig
	@echo "Done. Live at: https://$(SERVER)/i"
	@echo "Versioned:    https://$(SERVER)/v$(VERSION).tar.gz"
	@echo "Signatures: https://$(SERVER)/i.sig  https://$(SERVER)/master.tar.gz.sig"


archive:
	@echo "Creating $(ARCHIVE_NAME)..."
	@mkdir -p /tmp/config-master
	@rsync -a --exclude='.git' --exclude='*.tar.gz' --exclude='.DS_Store' . /tmp/config-master/
	@tar -czf $(ARCHIVE_NAME) -C /tmp config-master
	@rm -rf /tmp/config-master
	@printf "Created $(ARCHIVE_NAME) (%s)\n" "$$(du -h $(ARCHIVE_NAME) | cut -f1)"
