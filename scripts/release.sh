#!/usr/bin/env bash
# Release a new version: scripts/release.sh major|minor|patch
# Bumps `latest`, commits, tags, deploys to the server and pushes.
# The pushed tag makes GitHub Actions publish the release and Homebrew formula.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

current="$(cat latest)"
IFS=. read -r major minor patch <<< "$current"
case "${1:-}" in
    major) new="$((major + 1)).0.0" ;;
    minor) new="$major.$((minor + 1)).0" ;;
    patch) new="$major.$minor.$((patch + 1))" ;;
    *)     echo "Usage: $0 major|minor|patch" >&2; exit 1 ;;
esac

echo "Releasing $current -> $new"
echo "$new" > latest
git add latest
git commit -m "v$new"
git tag "v$new"

make deploy

git push
git push origin "v$new"
echo "Released v$new"
