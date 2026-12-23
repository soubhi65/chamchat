#!/usr/bin/env bash
# Add a SimpleX Chat release to the "upstream" branch, without SimpleX's artwork.
# Usage: scripts/chamchat/make-upstream-snapshot.sh <tag>, then on main: git merge upstream
#
# SimpleX's code is AGPLv3, but its artwork (assets/ASSETS_LICENSE.md) may not be redistributed and its
# name and logo (docs/TRADEMARK.md) may not brand a fork. So the source is taken without its git history.
set -euo pipefail

tag=$1
repo=$(git rev-parse --show-toplevel)
work=$(mktemp -d)
trap 'git -C "$repo" worktree remove --force "$work/tree" 2>/dev/null || true; rm -rf "$work"' EXIT

git -C "$repo" fetch --no-tags --depth 1 https://github.com/simplex-chat/simplex-chat "refs/tags/$tag"
commit=$(git -C "$repo" rev-parse 'FETCH_HEAD^{commit}')
index=$work/index
export GIT_INDEX_FILE=$index
cd "$repo"
git read-tree "$commit"

# parts ChamChat does not build: the website, the iOS app, store listings, release automation
git rm -rfq --cached --ignore-unmatch -- .github website blog images media-logos fastlane assets plans apps/ios \
  docs/themes apps/multiplatform/common/src/desktopTest/snapshots
# any other picture, except the blank stand-ins in assets/default and the Material icons (ic_*), which are Google's under the Apache licence
git ls-files | grep -iE '\.(png|jpe?g|svg|gif|webp|ico|icns|mp4|webm|heic|bmp|pdf)$' \
  | grep -vE '/ic_[^/]*$|/resources/assets/default/MR/' | git update-index --force-remove --stdin
git ls-files | grep -E '/ic_(simplex|heart)[^/]*$' | git update-index --force-remove --stdin

tree=$(git write-tree)
unset GIT_INDEX_FILE
parent=()
if git rev-parse -q --verify refs/heads/upstream >/dev/null; then parent=(-p refs/heads/upstream); fi
new=$(git commit-tree "$tree" "${parent[@]}" -m "SimpleX Chat $tag without its artwork" -m "Source: https://github.com/simplex-chat/simplex-chat/commit/$commit")
git update-ref refs/heads/upstream "$new"
echo "upstream is now $tag ($new)"
