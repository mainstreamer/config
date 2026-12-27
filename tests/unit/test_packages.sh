#!/usr/bin/env bash

test_every_tool_has_three_columns() {
    local formula command description
    while read -r formula command description; do
        [ -n "$description" ] || { echo "incomplete line: $formula"; return 1; }
    done < <(list_tools)
}

test_only_missing_tools_are_installed() {
    list_tools() { printf 'aa present x\nbb absent x\n'; }
    has() { [ "$1" = present ]; }
    brew() { echo "brew $*"; }
    equals "brew install bb" "$(install_tools | tail -1)"
}

test_apps_are_listed_per_platform() {
    equals "guake" "$(list_apps linux)"
    contains "$(list_apps macos)" "iterm2"
    lacks "$(list_apps macos)" "guake"
}

test_failed_app_does_not_stop_install() {
    PLATFORM=macos
    has() { return 1; }
    brew() { return 1; }
    contains "$(install_apps 2>&1)" "could not install iterm2"
}
