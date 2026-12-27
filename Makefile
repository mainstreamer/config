# Developer tasks. Run `make` to list them.

SHELL := /bin/bash
VERSION := $(shell cat latest)

# Release settings (see docs/RELEASING.md)
SSH_HOST    ?= root@do
DEPLOY_PATH ?= /srv/dotfiles
SIGNING_KEY ?= $(HOME)/.epicli-signing.pem
ARCHIVE     := master.tar.gz

.PHONY: help install uninstall lint unit test test-integration \
        fonts guake-config patch minor major archive sign deploy clean

help: ## List tasks
	@echo "epicli $(VERSION)"
	@grep -E '^[a-z-]+:.*##' Makefile | awk -F':.*## ' '{printf "  make %-18s %s\n", $$1, $$2}'

install: ## Install from this checkout
	@./install.sh

uninstall: ## Remove epicli from this machine
	@bash epicli uninstall

# --- Tests -------------------------------------------------------------------

test: lint unit ## Lint and unit tests

lint: ## shellcheck
	@shellcheck install.sh epicli lib/*.sh scripts/*.sh tests/run.sh tests/integration/run.sh

unit: ## Unit tests (no network, no installs)
	@bash tests/run.sh

DISTRO ?= fedora:latest
test-integration: ## Real install in Docker (DISTRO=debian:latest ...)
	@docker run --rm -v "$(CURDIR):/repo:ro,z" "$(DISTRO)" bash /repo/tests/integration/run.sh

# --- Linux desktop extras ----------------------------------------------------

fonts: ## Install Hack Nerd Font (Linux)
	@mkdir -p ~/.local/share/fonts/HackNerdFont
	@curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Hack.tar.xz \
		| tar -xJ -C ~/.local/share/fonts/HackNerdFont
	@fc-cache -f ~/.local/share/fonts
	@echo "Hack Nerd Font installed"

guake-config: ## Load the guake terminal settings (Linux)
	@dconf load /apps/guake/ < settings/linux/guake.dconf
	@echo "Guake settings applied"

# --- Release -----------------------------------------------------------------

patch minor major: ## Bump version, commit, tag, deploy and push
	@./scripts/release.sh $@

# Written elsewhere first: tar fails if the folder changes while it reads it.
archive:
	@out="$$(mktemp)" && tar -czf "$$out" \
		--exclude=.git --exclude=.idea --exclude=.claude --exclude=.DS_Store \
		--exclude='*.tar.gz' --exclude='*.sig' \
		-C .. "$(notdir $(CURDIR))" && mv -f "$$out" $(ARCHIVE)

# install.sh is signed too: epicli 4.0 and older check it when they update.
sign:
	@test -f "$(SIGNING_KEY)" || { echo "Signing key not found: $(SIGNING_KEY)"; exit 1; }
	@for file in install.sh $(ARCHIVE); do \
		openssl pkeyutl -sign -inkey "$(SIGNING_KEY)" -rawin -in $$file -out $$file.sig || exit 1; \
	done

deploy: archive sign ## Upload the current version to tldr.icu
	@scp install.sh install.sh.sig latest $(ARCHIVE) $(ARCHIVE).sig $(SSH_HOST):$(DEPLOY_PATH)/
	@$(MAKE) --no-print-directory clean
	@echo "Deployed $(VERSION): https://tldr.icu/i"

clean: ## Remove build files
	@rm -f $(ARCHIVE) *.sig
