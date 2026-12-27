#!/usr/bin/env bash
# Shared settings and small helpers. Expects $ROOT (the epicli directory).

VERSION="$(cat "$ROOT/latest")"
BASE_URL="${DOTFILES_URL:-https://tldr.icu}"
EPICLI_DIR="$HOME/.epicli"                # downloaded copy (curl install)
VERSION_FILE="$HOME/.epicli-version"      # line 1: version, line 2: install date
BACKUPS_DIR="$HOME/.epicli-backups"
LAUNCHER="$HOME/.local/bin/epicli"

case "$(uname -s)" in
    Darwin) PLATFORM=macos ;;
    *)      PLATFORM=linux ;;
esac

info() { printf '\033[0;34m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[0;33mwarning:\033[0m %s\n' "$1" >&2; }
die()  { printf '\033[0;31merror:\033[0m %s\n' "$1" >&2; exit 1; }
has()  { command -v "$1" &>/dev/null; }

# True when epicli itself was installed with `brew install`.
via_homebrew() { [ "${EPICLI_HOMEBREW:-}" = 1 ]; }

installed_version() { sed -n 1p "$VERSION_FILE" 2>/dev/null || true; }
installed_date()    { sed -n 2p "$VERSION_FILE" 2>/dev/null || true; }
latest_version()    { curl -fsSL --max-time 10 "$BASE_URL/latest" 2>/dev/null || true; }
