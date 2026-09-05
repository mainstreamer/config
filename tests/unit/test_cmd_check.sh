#!/usr/bin/env bash
# Tests for cmd_check()'s version-comparison logic (lib/cli.sh).
# get_remote_version is redefined per test to avoid any real network call.

test_cmd_check_up_to_date() {
    local vf
    vf=$(mktemp)
    printf '3.4.24\n2026-09-05\n' > "$vf"
    VERSION_FILE="$vf"
    get_remote_version() { echo "3.4.24"; }

    local output rc
    output=$(cmd_check); rc=$?

    assert_contains "$output" "Up to date."
    assert_eq "0" "$rc"
    rm -f "$vf"
}

test_cmd_check_update_available() {
    local vf
    vf=$(mktemp)
    printf '3.4.24\n2026-09-05\n' > "$vf"
    VERSION_FILE="$vf"
    get_remote_version() { echo "3.4.25"; }

    local output rc
    output=$(cmd_check); rc=$?

    assert_contains "$output" "Update available."
    assert_eq "2" "$rc"
    rm -f "$vf"
}

test_cmd_check_not_installed() {
    VERSION_FILE="/nonexistent/epicli-version-for-test"
    get_remote_version() { echo "3.4.25"; }

    local output rc
    output=$(cmd_check); rc=$?

    assert_contains "$output" "Not installed."
    assert_eq "1" "$rc"
}

run_tests_in_this_file
