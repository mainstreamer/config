#!/usr/bin/env bash
# Unit test runner — sources install.sh + lib/*.sh (no side effects since
# main() is guarded to only run when install.sh is executed directly),
# then runs every tests/unit/test_*.sh file in isolation.
set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export EPICLI_FIXTURES="$REPO_ROOT/tests/fixtures"

cd "$REPO_ROOT" || exit 1

TOTAL_RUN=0
TOTAL_FAILED=0

for test_file in tests/unit/test_*.sh; do
    echo "=== $test_file ==="

    # Fresh subshell per file: sourcing install.sh/lib set globals and
    # functions that shouldn't leak between test files.
    (
        source "$REPO_ROOT/install.sh"
        for lib in "$REPO_ROOT"/lib/*.sh; do
            source "$lib"
        done
        # install.sh sets -e; tests routinely exercise nonzero return
        # codes as part of assertions, which must not abort the runner.
        set +e
        source "$REPO_ROOT/tests/unit/_helper.sh"
        source "$REPO_ROOT/$test_file"

        echo "$TESTS_RUN $TESTS_FAILED" > "$REPO_ROOT/tests/.result.$$"
    )
    read -r file_run file_failed < "$REPO_ROOT/tests/.result.$$"
    rm -f "$REPO_ROOT/tests/.result.$$"

    TOTAL_RUN=$((TOTAL_RUN + file_run))
    TOTAL_FAILED=$((TOTAL_FAILED + file_failed))
    echo ""
done

echo "================================"
echo "Ran $TOTAL_RUN assertions, $TOTAL_FAILED failed"

[ "$TOTAL_FAILED" -eq 0 ]
