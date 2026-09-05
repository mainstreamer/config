#!/usr/bin/env bash
# Tests for install_custom_apps()'s apps.conf section parser (lib/links.sh).
# Stubs dnf/brew/sudo as logging no-ops on PATH — no real installs happen.

test_install_custom_apps_linux_uses_linux_and_cli_sections() {
    local stub_bin log repo_stub
    stub_bin=$(mktemp -d)
    log=$(mktemp)
    repo_stub=$(mktemp -d)
    mkdir -p "$repo_stub/deps"
    cp "$EPICLI_FIXTURES/apps.conf" "$repo_stub/deps/apps.conf"

    cat > "$stub_bin/dnf" <<STUB
#!/bin/sh
echo "dnf \$*" >> "$log"
STUB
    cat > "$stub_bin/sudo" <<STUB
#!/bin/sh
"\$@"
STUB
    chmod +x "$stub_bin/dnf" "$stub_bin/sudo"

    # Replace PATH entirely (not prepend) — the [cli] section prefers brew
    # over dnf/apt/pacman whenever brew is on PATH, which it usually is on
    # this project's own dev machines. This test exercises the no-brew
    # fallback branch, so brew's real location must not be reachable.
    PATH="$stub_bin:/usr/bin:/bin" PLATFORM="linux" DOTFILES_DIR="$repo_stub" install_custom_apps

    local logged
    logged=$(cat "$log")
    assert_contains "$logged" "dnf install -y guake"
    assert_contains "$logged" "dnf install -y epicli-test-fixture-tool-zzz"
    assert_not_contains "$logged" "iterm2"

    rm -rf "$stub_bin" "$repo_stub"
    rm -f "$log"
}

test_install_custom_apps_macos_uses_macos_and_cli_sections() {
    local stub_bin log repo_stub
    stub_bin=$(mktemp -d)
    log=$(mktemp)
    repo_stub=$(mktemp -d)
    mkdir -p "$repo_stub/deps"
    cp "$EPICLI_FIXTURES/apps.conf" "$repo_stub/deps/apps.conf"

    cat > "$stub_bin/brew" <<STUB
#!/bin/sh
echo "brew \$*" >> "$log"
STUB
    chmod +x "$stub_bin/brew"

    PATH="$stub_bin:$PATH" PLATFORM="macos" DOTFILES_DIR="$repo_stub" install_custom_apps

    local logged
    logged=$(cat "$log")
    assert_contains "$logged" "brew install --cask iterm2"
    assert_contains "$logged" "brew install epicli-test-fixture-tool-zzz"
    assert_not_contains "$logged" "guake"

    rm -rf "$stub_bin" "$repo_stub"
    rm -f "$log"
}

run_tests_in_this_file
