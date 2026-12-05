#!/usr/bin/env bash
#
# bump_version.sh — Bump version and build number, commit, and tag locally.
#
# Usage:
#   bin/bump_version.sh v2.0.0           # release
#   bin/bump_version.sh v2.0.0-beta.1    # pre-release
#
# Versions follow Semantic Versioning 2.0.0; pre-releases carry a -beta.N suffix.
#
# What it does:
#   1. Validates the version format (vX.Y.Z or vX.Y.Z-beta.N).
#   2. Checks the working tree is clean and the tag does not exist.
#   3. Sets VERSION_NAME (X.Y.Z or X.Y.Z-beta.N; the About window and the
#      update feed show it) and increments VERSION_ID in
#      Sources/WireGuardApp/Config/Version.xcconfig. macOS
#      replaces an installed system extension only with one of another
#      version, so every release and pre-release gets a new build number.
#   4. For a release, moves the [Unreleased] entries of CHANGELOG.md under
#      "## [X.Y.Z] - date" (bin/changelog.py). A pre-release leaves them under
#      [Unreleased].
#   5. Commits with "Version bump to vX.Y.Z (build N)".
#   6. Creates a local git tag vX.Y.Z.
#
# Pushing the tag starts .github/workflows/draft-release.yml. Push when ready:
#   git push origin <branch> --tags

set -euo pipefail

cd "$(dirname "$0")/.."
VERSION_XCCONFIG="Sources/WireGuardApp/Config/Version.xcconfig"

VERSION="${1:-}"
if [[ ! "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-beta\.[0-9]+)?$ ]]; then
    echo "Usage: $0 vX.Y.Z | vX.Y.Z-beta.N"
    exit 1
fi
SHORT="${VERSION#v}"   # e.g. "2.0.0" or "2.0.0-beta.1"
BASE="${SHORT%%-*}"    # e.g. "2.0.0"

if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Error: working tree is dirty. Commit or stash changes first."
    exit 1
fi
if git rev-parse --verify --quiet "$VERSION" > /dev/null; then
    echo "Error: tag '$VERSION' already exists."
    exit 1
fi

LAST_BUILD=$(sed -n 's/^VERSION_ID[[:space:]]*=[[:space:]]*\([0-9][0-9]*\)[[:space:]]*$/\1/p' "$VERSION_XCCONFIG")
if [[ -z "$LAST_BUILD" ]]; then
    echo "Error: could not read VERSION_ID from $VERSION_XCCONFIG."
    exit 1
fi
NEW_BUILD=$(( LAST_BUILD + 1 ))

echo "Bumping to ${VERSION} (build ${NEW_BUILD})..."
sed -i '' \
    -e "s/^VERSION_NAME[[:space:]]*=.*/VERSION_NAME = ${SHORT}/" \
    -e "s/^VERSION_ID[[:space:]]*=.*/VERSION_ID = ${NEW_BUILD}/" \
    "$VERSION_XCCONFIG"
grep -q "^VERSION_NAME = ${SHORT}$" "$VERSION_XCCONFIG" && grep -q "^VERSION_ID = ${NEW_BUILD}$" "$VERSION_XCCONFIG" || {
    echo "Error: $VERSION_XCCONFIG was not updated."
    git checkout -- "$VERSION_XCCONFIG"
    exit 1
}

if [[ "$SHORT" == "$BASE" ]]; then
    if ! python3 bin/changelog.py release "$BASE"; then
        git checkout -- "$VERSION_XCCONFIG"
        exit 1
    fi
    git add CHANGELOG.md
fi

git add "$VERSION_XCCONFIG"
git commit -m "Version bump to ${VERSION} (build ${NEW_BUILD})"
# --no-sign: with tag.gpgsign set, a plain "git tag" asks for a message and fails.
git tag --no-sign "$VERSION"

echo ""
echo "Done:"
echo "  Version : ${VERSION}  (VERSION_NAME ${SHORT})"
echo "  Build   : ${NEW_BUILD}"
echo ""
echo "Push when ready:"
echo "  git push origin $(git branch --show-current) --tags"
