#!/usr/bin/env bash
# Runs every test_* function in tests/unit/test_*.sh.
# Each test gets its own shell and an empty $HOME; it passes if it returns 0.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT
passed=0 failed=0

for file in "$ROOT"/tests/unit/test_*.sh; do
    basename "$file"
    while read -r name; do
        sandbox="$(mktemp -d)"
        # shellcheck disable=SC2016
        if output="$(HOME="$sandbox" bash -c '
                source "$ROOT/tests/unit/helpers.sh"; source "$1"; set -euo pipefail; "$2"
            ' _ "$file" "$name" 2>&1 </dev/null)"; then
            echo "  ok    $name"; passed=$((passed + 1))
        else
            echo "  FAIL  $name"; failed=$((failed + 1))
            printf '%s\n' "$output"
        fi
        rm -rf "$sandbox"
    done < <(sed -nE 's/^(test_[a-z0-9_]+)\(\).*/\1/p' "$file")
done

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
