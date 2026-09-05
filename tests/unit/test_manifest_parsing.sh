#!/usr/bin/env bash
# Tests for cmd_version()'s manifest section-extraction logic (lib/cli.sh)

test_cmd_version_shows_platform_and_sections() {
    MANIFEST_FILE="$EPICLI_FIXTURES/manifest.sample"
    VERSION_FILE="/nonexistent/epicli-version-for-test"

    local output
    output=$(cmd_version)

    assert_contains "$output" "Platform: fedora"
    assert_contains "$output" "Tools (4)"
    assert_contains "$output" "nvim"
    assert_contains "$output" "Configs"
    assert_contains "$output" "Utilities (2)"
    assert_contains "$output" "docker"
}

run_tests_in_this_file
