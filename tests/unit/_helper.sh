#!/usr/bin/env bash
# Minimal test helper — no external framework, matches this repo's own
# "thin, readable" philosophy. Sourced by tests/run.sh before each test file.

TESTS_RUN=0
TESTS_FAILED=0
_CURRENT_TEST=""

pass() {
    TESTS_RUN=$((TESTS_RUN + 1))
    echo "  ok   - $_CURRENT_TEST"
}

fail() {
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo "  FAIL - $_CURRENT_TEST: $1"
}

assert_eq() {
    local expected="$1" actual="$2" msg="${3:-}"
    if [ "$expected" = "$actual" ]; then
        pass
    else
        fail "expected [$expected], got [$actual]${msg:+ ($msg)}"
    fi
}

assert_contains() {
    local haystack="$1" needle="$2" msg="${3:-}"
    if [[ "$haystack" == *"$needle"* ]]; then
        pass
    else
        fail "expected to find [$needle] in [$haystack]${msg:+ ($msg)}"
    fi
}

assert_not_contains() {
    local haystack="$1" needle="$2" msg="${3:-}"
    if [[ "$haystack" != *"$needle"* ]]; then
        pass
    else
        fail "did not expect to find [$needle] in [$haystack]${msg:+ ($msg)}"
    fi
}

assert_file_exists() {
    local path="$1"
    if [ -f "$path" ]; then
        pass
    else
        fail "expected file to exist: $path"
    fi
}

# Run every function matching test_* defined so far, tracking $_CURRENT_TEST
# so pass/fail messages are labeled.
run_tests_in_this_file() {
    local fn
    for fn in $(declare -F | awk '{print $3}' | grep '^test_'); do
        _CURRENT_TEST="$fn"
        "$fn"
    done
}
