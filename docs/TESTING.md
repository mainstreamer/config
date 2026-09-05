# Testing

Three tiers, none requiring an external test framework — matches this
repo's own preference for thin, readable files.

## 1. Lint — `make test-lint`

`shellcheck install.sh lib/*.sh`. Runs in CI on every push/PR
(`.github/workflows/test.yml`, `shellcheck` job) — the runner already
has shellcheck preinstalled, no setup needed. `.shellcheckrc` at the repo
root disables a handful of codes that are false positives for this
codebase's actual design (see the comments in that file for exactly
which, and why) — everything else is a real finding and should be fixed,
not suppressed.

## 2. Unit tests — `make test-unit`

`tests/run.sh` sources `install.sh` and every `lib/*.sh` file (harmless —
`install.sh`'s `main()` only runs when the file is executed directly, not
sourced), then runs every `tests/unit/test_*.sh` file in its own
subshell. Each file defines one or more `test_*` functions and ends with
a call to `run_tests_in_this_file` (from `tests/unit/_helper.sh`), which
finds and runs every `test_*` function currently defined and reports
pass/fail via `assert_eq`/`assert_contains`/`assert_not_contains`/
`assert_file_exists`.

These only test pure/isolatable logic — nothing here installs a real
package or touches the real network:

- `test_parse_args.sh` — CLI flag parsing
- `test_detect_os.sh` — distro detection, via fixture `/etc/*-release`
  files under `tests/fixtures/<distro>/etc/...` (pointed at via the
  `EPICLI_TEST_ROOT` env var, which `detect_os()` reads instead of the
  real `/etc` when set — empty in production, so real installs are
  unaffected)
- `test_manifest_parsing.sh` — the manifest section-extraction logic in
  `cmd_version()`, against a fixture manifest
- `test_starship_theme.sh` — `link_starship()`'s theme-matching logic,
  against fixture theme files and a temp `$HOME`
- `test_cmd_check.sh` — `cmd_check()`'s version-comparison logic, with
  `get_remote_version` stubbed out (no real network call)
- `test_apps_conf.sh` — `install_custom_apps()`'s `apps.conf` section
  parser, with `dnf`/`brew`/`sudo` stubbed as logging no-ops on `PATH`
  (no real package installs)

To add a test: drop a new `tests/unit/test_whatever.sh` following the
same pattern (define `test_*` functions, end with
`run_tests_in_this_file`). No registration needed — `tests/run.sh` globs
for `test_*.sh` automatically.

## 3. Integration tests — `make test-integration DISTRO=<image>`

`tests/integration/run.sh` is the one script both CI and local runs
share — no drift between what CI checks and what you can run by hand.
It runs the *real* installer (`./install.sh --deps-only --skip-verify`)
and then checks that every tool in `deps/Brewfile` ended up on `PATH`.
`--skip-verify` is required when testing local/uncommitted code — see
`docs/INSTALL_FLOW.md`'s `verify_signature()` section for why.

The script is self-contained: if run as root (a fresh container), it
creates a non-root user with passwordless sudo and re-execs itself as
that user, since Homebrew refuses to run as root.

**Locally** (requires Docker):
```bash
make test-integration                       # defaults to archlinux:latest
make test-integration DISTRO=fedora:latest
make test-integration DISTRO=debian:latest
make test-integration DISTRO=ubuntu:latest
```

**In CI**: `.github/workflows/test.yml`'s `integration` job runs the same
script across a matrix of Docker images (Fedora, Debian, Ubuntu, Arch —
Pop!_OS has no official Docker image, and Ubuntu already covers the
apt-family bootstrap path), and `integration-macos` runs it natively on
a `macos-latest` GitHub-hosted runner — a real Mac, not a container,
validating the actual macOS path with nothing faked.

## Why this shape

The install flow does real, system-altering things (installs Homebrew,
installs packages, overwrites dotfiles) — most of it can't be verified
without either a real machine or a disposable container. Splitting it
this way keeps the fast, pure-logic checks (lint + unit) running on
every push in well under a minute, while the slow, real-install checks
(integration) still run automatically but don't block iterating on
things unit tests already cover.
