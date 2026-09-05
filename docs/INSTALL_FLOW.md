# Installation Flow — Complete Call Chain

This document traces **every function call, network request, and file
operation** the installer performs, in execution order. It exists so
anyone (including future-you) can audit exactly what runs against the
network and the filesystem without reading five source files side by side.

**Maintenance rule: this document must be updated in the same commit as
any change to `install.sh` or `lib/*.sh`.** If you add, remove, or
change what a function calls, downloads, or touches on disk, reflect it
here. A stale version of this doc is worse than no doc — treat a diff to
`install.sh`/`lib/` without a matching diff here as incomplete.

---

## Part 1: Network calls inventory

Every host this installer can contact, and under what condition.

| Host | Purpose | Triggered by | Condition |
|---|---|---|---|
| `tldr.icu` | Download `install.sh`, the config archive, version file, signatures | `setup_config_dir`, `verify_signature`, `get_remote_version`, `cmd_update` | Always (primary source) |
| `github.com/mainstreamer/config` | Fallback archive download | `setup_config_dir` | Only if `tldr.icu` archive download fails |
| `gist.githubusercontent.com` (mainstreamer's gist) | Fetch the Ed25519 public key used for signature verification | `_load_pubkey` | Unless `--skip-verify` / `openssl` missing / Homebrew install |
| `raw.githubusercontent.com/Homebrew/install` | Run Homebrew's official installer — the **one** tool-install mechanism, every platform | `install_homebrew` | `brew` not already present |
| `raw.githubusercontent.com/Homebrew/install` (uninstall variant) | Run Homebrew's official uninstaller | `cmd_uninstall` | User confirms uninstall AND `/home/linuxbrew/.linuxbrew` exists |
| Homebrew's own package sources (bottles/formulae, not enumerated here — opaque to this repo) | Install every package in `deps/Brewfile` (the entire CLI tool list, identically on every platform), the nerd-font cask, plus anything in `deps/apps.conf` | `install_brew_packages`, `install_macos_extras`, `install_custom_apps` | Every platform |
| `apt`/`dnf`/`pacman` configured mirrors (opaque to this repo) | Install Homebrew's own prerequisites (git/gcc/make/curl) — a one-time bootstrap step before Homebrew exists to take over; also whatever's in `deps/apps.conf` | `install_homebrew` (prereqs), `install_custom_apps` | Distro-dependent, one-time |
| `tldr.icu/latest` | Check the remote version number | `get_remote_version` | `epicli check`, `epicli update` (no explicit version) |
| Homebrew's own update mechanism | `brew update` / `brew upgrade epicli` | `_brew_update` | Homebrew-install users running `update`/`force-update` |

**Everything above either uses `curl -fsSL` (sometimes piped straight to
`bash`) or delegates to a system package manager / Homebrew.** The
"install via official script piped to a shell" case —
`raw.githubusercontent.com/Homebrew/install` — is the highest-trust
operation in this codebase: this repo has no control over what that
script does once it starts running. As of 2026-09-05 it's also the
*only* such case: starship, zoxide, lazygit, gh, eza, delta, fd, bat,
ripgrep, etc. all install via `deps/Brewfile` now instead of a mix of
official install scripts and GitHub-release binary downloads — one
mechanism, not several per tool.

---

## Part 2: File operations inventory

Every path this installer reads from, writes to, or deletes, grouped by
target.

**Read (source of truth, never written by the installer):**
- `$DOTFILES_DIR/shared/*`, `$DOTFILES_DIR/nvim/*`, `$DOTFILES_DIR/deps/*`, `$DOTFILES_DIR/settings/*` — the repo content being installed

**Written / copied into `$HOME`:**
| Path | Written by | Notes |
|---|---|---|
| `~/.bashrc`, `~/.zshrc`, `~/.bash_profile`, `~/.profile` | `link_shell` | Old versions removed first (`rm -f`), then `cp` from repo (real files, not symlinks — a deliberate design choice so `epicli update` can't be broken by a dangling symlink) |
| `~/.shared.d/` (+ `themes/`) | `link_shell` | `rm -rf` then `cp -r` |
| `~/.config/nvim/` | `link_nvim` | `rm -rf` then `cp -r` |
| `~/.config/starship.toml` | `link_starship` | Theme-preserving logic — see below |
| `~/.config/starship-theme` | `link_starship` | One-line record of which theme is active |
| `~/.config/mc/ini` | `link_mc` | `rm -f` then `cp` |
| `~/.local/bin/epicli` | `install_cli` | Generated fresh every install/update (heredoc in `lib/cli.sh`) |
| `~/.hushlogin` | `link_shell` | macOS only, `touch` |
| `~/.epicli-version` | `save_version` | Two lines: version, install date |
| `~/.epicli-manifest` | `generate_manifest` | Rewritten fully on every install/update |
| `~/.cache/nvim`, `~/.local/state/nvim/lazy` | `setup_config_dir` | `rm -rf`, only on a fresh (re)download, to prevent stale Lazy.nvim module loading |

**Backups (never silently overwritten — see Part 3 for the redundancy this creates):**
| Path | Written by |
|---|---|
| `~/.epicli-backups/v{VERSION}-{TIMESTAMP}/` | `setup_config_dir` (whole old `~/.epicli` dir, via `mv`) and `backup_existing` (individual dotfiles, via `mv`) |
| `~/.epicli-backups/v{VERSION}-{TIMESTAMP}/` (same naming) | `make backup` (Makefile target — local dev workflow only, not run by `install.sh`) |

**Deleted (migration/cleanup):**
| Path | Deleted by |
|---|---|
| `~/.dotfiles`, `~/.epicli-conf` and their version/manifest/backup files | `migrate_old_names` |
| `~/.bashrc.d`, `~/.zshrc.d`, `~/.shellrc.d` (legacy symlink-era dirs) | `link_shell` |
| Everything listed in "Written" above, plus `/home/linuxbrew/.linuxbrew`, `~/.linuxbrew` | `cmd_uninstall` (with a confirmation prompt) |

**Temp files (always cleaned up in the same function):**
- `mktemp -d` (archive extraction), `mktemp` (downloaded archive, signature files, public key files) — in `setup_config_dir`, `_verify_archive_signature`, `verify_signature`

---

## Part 3: Full call chain, in execution order

### Entry: `main()` (`install.sh`)

Dispatches on the first CLI argument. If a repo is already installed
(`~/.epicli-version` exists) and no argument was given, it's treated as
`status`.

| Sub-command | Calls | Network | Files |
|---|---|---|---|
| `status`/`version`/`-v` | `source_libs` → `cmd_version` | none | reads `~/.epicli-version`, `~/.epicli-manifest` |
| `help` | inline quick command reference, then exits | none | none |
| `check` | `source_libs` → `cmd_check` | `GET tldr.icu/latest` | reads `~/.epicli-version` |
| `update [--version X]` | `source_libs` → `cmd_update` | see `cmd_update` below | — |
| `force-update` | `source_libs` → `cmd_force_update` | see below | — |
| `uninstall` | `source_libs` → `cmd_uninstall` | Homebrew uninstaller (conditional) | deletes everything listed in Part 2 |
| *(no command — fresh install)* | full bootstrap, below | — | — |

**`-h`/`--help` are deliberately *not* claimed here** — they fall through
to the bootstrap path so `parse_args()`'s `--help|-h) show_help; exit 0`
handles them, since `show_help()` documents the bootstrap flags
(`--deps-only`/`--stow-only`/`--apps-only`/`--skip-verify`/`--version`),
which the quick `help` reference above doesn't cover. These used to be
listed alongside bare `help` in this same case statement, which meant
`show_help()` was unreachable dead code — fixed 2026-09-05. Bare
`--version` (no value) is similarly left unclaimed here, since with a
value it's the bootstrap "install this specific version" flag
(`parse_args`'s `REQUESTED_VERSION`) — only `-v` and bare `version` are
claimed as the "show installed version" shorthand.

### Fresh install path

```
parse_args
verify_signature
migrate_old_names
migrate_old_backups
setup_config_dir
detect_os
source_libs
install_deps
link_configs
post_install
save_version
generate_manifest
install_cli
print_summary
```

**`parse_args(...)`** — purpose: read `--deps-only`, `--stow-only`,
`--apps-only`, `--update`, `--skip-verify`, `--version X`, `--help` off argv into global
flags. No network, no files.

**`verify_signature()`** — purpose: prove `install.sh` itself hasn't been
tampered with in transit.
- Deliberately, explicitly skipped only in two cases: `EPICLI_HOMEBREW=1`
  (Homebrew already verified the download via the formula's SHA256) or
  the user passing `--skip-verify` themselves. Both are an intentional,
  named bypass — not a silent fallback.
- Every other condition that would prevent verification from actually
  running — `openssl` missing, the signature can't be fetched, or (piped
  execution with `/proc` unavailable) this script's own bytes can't even
  be read back to verify — is now a hard `error()` (exits nonzero) as of
  2026-09-05. Previously these `warn`ed and installed anyway; per
  explicit user decision, "can't verify" is now treated the same as "a
  bad signature": abort, never install unverified.
- Network: `GET {BASE_URL}/i.sig` (the detached signature for this
  script). Calls `_load_pubkey`, which does `GET` the gist URL for the
  public key — if that fetch fails, it falls back to the key **embedded
  in `install.sh` itself**, which is the same trusted key from a second
  source, not a degraded/skipped verification, so this one fallback was
  deliberately left in place.
- Files: writes the running script to a temp file only in the piped
  (`curl | bash`) case, where `BASH_SOURCE[0]` is empty (reads
  `/proc/self/fd/255`); writes sig + pubkey to `mktemp` files; all three
  removed via `trap ... RETURN`.
- On a fetched-but-mismatched signature, or any of the hard-fail
  conditions above: `error()` (exits nonzero).

**`migrate_old_names()`** — purpose: clean up a prior rename of this
project (`dotfiles`, `epicli-conf`). No network. Deletes
`~/.dotfiles`/`~/.epicli-conf` and their version/manifest/CLI/backup
files if present.

**`migrate_old_backups()`** — purpose: fold old scattered
`~/.epicli-backup-*` directories into the current `~/.epicli-backups/`
layout. No network. `mv`s matching directories.

**`setup_config_dir()`** — purpose: get the actual repo content onto
disk at `$DOTFILES_DIR`. This is the biggest function in the bootstrap.
1. If running from a local clone (detected via `BASH_SOURCE`, not a
   flag) and not a forced `--update`, just points `DOTFILES_DIR` at the
   clone and returns — **no network, no files**.
2. Otherwise: if `~/.epicli` already exists, moves it whole into
   `~/.epicli-backups/v{VERSION}-{TIMESTAMP}/` and clears
   `~/.cache/nvim` + `~/.local/state/nvim/lazy`.
3. Ensures `curl` exists (installs it via whatever package manager is
   present if not — the one place a package-manager call can happen
   *before* `detect_os` has even run, using best-effort manager
   detection instead).
4. Downloads the archive: `GET {BASE_URL}/master.tar.gz` (or
   `{BASE_URL}/v{VERSION}.tar.gz` if `--version` was given), falling
   back to `GET github.com/mainstreamer/config/archive/refs/heads/master.tar.gz`
   on failure. Written to a `mktemp` file.
5. If downloaded from `tldr.icu` (not GitHub, not Homebrew):
   `_verify_archive_signature()` — same pattern as `verify_signature`,
   fetches `GET {BASE_URL}/master.tar.gz.sig` + the pubkey, verifies,
   hard-errors on mismatch.
6. Extracts the tarball to a `mktemp -d` directory, validates the
   presence of `shared/`, `nvim/`, and six specific critical files
   (hard-errors if any are missing — corrupted-download protection).
7. Calls `backup_existing()` (see below) if `~/.epicli` exists.
8. `rm -rf ~/.epicli`, then `mv` the extracted temp dir to `~/.epicli`.

**`detect_os()`** — purpose: set `$PLATFORM` and `$DISTRO`. No network.
Reads `/etc/pop-os/os-release`, `/etc/arch-release`, `/etc/lsb-release`,
`/etc/fedora-release`, `/etc/debian_version` (Linux) or just checks
`uname` (`Darwin*` → `macos`).

**`source_libs()`** — purpose: load every `lib/*.sh` file now that the
repo is on disk. No network, no writes — just `source`.

### `install_deps()` (`lib/deps.sh`) — one mechanism, every platform

As of 2026-09-05 this is a fixed three-step sequence with **no
per-distro branching at all** for the tool list — Homebrew/Linuxbrew
runs on every supported platform (Fedora, Debian, Ubuntu, Pop!_OS, Arch,
macOS all became viable once Alpine, the one platform that couldn't run
it, was removed earlier):

```
mkdir -p ~/.local/bin; prepend to $PATH (this process only)
install_homebrew        — bootstrap brew if missing
install_brew_packages   — brew bundle --file=deps/Brewfile
[ platform = macos ] → install_macos_extras
```

Previously this was a `case $DISTRO` dispatching to
`install_ubuntu_packages()` (apt + per-tool GitHub-release downloads via
`lib/deps-github.sh`) or `install_arch_packages()` (pacman) as entirely
separate code paths with their own package-name lists (`fd-find` vs
`fd`, `git-delta` vs `delta`, etc.) and their own failure modes. That
duplication — three parallel implementations of "install this tool
list" — is gone; `lib/deps-github.sh` and `lib/common.sh` (which held
`install_from_github()` and `ensure_starship()`, both now unused) were
deleted outright, and `install_ubuntu_packages()`/`install_arch_packages()`
along with them. `lib/deps.sh` now holds the entire dependency-install
story in one ~80-line file.

**`install_homebrew()`** — purpose: get `brew` onto the machine. This is
the *only* place any platform-specific logic remains for dependency
installation, and it's a one-time bootstrap step, not a parallel
tool-install mechanism.
- No-op if `brew` already on `PATH`. `error()`s immediately if run as root
  (Homebrew refuses).
- Checks for `git`/`gcc`/`make`/`curl`; if missing, installs them via the
  native package manager for whichever distro this is — `fedora` (`dnf`),
  `debian`/`ubuntu`/`popos` (`apt`), `arch` (`pacman`, installs
  `base-devel`). **No branch for `macos`** — on Mac, missing Xcode
  Command Line Tools are left entirely to Homebrew's own installer to
  detect and handle. This is the one unavoidable branch: Homebrew can't
  bootstrap itself without a compiler, and there's no universal way to
  get one without asking each distro's own package manager.
- Network: `curl -fsSL raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | bash` — Homebrew's official installer. Everything this does (cloning Homebrew's repo, installing Ruby if needed, prompting for Xcode CLT on macOS) happens outside this codebase's visibility.
- On Linux, evals `/home/linuxbrew/.linuxbrew/bin/brew shellenv` to get
  `brew` on `PATH` for the rest of this run.
- Then explicitly checks `command -v brew` and `error()`s if it's still
  missing — the installer script above doesn't guarantee success on its
  own, so this is a hard stop rather than silently falling through to
  `install_brew_packages()` with no `brew` available.

**`install_brew_packages()`** — purpose: install the entire CLI tool
list, identically on every platform.
- `cd "$DOTFILES_DIR"` (working-directory side effect for the relative
  `deps/Brewfile` path that follows).
- `brew bundle --file=deps/Brewfile` — this is where the real network
  traffic happens (one request per package to Homebrew's sources), but
  it's opaque to this repo; the only thing we control is *which*
  packages are listed in `deps/Brewfile` — the single source of truth
  for the whole tool list, on every platform. `error()`s if the bundle
  install fails — no retry, no fallback to installing the same list a
  different way.
- `chmod +x` on `shared/shared.d/*`, `shared/.bashrc`, `shared/.zshrc`
  **inside the repo directory** (not `$HOME` — this sets permissions on
  the source files that later get `cp`'d).

**`install_macos_extras()`** — purpose: macOS-only cosmetic extras.
- `brew install --cask font-jetbrains-mono-nerd-font`. (iTerm2 is
  deliberately *not* installed here — it lives only in `deps/apps.conf`'s
  `[macos]` section via `install_custom_apps`, so there's one editable
  place for GUI apps, matching how `guake` works on Linux. It used to be
  duplicated here too; fixed 2026-09-04.)

### `link_configs()` (`lib/links.sh`)

```
backup_existing
link_shell
link_nvim
link_starship
link_mc
install_custom_apps
```

**`backup_existing()`** — purpose: one-time safety net before the very
first overwrite of a user's pre-existing dotfiles.
- **No-op if `~/.epicli-version` already exists** — this only fires on a
  genuinely first install, never on updates. (This is the function that
  makes `make backup` in the Makefile *not* fully redundant — that target
  exists specifically to cover local-dev iterations where this guard
  would otherwise skip the backup.)
- `mv`s `~/.bashrc`, `~/.bashrc.d`, `~/.zshrc`, `~/.zshrc.d`,
  `~/.bash_profile`, `~/.profile`, `~/.config/nvim` into
  `~/.epicli-backups/v{VERSION}-{TIMESTAMP}/` if any exist.

**`link_shell()`** — purpose: put shell config in place. No network.
`rm -f`/`rm -rf` old targets (including legacy `.bashrc.d`/`.zshrc.d`/
`.shellrc.d` from pre-this-scheme installs), then `cp -r` from
`$DOTFILES_DIR/shared/{shared.d,themes}` and `cp` the rc files
(4 on Linux, 2 on macOS). Verifies the copy by existence-checking each
target; hard-errors if any are missing. macOS-only: `touch ~/.hushlogin`.

**`link_nvim()`** — purpose: `rm -rf ~/.config/nvim` then
`cp -r $DOTFILES_DIR/nvim ~/.config/nvim`. No network.

**`link_starship()`** — purpose: install the prompt theme *without*
clobbering a theme the user picked via the `themes` shell command.
- Reads `~/.config/starship-theme` (the record of which theme is active)
  and, absent that, diffs the existing `~/.config/starship.toml` against
  every file in `shared/themes/` to detect which one it matches.
- If a real (non-symlink) custom file exists and matches nothing known,
  leaves it untouched entirely.
- Otherwise copies the matching (or default) theme file over
  `~/.config/starship.toml` and (re)writes `~/.config/starship-theme`.
- No network.

**`link_mc()`** — purpose: `rm -f`/`cp` `$DOTFILES_DIR/settings/mc/ini`
→ `~/.config/mc/ini`. No network.

**`install_custom_apps()`** — purpose: install whatever's listed in
`deps/apps.conf` under `[linux]`/`[macos]` (GUI apps) and `[cli]`
(cross-platform, skipped if already on `PATH`).
- Network: one native-package-manager or `brew` call per listed app —
  currently `guake` (Linux) and `iterm2` (macOS) — this is the single
  place either is installed from.

### `post_install()` (`lib/postinstall.sh`)

- `zoxide init bash` (in-process eval, no file/network — just warms the
  current shell's zoxide state, irrelevant beyond this run).
- `nvim --headless "+Lazy! sync" +qa`, retried up to 3 times — this is
  where Lazy.nvim actually **clones every plugin repo from GitHub**
  (not enumerated here individually; it's whatever's declared in
  `nvim/lua/config/lazy.lua`).
- Sources `$DOTFILES_TARGET/shared/shared.d/aliases` and runs
  `info --rebuild` to regenerate cheatsheet pages (writes wherever that
  function writes — inside `shared.d/aliases`, not covered by this doc;
  check that file directly if auditing it).

### `save_version()` / `generate_manifest()` (`lib/manifest.sh`)

Both purely local file writes: `~/.epicli-version` (2 lines) and
`~/.epicli-manifest` (rewritten fully, probing `command -v` for each
known tool and `-f`/`-L` for each known config/util path — no network).

### `install_cli()` (`lib/cli.sh`)

Purpose: generate `~/.local/bin/epicli`, a **separate, standalone**
script (not this repo's `install.sh`) that becomes the user's day-to-day
entry point. It's regenerated from a heredoc on every install/update, so
editing `lib/cli.sh`'s heredoc is the only way to change its behavior —
editing the generated file directly does nothing (overwritten next run).
No network at generation time; the generated script itself later makes
its own `curl` calls when the user runs `epicli update`/`check`/etc.
(`_verified_exec` re-downloads and re-verifies `install.sh` from
`{URL}/i` + `{URL}/i.sig` before executing it).

### `print_summary()` (`lib/postinstall.sh`)

Purely output + one file read/write: `source ~/.bashrc` to try
activating the config in the current session (no persistent effect
beyond this process), plus a `readlink /bin/sh` check for Debian's
dash-default warning (detection only — the automatic fix this used to
apply via `deps/platform/hooks/debian_pre.sh` was removed along with
that subsystem; see `docs/ARCHITECTURE.md`).

### Update path: `cmd_update()` / `cmd_force_update()` (`lib/cli.sh`)

- Non-Homebrew: `curl -fsSL {BASE_URL}/i | bash -s -- --update [--version X]`
  — re-downloads and re-runs the **entire bootstrap above** with
  `FORCE_DOWNLOAD=true` (skips the "already running from a repo"
  shortcut in `setup_config_dir`, forcing a fresh archive fetch).
- Homebrew: `_brew_update()` (`brew update`, `brew upgrade epicli`) then
  `_brew_apply()` — re-sources `lib/*.sh` from the (possibly upgraded)
  Homebrew Cellar path and re-runs `detect_os` → `install_deps` →
  `link_configs` → `post_install` → `save_version` → `generate_manifest`
  → `install_cli` → `print_summary` in-process, no re-download.

### Uninstall: `cmd_uninstall()` (`lib/cli.sh`)

After a `[y/N]` confirmation prompt: deletes every path listed in Part 2
under "Deleted", then conditionally runs Homebrew's official uninstaller
(`curl -fsSL raw.githubusercontent.com/Homebrew/install/HEAD/uninstall.sh | bash -- --force`)
if `/home/linuxbrew/.linuxbrew` exists, then `rm -rf ~/.linuxbrew` if
present.
