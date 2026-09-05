#!/usr/bin/env bash
# Integration smoke test: runs the real installer end-to-end and asserts
# the expected tools are present afterward. Used both by CI (inside a
# Docker container per distro, and natively on a macos-latest runner)
# and locally (see `make test-integration DISTRO=<image>`), so there is
# exactly one script defining what "the installer worked" means — no
# drift between what CI checks and what you can run by hand.
#
# Must be run from inside a checked-out copy of this repo. Self-contained:
# if run as root (a fresh container), it creates a non-root test user with
# passwordless sudo and re-execs itself as that user, since Homebrew
# refuses to run as root. On macOS CI (never root) it just runs directly.
set -e

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

if [ "$(id -u)" -eq 0 ]; then
    echo "=== Running as root — creating non-root test user ==="
    # Bare container base images ship neither `sudo` nor a real user
    # account — a real machine already has both, so this is test-harness
    # setup, not something install.sh itself should provide.
    if command -v dnf &>/dev/null; then
        dnf install -y sudo passwd >/dev/null
    elif command -v apt-get &>/dev/null; then
        apt-get update >/dev/null && apt-get install -y sudo >/dev/null
    elif command -v pacman &>/dev/null; then
        pacman -Sy --noconfirm --needed sudo shadow >/dev/null
    fi

    useradd -m -s /bin/bash epicli-tester
    echo "epicli-tester ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/epicli-tester
    chmod 0440 /etc/sudoers.d/epicli-tester

    # Make the checked-out repo accessible to the test user, then re-exec
    # this same script as that user.
    chmod -R o+rX "$REPO_ROOT"
    exec su epicli-tester -c "bash '$REPO_ROOT/tests/integration/run.sh'"
fi

echo "=== Running ./install.sh --deps-only --skip-verify ==="
# --skip-verify: this runs the local (possibly uncommitted) checked-out
# code, which will not match whatever signature is currently deployed at
# tldr.icu — see docs/INSTALL_FLOW.md's verify_signature() section.
./install.sh --deps-only --skip-verify

echo ""
echo "=== Checking expected tools are on PATH ==="

# Pick up brew's shellenv if this process hasn't sourced it yet.
if ! command -v brew &>/dev/null; then
    if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
        eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
fi

expected_tools="curl wget jq fzf rg fd bat eza zoxide mc tree tldr nvim tmux starship lazygit delta gh ffmpeg htop btop"
missing=""
for tool in $expected_tools; do
    if command -v "$tool" &>/dev/null; then
        echo "  ok   - $tool"
    else
        echo "  FAIL - $tool not found on PATH"
        missing="$missing $tool"
    fi
done

if [ -n "$missing" ]; then
    echo ""
    echo "Missing tools:$missing"
    exit 1
fi

echo ""
echo "All expected tools present."
