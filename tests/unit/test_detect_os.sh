#!/usr/bin/env bash
# Tests for detect_os() in install.sh. EPICLI_TEST_ROOT lets these point
# at fixture /etc files instead of the real ones.

test_detect_os_fedora() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/fedora"
    detect_os
    assert_eq "linux" "$PLATFORM"
    assert_eq "fedora" "$DISTRO"
}

test_detect_os_debian() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/debian"
    detect_os
    assert_eq "debian" "$DISTRO"
}

test_detect_os_ubuntu() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/ubuntu"
    detect_os
    assert_eq "ubuntu" "$DISTRO"
}

test_detect_os_popos() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/popos"
    detect_os
    assert_eq "popos" "$DISTRO"
}

test_detect_os_arch() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/arch"
    detect_os
    assert_eq "arch" "$DISTRO"
}

test_detect_os_unknown_linux() {
    OS="Linux"
    EPICLI_TEST_ROOT="$EPICLI_FIXTURES/unknown"
    detect_os
    assert_eq "unknown" "$DISTRO"
}

test_detect_os_macos() {
    OS="Darwin"
    EPICLI_TEST_ROOT=""
    detect_os
    assert_eq "macos" "$PLATFORM"
    assert_eq "macos" "$DISTRO"
}

run_tests_in_this_file
