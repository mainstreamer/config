# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Personal developer environment configuration for Linux and macOS. Unified cross-platform configs with smart platform detection. One install profile.

**Repository**: https://github.com/mainstreamer/config

## Installer Maintenance

**Any change to `install.sh` or `lib/*.sh` must be reflected in
[docs/INSTALL_FLOW.md](INSTALL_FLOW.md) in the same commit.** That
document is a complete, function-by-function trace of every network call
and file operation the installer performs — it's the audit trail for
what this repo does to a user's machine. Adding/removing a function,
changing what it downloads or writes, or changing which platform branch
calls it all require an update there. Treat a diff to the installer
without a matching diff to that doc as incomplete.

There's also an automated test suite covering this code (lint + unit +
real Docker/macOS integration runs) — see
[docs/TESTING.md](TESTING.md). Run `make test-lint test-unit` before
committing installer changes; CI runs all three tiers on every push/PR.

## Quick Install

```bash
# Option 1: Direct (one step)
curl -fsSL https://tldr.icu/i | bash

# Option 2: Homebrew (then run epicli once to complete setup)
brew install mainstreamer/epicli/epicli && epicli
```

## What gets installed

- **CLI tools**: eza, bat, zoxide, fzf, fd, rg, delta, starship, lazygit, gh
- **Shell**: aliases, prompt, docker helpers, dependency checker
- **Nvim**: Treesitter, telescope, file tree, git signs, terminal — no LSP/autocompletion

Two feature sets that used to install automatically are now archived
instead of maintained live:
- `archive/nvim-dev-setup/` — a fuller LSP + language-toolchain Neovim
  setup (Rust/Go/PHP/Node/Python runtimes + LSP servers), formerly
  `--dev` mode.
- `archive/local-scripts/` — one-off personal-machine scripts (rec,
  hidevpn, enc, key, unglitch, cleanup), formerly `--local` mode. Each
  has a README explaining what it does and how to source it manually.

## Makefile Commands

```bash
# Remote install (fresh system)
make install-remote              # Install from GitHub

# Local development
make install                     # Full local install (auto-backup first)
make install-deps                # Packages only, no symlinks
make install-links               # Symlinks only
make install-apps                # Install apps from apps.conf
make test                        # Dry-run, show what would happen

# Backup & Rollback
make backup                      # Create backup
make rollback                    # Restore most recent backup
make rollback DATE=20260117-143052  # Restore specific backup
make list-backups                # List available backups

# Utilities
make nvim                        # Install nvim only (with backup)
make fonts                       # Install Nerd Fonts (Linux)
make guake-config                # Apply guake config (Linux)
make uninstall                   # Remove symlinks
make clean                       # Remove build artifacts

# Versioning
make version                     # Show current version
make bump-patch                  # 2.0.0 -> 2.0.1
make bump-minor                  # 2.0.0 -> 2.1.0
make bump-major                  # 2.0.0 -> 3.0.0
make deploy                      # Deploy to tldr.icu server
```

## Repository Structure

```
config/
├── install.sh              # Main installer (curl-able via tldr.icu/i)
├── Makefile                # All operations
├── latest                  # Version file for update checking
│
├── shared/                 # Cross-platform shell environment
│   ├── .bashrc             # Linux entry point
│   ├── .zshrc              # macOS entry point
│   ├── themes/             # Starship theme presets (symlinked to ~/.config/)
│   └── shared.d/           # Shared scripts (work in bash & zsh)
│       ├── aliases         # Common aliases + cheatsheets (eza, bat, zoxide, git, fzf, btop...)
│       ├── docker          # Docker helpers
│       ├── git             # Git enhancements (delta, lazygit)
│       ├── fzf             # fzf key-bindings and helpers
│       ├── broot           # Interactive tree browser (br, cd-on-exit)
│       ├── crypto          # Hashing, signatures, certs, password generation
│       ├── theme-switcher  # Switch starship prompt themes
│       ├── dec             # URL decoder
│       ├── enc             # Base64 encode/decode (b64, b64d)
│       ├── reindex         # sync alias
│       ├── depcheck        # Dependency checker (reads dep.lst)
│       └── dep.lst         # Expected tools list
│
│   Personal one-off scripts (VPN, file encryption, screen recording, USB
│   key mount, media cleanup, GDM restart) used to live in shared/local.d/
│   — archived at archive/local-scripts/, see that folder's README.
│
├── nvim/                   # Neovim config (symlinked to ~/.config/nvim)
│   ├── init.lua            # Entry point
│   └── lua/config/
│       └── lazy.lua            # Plugin spec: editing, no LSP/autocomplete
│
├── deps/                   # Dependency lists (what to install)
│   ├── Brewfile            # Homebrew packages
│   ├── apps.conf           # Custom apps (editable)
│   └── composer.json       # PHP tools
│
├── settings/               # Platform-specific app settings
│   ├── linux/guake.dconf
│   └── macos/              # iterm2 profile + keybindings
│
├── archive/                # Archived features kept for reference/reuse
│   └── nvim-dev-setup/     # Former --dev mode: LSP + language toolchains
│
└── scripts/
    └── bump-version.sh     # Version bumper
```

## Where Configs Are Installed

```
~/.bashrc               → repo/shared/.bashrc          (Linux)
~/.zshrc                → repo/shared/.zshrc           (macOS)
~/.shared.d/            → repo/shared/shared.d/        (both)
~/.config/nvim/         → repo/nvim/
~/.config/starship.toml → repo/shared/starship.toml
```

**Repo location**: `~/.epicli` (curl install) or wherever you clone it

**Backups**: `~/.epicli-backups/YYYYMMDD-HHMMSS/`

## Shell Scripts

Scripts in `shared.d/` are sourced by both `.bashrc` and `.zshrc`. Write POSIX-compatible shell or use `$SHELL_TYPE` variable:

```bash
if [ "$SHELL_TYPE" = "zsh" ]; then
    # zsh-specific code
fi
```

To disable a script: rename to `*.archived`

### Cleanup Function

```bash
cleanup        # Organize media files from last 1 day
cleanup 7      # From last 7 days
```

Finds video/image files >512KB, moves to `~/Documents/Cleanup/YYYY-MM-DD/` folders by creation date.

## Key Bindings (Neovim)

- `<Space>` - Leader
- `<leader>ff` - Find files
- `<leader>fg` - Live grep
- `<C-n>` - File tree
- `ttt` - Terminal
- `<leader>tg` - Lazygit

## Version Management

```bash
epicli status    # Show installed version
epicli check     # Compare with remote (tldr.icu/latest)
epicli update    # Update to latest
```

## Supported Platforms

Homebrew installs the entire CLI tool list identically on every
platform — no per-distro package-manager branching.

| OS | Package Manager |
|----|-----------------|
| Fedora | Homebrew |
| Debian | Homebrew |
| Ubuntu/Pop!_OS | Homebrew (Linuxbrew) |
| Arch | Homebrew (Linuxbrew) |
| macOS | Homebrew |

On Arch/Ubuntu/Pop!_OS, tools installed this way live outside your
system package manager's purview — they update via `epicli update`
(which runs `brew upgrade`), not `pacman -Syu`/`apt upgrade`.

## Development Workflow

1. Make changes locally
2. `make test` - see what would happen
3. `make install` - apply changes (auto-backup)
4. If broken: `make rollback`
5. `make bump-patch` then `make deploy` to publish
