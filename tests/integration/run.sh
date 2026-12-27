#!/usr/bin/env bash
# Real install on a clean machine, then check the result.
# CI runs it in containers and on macOS; locally: make test-integration
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Containers start as root, but Homebrew refuses root: add a user and restart.
if [ "$(id -u)" -eq 0 ]; then
    if   command -v dnf     >/dev/null; then dnf install -y -q sudo
    elif command -v apt-get >/dev/null; then apt-get update -qq && apt-get install -y -qq sudo
    elif command -v pacman  >/dev/null; then pacman -Sy --noconfirm --needed sudo
    fi
    useradd -m -s /bin/bash tester
    echo "tester ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/tester
    cp -r "$REPO" /home/tester/epicli
    chown -R tester /home/tester/epicli
    exec sudo -iu tester bash /home/tester/epicli/tests/integration/run.sh
fi

"$REPO/install.sh"

# In a new terminal, the shell must find epicli by itself.
shell=bash; [ "$(uname -s)" != Darwin ] || shell=zsh
status="$("$shell" -ic 'epicli status' </dev/null)"
echo "$status"
# Desktop apps may be unavailable in containers; every tool must be there.
if echo "$status" | grep -v "Desktop app" | grep -q '^  ✗'; then
    echo "FAIL: some tools are missing"
    exit 1
fi
echo "OK"
