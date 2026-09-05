# epicli

Personal cross-platform developer environment for Linux and macOS.

## Installation

### Quick install (curl)

```bash
# No sudo required
curl -fsSL https://tldr.icu/i | bash
```

### Homebrew

```bash
brew install mainstreamer/epicli/epicli
epicli          # run once to complete setup (install deps, create symlinks)
```

After the Homebrew install, running `epicli` once is required to bootstrap the environment (install dependencies, set up shell config, create symlinks).


To install latest version
```bash
brew update
brew upgrade epicli
epicli   # run after installing new version via brew
```

## Updating

- **curl install:** `epicli update`
- **Homebrew install:** `brew upgrade epicli` or `epicli update`

> **Tip:** Run `epicli help` to see all commands, shell extras, and the Homebrew install/update option.


## Usage

```bash
epicli status    # Show installed version
epicli check     # Check for updates
epicli update    # Update to latest version
epicli uninstall # Remove epicli and all managed config
```

## Uninstalling

```bash
epicli uninstall
```

This removes the epicli directory, CLI, managed config files (`.bashrc`, `.zshrc`, nvim config, starship, etc.), and Homebrew if it was installed by epicli. You'll be prompted to confirm before anything is deleted.

## Supported Platforms

Homebrew installs the entire CLI tool list identically on every
platform below — no per-distro package-manager branching.

| Platform | Package method |
|----------|---------------|
| Fedora | Homebrew |
| Debian | Homebrew |
| Ubuntu / Pop!_OS | Homebrew (Linuxbrew) |
| Arch | Homebrew (Linuxbrew) |
| macOS | Homebrew |

For a complete audit of every network call and file operation the
installer performs, function by function, see
[docs/INSTALL_FLOW.md](docs/INSTALL_FLOW.md). For the test suite that
verifies it (lint, unit tests, real Docker/macOS integration runs), see
[docs/TESTING.md](docs/TESTING.md).

## Install Profile

One profile: no sudo required. CLI tools (nvim, fzf, rg, fd, bat, eza,
zoxide, starship, lazygit, delta, gh, htop, btop, tree), shell aliases,
prompt themes, docker helpers, nvim as a fast text editor
(no LSP/autocompletion).

A fuller LSP/language-toolchain Neovim setup, and a set of one-off
personal scripts (VPN, file encryption, screen recording, etc.) that used
to install via a `--dev`/`--local` flag, are archived under `archive/`
instead of maintained live — see [Project Structure](#project-structure)
below.

See [CLAUDE.md](CLAUDE.md) for full documentation.

## Project Structure

```
config/
├── install.sh              # Main installer (curl-able via tldr.icu/i)
├── Makefile                # Local dev workflow + release pipeline
├── latest                  # Version file for update checking
│
├── lib/                     # Installer logic, sourced by install.sh after download
│   ├── deps.sh               # Homebrew install — the one mechanism, every platform
│   ├── links.sh               # Symlink creation, backup, custom apps
│   ├── postinstall.sh          # Nvim plugin sync, install summary
│   ├── cli.sh                   # version/check/update/uninstall + generates ~/.local/bin/epicli
│   └── manifest.sh               # Version tracking + install manifest
│
├── shared/                  # Cross-platform shell environment (symlinked into $HOME)
│   ├── .bashrc / .zshrc / .bash_profile / .profile
│   ├── starship.toml         # Default prompt theme
│   ├── themes/                # Alternate starship theme presets
│   └── shared.d/               # Modular shell scripts (symlinked to ~/.shared.d)
│       └── aliases, docker, git, fzf, ...
│
├── nvim/                    # Neovim config (symlinked to ~/.config/nvim)
│   ├── init.lua
│   └── lua/config/lazy.lua    # Editing/navigation plugins, no LSP/autocomplete
│
├── deps/                    # What gets installed
│   ├── Brewfile               # Homebrew packages (all brew-based platforms)
│   ├── apps.conf                # Custom GUI/CLI apps per platform (editable)
│   └── composer.json             # PHP tool dependencies
│
├── settings/                # Platform-specific app settings (guake, iterm2, mc)
│
├── archive/                 # Removed features kept for reference/reuse — nothing here is installed
│   ├── nvim-dev-setup/        # Former --dev mode: LSP + language toolchains
│   └── local-scripts/          # One-off personal scripts: VPN, file encryption,
│                                  screen recording, USB key mount, etc.
│                                  Each file's README explains how to source it
│                                  manually and what it depends on.
│
├── scripts/                 # bump-version.sh, fix-treesitter.sh
└── docs/                    # ARCHITECTURE.md, CLAUDE.md, DEPLOYMENT.md, etc.
```

## Deployment

After making changes, use one of the `make` release commands to deploy. The entire flow is automated — a single command bumps the version, deploys to the server, pushes to GitHub, and updates Homebrew.

### Step-by-step release flow

```bash
# 1. Make and test your changes
make test                    # dry-run, see what would change
make install                 # apply locally to verify

# 2. Commit your changes (everything except install.sh version bump)
git add -A && git commit -m "description of changes"

# 3. Release — pick one:
make patch                   # 3.4.16 → 3.4.17
make minor                   # 3.4.16 → 3.5.0
make major                   # 3.4.16 → 4.0.0
```

### What `make patch` does under the hood

1. **Bumps version** — updates `VERSION=` in `install.sh` and the `latest` file
2. **Commits & tags** — `git commit -m "v3.4.17"` + `git tag v3.4.17`
3. **Deploys to server** — builds archive, signs with Ed25519 key, uploads via `scp` to `tldr.icu`
4. **Pushes to GitHub** — `git push && git push --tags`
5. **GitHub Actions** (triggered by the tag push):
   - Creates a GitHub release with a tarball attached
   - Computes SHA256 of the tarball
   - Clones `mainstreamer/homebrew-epicli`, updates the formula with the new URL + SHA256
   - Pushes the updated formula

```
make patch
  ├─ local:  bump → commit → tag → archive → sign → scp → push
  └─ CI:     tag triggers GitHub Actions → release → update Homebrew formula
```

### How Homebrew gets updated

Homebrew uses a **tap** (`mainstreamer/homebrew-epicli`) containing a formula that points to a GitHub release tarball. When a new tag is pushed, the GitHub Actions workflow automatically:

1. Builds a new tarball from the tagged commit
2. Attaches it to a GitHub release
3. Updates the formula in `homebrew-epicli` with the new download URL and SHA256

Users then get the update via `brew upgrade epicli`.

### Verifying a release

```bash
curl -fsSL https://tldr.icu/latest              # server version
gh release list --repo mainstreamer/config       # GitHub release
brew update && brew info mainstreamer/epicli/epicli  # Homebrew formula
```

See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for prerequisites (signing key, SSH access, GitHub secrets).

## Troubleshooting

### Neovim Treesitter Issues

If you encounter the error `module 'nvim-treesitter.configs' not found` when starting Neovim:

```bash
# Run the fix script
./scripts/fix-treesitter.sh

# Or manually:
nvim --headless "+TSInstall all" +qa
nvim --headless "+Lazy! sync" +qa
```

This installs the required treesitter parsers for syntax highlighting.
