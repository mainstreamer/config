#!/usr/bin/env bash
#
# epicli installer:  curl -fsSL https://tldr.icu/i | bash
#
# Gets the epicli files onto the machine, then hands over to `epicli install`.
#   - From a git checkout it uses that checkout.
#   - Otherwise it downloads the release archive, checks its signature and
#     unpacks it into ~/.epicli.
#
# This file must work on its own: when piped from curl nothing else exists yet.
set -euo pipefail

BASE_URL="${DOTFILES_URL:-https://tldr.icu}"
EPICLI_DIR="$HOME/.epicli"
PREVIOUS_DIR="$HOME/.epicli-backups/previous-release"

# Public half of the release signing key (see docs/RELEASING.md)
SIGNING_PUBLIC_KEY="-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEA3bLWzARwyxqxk48f1bq+IJhfZfjPVEA+5l2BqupFwTU=
-----END PUBLIC KEY-----"

die() { echo "error: $1" >&2; exit 1; }

# Print the directory of this script if it is a full copy of the repo.
find_checkout() {
    local script="${BASH_SOURCE[0]:-}" dir
    [ -f "$script" ] || return 1
    dir="$(cd "$(dirname "$script")" && pwd)"
    [ -f "$dir/epicli" ] && [ -d "$dir/lib" ] && echo "$dir"
}

# Print an openssl that can verify Ed25519. The one shipped with macOS cannot.
find_openssl() {
    local candidate
    for candidate in openssl /opt/homebrew/opt/openssl@3/bin/openssl \
                     /usr/local/opt/openssl@3/bin/openssl; do
        if "$candidate" pkeyutl -help 2>&1 | grep -q -- -rawin; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

download_release() {
    local tmp openssl
    openssl="$(find_openssl)" || die "OpenSSL 3 is needed to verify the download.
Install it, or use Homebrew instead: brew install mainstreamer/epicli/epicli"

    tmp="$(mktemp -d)"
    # Expand now: $tmp is out of scope by the time the trap runs.
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT

    echo "Downloading epicli from $BASE_URL"
    curl -fsSL "$BASE_URL/master.tar.gz" -o "$tmp/epicli.tar.gz" || die "download failed"
    curl -fsSL "$BASE_URL/master.tar.gz.sig" -o "$tmp/epicli.sig" || die "signature download failed"

    echo "$SIGNING_PUBLIC_KEY" > "$tmp/key.pem"
    "$openssl" pkeyutl -verify -pubin -inkey "$tmp/key.pem" -rawin \
        -in "$tmp/epicli.tar.gz" -sigfile "$tmp/epicli.sig" >/dev/null 2>&1 \
        || die "signature check FAILED: the download may have been tampered with"

    mkdir "$tmp/epicli"
    tar -xzf "$tmp/epicli.tar.gz" -C "$tmp/epicli" --strip-components=1
    [ -f "$tmp/epicli/epicli" ] || die "the archive is incomplete"

    # Keep one previous release so a bad update can be undone by hand.
    if [ -d "$EPICLI_DIR" ]; then
        mkdir -p "$(dirname "$PREVIOUS_DIR")"
        rm -rf "$PREVIOUS_DIR"
        mv "$EPICLI_DIR" "$PREVIOUS_DIR"
    fi
    mv "$tmp/epicli" "$EPICLI_DIR"
    rm -rf "$tmp"
}

main() {
    local dir
    # `update` always downloads, even though the installed copy looks like a checkout.
    if [ "${1:-}" = update ] || ! dir="$(find_checkout)"; then
        download_release
        dir="$EPICLI_DIR"
    fi

    # Under `curl | bash` stdin is the script itself. Give the install the
    # terminal back so sudo and Homebrew can ask questions.
    if [ ! -t 0 ] && (: </dev/tty) 2>/dev/null; then
        exec bash "$dir/epicli" install </dev/tty
    fi
    exec bash "$dir/epicli" install
}

# Called unconditionally on the last line: a guard such as
# [ "${BASH_SOURCE[0]}" = "$0" ] is false when piped and would skip the install.
main "$@"
