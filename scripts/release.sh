#!/bin/zsh
# Usage: scripts/release.sh 0.2.0 "notes"
# Tests core, builds Release, tags, pushes, and creates a GitHub release with the app zip.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$1; NOTES=$2
(cd Packages/SamesnapCore && swift test >/dev/null)
xcodegen generate -q
xcodebuild -project Samesnap.xcodeproj -scheme Samesnap -configuration Release -derivedDataPath build \
  MARKETING_VERSION=$VERSION build | grep -E "error:|BUILD"
APP=build/Build/Products/Release/Samesnap.app
if codesign -d --entitlements - "$APP" 2>&1 | grep -q get-task-allow; then
  echo "Release build is debuggable (get-task-allow); aborting." >&2; exit 1
fi
rm -f build/Samesnap-$VERSION.zip
ditto -c -k --keepParent build/Build/Products/Release/Samesnap.app build/Samesnap-$VERSION.zip
git tag -a v$VERSION -m "v$VERSION"
git push -q origin main v$VERSION
gh release create v$VERSION build/Samesnap-$VERSION.zip --title "v$VERSION" --notes "$NOTES"
