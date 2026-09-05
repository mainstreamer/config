# Archived: full dev environment setup (LSP + language toolchains)

Removed from epicli on 2026-09-04. Kept here — not wired into the live
install — so the work isn't lost if a future project wants the same setup.
Nothing in this folder is sourced or loaded by the live repo.

## Why it was removed

Neovim hadn't been used for LSP-driven development in a long time, and
maintaining language-runtime installers + LSP wiring across six distros
(Fedora, Debian, Ubuntu, Pop!_OS, Arch, plus macOS) was consistently the
largest source of install-script complexity for a feature that wasn't
in active use. Neovim stays as a "fancy text editor" (Treesitter,
Telescope, file tree, git signs, terminal, etc.) with no LSP/autocomplete.

## What `--dev` mode used to provide

- **Neovim**: Mason (LSP installer), nvim-cmp + cmp-nvim-lsp + LuaSnip
  (autocompletion), none-ls (formatters/linters: black, phpcs,
  php-cs-fixer), Trouble (LSP diagnostics list), full-language Treesitter
  parsers (js, py, php, html, css, rust, go, c, ruby), nvim-autopairs
  wired into cmp, autoformat-on-save for `*.rs` files.
- **LSP servers wired into Neovim**: `phpactor` (PHP), `ts_ls` + `eslint`
  (JS/TS), `gopls` (Go), `pyright` (Python), `rust-analyzer` (Rust, via
  rustup component).
- **Language runtimes**: Node, PHP, Python, Go, Rust — installed via
  Homebrew (Fedora/Debian/macOS) or apt/pacman + rustup/composer
  (Ubuntu/Pop!_OS/Arch).
- **GUI extras** (Linux only, sudo required): guake terminal + its config,
  Nerd Fonts (Hack).

## Files in this folder

- `lazy.lua` — the Neovim plugin spec (`lazy.nvim`) that wired up
  everything above. The `vim.lsp.config(...)` block and the `nvim-cmp`
  setup that used to sit at the bottom of the live `init.lua` are
  reproduced inline near the top of this file's history — check git log
  on this path from before the archive move for the exact original
  `init.lua` if you need the LSP config block verbatim.
- `devtools.sh` — installer functions: `setup_rust()`, `install_php_tools()`
  (composer global phpactor/phpcs/php-cs-fixer), `install_ubuntu_dev_packages()`
  (apt + npm + pip + go install for LSP servers), `install_nerd_fonts()`,
  `configure_guake()`.
- `Brewfile.dev` — Homebrew equivalent (node/typescript-language-server,
  php/composer, python@3/pyright, rustup-init/rust-analyzer, go/gopls) for
  the brew-based install path (macOS, Fedora, Debian).
- `deps-dev-fragments.sh` — the dev-only branches deleted from
  `lib/deps.sh` and `lib/links.sh` (Arch dev packages + AUR phpactor,
  `install_linux_extras()`, and the nvim standard/dev marker-file logic),
  kept as commented reference since they were inline in shared files
  rather than their own module.

## How it was wired in (for reuse elsewhere)

- `install.sh` had a `--dev` flag setting `DEV_MODE=true`, checked
  throughout `lib/deps.sh` / `lib/links.sh` / `lib/devtools.sh` to decide
  whether to install the above.
- Neovim picked dev vs. standard config via an `NVIM_STANDARD=1` env var
  or a `~/.config/nvim/.standard` marker file, checked at the top of
  `init.lua`.
- `lib/manifest.sh` recorded a `[dev-tools]` section in the install
  manifest listing which of node/tsc/php/composer/python3/rustc/go/gopls/
  pyright/rust-analyzer were present.

## If you want a dev toolchain again

The live recommendation (as of this archive) is Docker/devcontainers
rather than reinstalling language runtimes + LSPs directly on the host —
run Neovim inside the dev container so LSPs live in the image, not
scattered across every machine's package manager. That avoids redoing
the six-distro installer work this folder represents.
