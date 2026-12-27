#!/usr/bin/env bash
# scripts/release.sh, in a copied folder with fake git, gh, ssh, scp and make.
# Each fake logs its call; FAKE_* variables make a check fail.

setup_release() {
    mkdir -p "$HOME/repo/scripts" "$HOME/bin"
    cp "$ROOT/scripts/release.sh" "$HOME/repo/scripts/"
    echo 1.2.3 > "$HOME/repo/latest"
    export CALLS="$HOME/calls" PATH="$HOME/bin:$PATH"
    touch "$CALLS"

    cat > "$HOME/bin/git" <<'FAKE'
#!/usr/bin/env bash
case "$*" in
    "branch --show-current")   echo "${FAKE_BRANCH:-master}" ;;
    "status --porcelain")      echo "${FAKE_CHANGES:-}" ;;
    "rev-parse HEAD")          echo aaa ;;
    "rev-parse origin/master") echo "${FAKE_REMOTE:-aaa}" ;;
    "tag --list"*)             echo "${FAKE_TAG:-}" ;;
    fetch*|ls-remote*)         ;;
    *)                         echo "git $*" >> "$CALLS" ;;
esac
FAKE
    cat > "$HOME/bin/gh" <<'FAKE'
#!/usr/bin/env bash
echo "${FAKE_CI-completed success}"
FAKE
    cat > "$HOME/bin/make" <<'FAKE'
#!/usr/bin/env bash
case "$*" in
    *check-deploy) exit "${FAKE_DEPLOY_CHECK:-0}" ;;
    *)             echo "make $*" >> "$CALLS" ;;
esac
FAKE
    chmod +x "$HOME"/bin/*
}

# release <answer>: run it; fails if release.sh fails
release() { bash "$HOME/repo/scripts/release.sh" "${2:-minor}" <<< "$1" 2>&1; }

# refuses <message>: the release stops with this message and changes nothing
refuses() {
    local output
    output="$(release y)" && { echo "released anyway"; return 1; }
    contains "$output" "$1"
    equals "1.2.3" "$(cat "$HOME/repo/latest")"
    equals "" "$(cat "$CALLS")"
}

test_release_runs_in_order() {
    setup_release
    release y
    equals "1.3.0" "$(cat "$HOME/repo/latest")"
    equals "git add latest
git commit -m v1.3.0
git tag v1.3.0
make deploy
git push origin master
git push origin v1.3.0" "$(cat "$CALLS")"
}

test_release_needs_confirmation() {
    setup_release
    local output
    output="$(release n)" && return 1
    contains "$output" "cancelled"
    equals "" "$(cat "$CALLS")"
}

test_release_refuses_other_branch()     { setup_release; export FAKE_BRANCH=feature;            refuses "switch to master"; }
test_release_refuses_uncommitted()      { setup_release; export FAKE_CHANGES="?? file";         refuses "uncommitted"; }
test_release_refuses_outdated_master()  { setup_release; export FAKE_REMOTE=bbb;                refuses "differ"; }
test_release_refuses_existing_tag()     { setup_release; export FAKE_TAG=v1.3.0;                refuses "already exists"; }
test_release_refuses_failed_tests()     { setup_release; export FAKE_CI="completed failure";    refuses "tests failed"; }
test_release_refuses_running_tests()    { setup_release; export FAKE_CI="in_progress ";         refuses "still running"; }
test_release_refuses_untested_commit()  { setup_release; export FAKE_CI="";                     refuses "have not run"; }
test_release_refuses_bad_deploy_setup() { setup_release; export FAKE_DEPLOY_CHECK=1;            refuses "upload would fail"; }

test_check_deploy() {
    mkdir "$HOME/bin" "$HOME/repo"
    cp "$ROOT/Makefile" "$ROOT/latest" "$HOME/repo/"
    printf '#!/bin/sh\necho "$FAKE_CHANGES"\n' > "$HOME/bin/git"
    printf '#!/bin/sh\nexit "${FAKE_SSH:-0}"\n' > "$HOME/bin/ssh"
    chmod +x "$HOME"/bin/*
    export PATH="$HOME/bin:$PATH" FAKE_CHANGES=""
    cd "$HOME/repo"
    contains "$(make check-deploy 2>&1 || true)" "Signing key not found"

    openssl genpkey -algorithm ed25519 -out "$HOME/.epicli-signing.pem" 2>/dev/null
    cp "$ROOT/install.sh" .
    contains "$(make check-deploy 2>&1 || true)" "does not match"

    openssl pkey -in "$HOME/.epicli-signing.pem" -pubout > install.sh
    make check-deploy
    contains "$(FAKE_SSH=1 make check-deploy 2>&1 || true)" "Cannot write"
    contains "$(FAKE_CHANGES="?? x" make check-deploy 2>&1 || true)" "Uncommitted"
}
