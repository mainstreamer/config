#!/usr/bin/env bash

test_check_reports_up_to_date() {
    echo 1.2.3 > "$VERSION_FILE"
    latest_version() { echo 1.2.3; }
    contains "$(cmd_check)" "up to date"
}

test_check_reports_update() {
    echo 1.2.3 > "$VERSION_FILE"
    latest_version() { echo 1.2.4; }
    contains "$(cmd_check)" "epicli update"
}

test_check_fails_clearly_when_offline() {
    latest_version() { :; }
    contains "$( (cmd_check) 2>&1 || true)" "could not reach"
}

test_bare_command_installs_after_upgrade() {
    cmd_install() { echo INSTALL; }
    echo 0.0.1 > "$VERSION_FILE"
    equals "INSTALL" "$(cmd_default)"
    echo "$VERSION" > "$VERSION_FILE"
    contains "$(cmd_default)" "Components"
}

test_launcher_runs_epicli() {
    install_launcher
    contains "$("$LAUNCHER" help)" "Commands:"
}

test_uninstall_needs_confirmation() {
    echo keep > "$HOME/.profile"
    cmd_uninstall <<< "n"
    [ -f "$HOME/.profile" ]
}
