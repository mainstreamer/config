# Architecture

## Overview

epicli is a cross-platform dotfiles manager that installs CLI tools, shell configuration, and Neovim setup. It supports Fedora, Debian, Ubuntu, Pop!_OS, Arch, and macOS.

Neovim is a fast text editor (Treesitter, Telescope, file tree, git signs,
terminal, etc.) with no LSP/autocompletion — see `archive/nvim-dev-setup/`
for an archived LSP + language-toolchain setup that used to be installed
via `--dev` mode, if that's ever needed again.

One install profile: everything installs unconditionally, no sudo
required. A former `--local` mode added personal-machine-only shell
scripts (VPN, encryption, screen recording, etc.) — those are archived
at `archive/local-scripts/` with instructions to source them manually.

For a complete function-by-function trace of every network call and
file operation the installer performs, see
[docs/INSTALL_FLOW.md](INSTALL_FLOW.md) — keep it in sync with any
change made here.

## How Installation Works

The bootstrap follows a two-phase architecture:

```
curl https://tldr.icu/i | bash
  |
  v
install.sh (runs standalone, no dependencies)
  |
  |- Phase 1: Bootstrap
  |   |- parse_args()       Parse --deps-only, --stow-only
  |   |- setup_config_dir() Download repo archive to ~/.epicli
  |   |- detect_os()        Identify platform and distro
  |
  |- source_libs()          Load lib/*.sh from the downloaded repo
  |
  |- Phase 2: Install (functions from lib/)
      |- install_deps()     Install CLI tools (Homebrew, identically on every platform)
      |- link_configs()     Create symlinks for shell, nvim, starship
      |- post_install()     Sync nvim plugins
      |- save_version()     Write version file
      |- generate_manifest() Write manifest of installed tools
      |- install_cli()      Generate ~/.local/bin/epicli helper
      |- print_summary()    Show next steps
```

Phase 1 code lives in `install.sh` itself because it must run before the repo is available. Phase 2 code lives in `lib/` files that are sourced after the repo is downloaded.

## Directory Map

```
install.sh              Orchestrator + bootstrap (standalone entry point)
lib/
  deps.sh               Homebrew install — the one mechanism, every platform
  links.sh              Symlink creation, backup, custom apps
  postinstall.sh        Nvim plugin sync, installation summary
  cli.sh                CLI commands: version, check, update, uninstall
  manifest.sh           Version tracking and manifest generation
deps/
  Brewfile              Brew packages (all brew-based platforms)
  apps.conf             Custom apps per platform ([linux], [macos], [cli])
  composer.json         PHP tool dependencies
shared/
  .bashrc               Linux shell entry point
  .zshrc                macOS/Zsh entry point
  .bash_profile         SSH login shell entry
  .profile              POSIX fallback
  starship.toml         Starship prompt theme
  shared.d/             Modular shell scripts (symlinked to ~/.shared.d)
nvim/                   Neovim config (symlinked to ~/.config/nvim) — no LSP
archive/                Archived features kept for reference/reuse (not installed)
settings/               App-specific settings (guake, iterm2)
scripts/                Dev utilities (bump-version.sh, fix-treesitter.sh)
docs/                   Documentation
```

## install.sh

Contains only code needed for standalone bootstrap:

| Section | Purpose |
|---------|---------|
| Constants | PROJECT_NAME, VERSION, URLs, paths, colors |
| Logging | `info()`, `ok()`, `warn()`, `error()` |
| Utilities | `maybe_sudo()`, `check_commands_present()`, `print_install_hint()` |
| Bootstrap | `setup_config_dir()`, `detect_os()` |
| Args | `parse_args()`, `show_help()` |
| Loader | `source_libs()` |
| Main | `main()` — orchestration only |

## lib/ Files

| File | Responsibility | Key Functions |
|------|---------------|---------------|
| `deps.sh` | Install every CLI tool via Homebrew, on every platform | `install_deps()`, `install_homebrew()` (bootstraps brew, incl. one-time native-package-manager prereqs), `install_brew_packages()` (`brew bundle --file=deps/Brewfile`), `install_macos_extras()` |
| `links.sh` | Filesystem setup | `link_configs()`, `link_shell()`, `link_nvim()`, `link_starship()`, `install_custom_apps()`, `backup_existing()` |
| `postinstall.sh` | Post-install tasks | `post_install()`, `print_summary()` |
| `cli.sh` | CLI commands + helper generator | `cmd_version()`, `cmd_check()`, `cmd_update()`, `cmd_force_update()`, `cmd_uninstall()`, `install_cli()` |
| `manifest.sh` | Version and manifest | `get_local_version()`, `get_remote_version()`, `save_version()`, `generate_manifest()` |

## How to Add a New Distro

1. Add detection to `detect_os()` in `install.sh`
2. If it can't already bootstrap Homebrew via an existing prereq branch,
   add a `case "$DISTRO"` arm in `install_homebrew()` (`lib/deps.sh`) for
   installing git/gcc/make/curl via its native package manager
3. Nothing else — the tool list itself (`deps/Brewfile`) and every other
   step is already identical for every platform

## How to Add a New CLI Tool

Add it to `deps/Brewfile`. That's the single source of truth — it
installs identically on every supported platform via `brew bundle`.
