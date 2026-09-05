#!/usr/bin/env bash
# Tests for parse_args() in install.sh

test_parse_args_deps_only() {
    parse_args --deps-only
    assert_eq "true" "$DEPS_ONLY"
}

test_parse_args_stow_only() {
    parse_args --stow-only
    assert_eq "true" "$STOW_ONLY"
}

test_parse_args_skip_verify() {
    parse_args --skip-verify
    assert_eq "true" "$SKIP_VERIFY"
}

test_parse_args_version_sets_force_download() {
    parse_args --version 1.2.3
    assert_eq "1.2.3" "$REQUESTED_VERSION"
    assert_eq "true" "$FORCE_DOWNLOAD"
}

test_parse_args_unknown_flag_does_not_crash() {
    parse_args --this-flag-does-not-exist
    # DEPS_ONLY is unconditionally reset to false at the top of parse_args
    # on every call, regardless of what flags were passed.
    assert_eq "false" "$DEPS_ONLY"
}

run_tests_in_this_file
