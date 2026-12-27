#!/usr/bin/env bash
# Release a new version: scripts/release.sh major|minor|patch
# Checks that it is safe to release, then bumps `latest`, commits, tags,
# deploys to the server and pushes. The pushed tag makes GitHub Actions publish
# the release and the Homebrew formula. Nothing changes until you confirm.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

die() { echo "Not releasing: $1" >&2; exit 1; }

current="$(cat latest)"
IFS=. read -r major minor patch <<< "$current"
case "${1:-}" in
    major) new="$((major + 1)).0.0" ;;
    minor) new="$major.$((minor + 1)).0" ;;
    patch) new="$major.$minor.$((patch + 1))" ;;
    *)     echo "Usage: $0 major|minor|patch" >&2; exit 1 ;;
esac

check_git() {
    local branch
    branch="$(git branch --show-current)"
    [ "$branch" = master ] || die "you are on '$branch', switch to master"
    [ -z "$(git status --porcelain)" ] || die "there are uncommitted or untracked files (see: git status)"

    git fetch --quiet origin master || die "could not reach GitHub"
    [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/master)" ] \
        || die "local master and origin/master differ (git pull, or push your commits)"
    [ -z "$(git tag --list "v$new")$(git ls-remote --tags origin "v$new")" ] \
        || die "tag v$new already exists"
}

# The tests must have passed on exactly the commit being released.
check_ci() {
    local result
    command -v gh >/dev/null || die "the GitHub CLI (gh) is needed to check the tests"
    result="$(gh run list --workflow test.yml --branch master --event push \
        --commit "$(git rev-parse HEAD)" --limit 1 \
        --json status,conclusion --jq '.[] | "\(.status) \(.conclusion)"')" \
        || die "could not read the test results from GitHub"
    case "$result" in
        "completed success") ;;
        "")                  die "the tests have not run on this commit yet" ;;
        completed*)          die "the tests failed on this commit (see: gh run list)" ;;
        *)                   die "the tests are still running, try again when they finish" ;;
    esac
}

echo "Checking..."
check_git
check_ci
make --no-print-directory check-deploy || die "the server upload would fail (see above)"

read -r -p "All checks passed. Release $current -> $new? [y/N] " answer || true
case "${answer:-}" in y|Y) ;; *) die "cancelled" ;; esac

echo "$new" > latest
git add latest
git commit -m "v$new"
git tag "v$new"

make deploy

git push origin master
git push origin "v$new"
echo "Released v$new"
