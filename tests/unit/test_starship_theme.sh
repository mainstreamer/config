#!/usr/bin/env bash
# Tests for link_starship()'s theme-detection logic (lib/links.sh)

test_link_starship_detects_existing_theme() {
    local home_dir repo_stub
    home_dir=$(mktemp -d)
    repo_stub=$(mktemp -d)
    mkdir -p "$repo_stub/shared/themes" "$home_dir/.config"
    cp "$EPICLI_FIXTURES/themes/starship.toml" "$repo_stub/shared/themes/"
    cp "$EPICLI_FIXTURES/themes/starship-nord.toml" "$repo_stub/shared/themes/"
    cp "$EPICLI_FIXTURES/themes/starship-nord.toml" "$home_dir/.config/starship.toml"

    HOME="$home_dir" DOTFILES_DIR="$repo_stub" link_starship

    assert_file_exists "$home_dir/.config/starship-theme"
    assert_eq "nord" "$(cat "$home_dir/.config/starship-theme" 2>/dev/null)"

    rm -rf "$home_dir" "$repo_stub"
}

test_link_starship_installs_default_when_missing() {
    local home_dir repo_stub
    home_dir=$(mktemp -d)
    repo_stub=$(mktemp -d)
    mkdir -p "$repo_stub/shared/themes" "$home_dir/.config"
    cp "$EPICLI_FIXTURES/themes/starship.toml" "$repo_stub/shared/themes/"

    HOME="$home_dir" DOTFILES_DIR="$repo_stub" link_starship

    assert_file_exists "$home_dir/.config/starship.toml"
    assert_eq "default" "$(cat "$home_dir/.config/starship-theme" 2>/dev/null)"

    rm -rf "$home_dir" "$repo_stub"
}

run_tests_in_this_file
