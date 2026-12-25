#!/bin/zsh
# Usage: scripts/release.sh 0.2.0   (notes come from CHANGELOG.md)
# Tests core, builds Release, tags, pushes, and creates a GitHub release with the app zip.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$1
NOTES=$(scripts/changelog-notes.sh "$VERSION")
[[ -n "$NOTES" ]] || { echo "No CHANGELOG.md section for $VERSION; aborting." >&2; exit 1; }
(cd Packages/SamesnapCore && swift test >/dev/null)
xcodegen generate -q
rm -rf build/Build
xcodebuild -project Samesnap.xcodeproj -scheme Samesnap -configuration Release -derivedDataPath build \
  MARKETING_VERSION=$VERSION build | grep -E "error:|BUILD"
APP=build/Build/Products/Release/Samesnap.app
ENTITLEMENTS=$(codesign -d --entitlements - "$APP" 2>&1)
if [[ "$ENTITLEMENTS" == *get-task-allow* ]]; then
  echo "Release build is debuggable (get-task-allow); aborting." >&2; exit 1
fi
codesign --verify --strict --deep "$APP"
SIGNING=$(codesign -dvv "$APP" 2>&1)
[[ "$SIGNING" == *"Authority=Developer ID Application"* ]] || { echo "Not signed with Developer ID; aborting." >&2; exit 1; }

# Notarize with the App Store Connect API key (same key ascelerate uses).
KEY_ID=$(python3 -c "import json;print(json.load(open('$HOME/.ascelerate/config.json'))['keyId'])")
ISSUER=$(python3 -c "import json;print(json.load(open('$HOME/.ascelerate/config.json'))['issuerId'])")
KEY_PATH=$(python3 -c "import json;print(json.load(open('$HOME/.ascelerate/config.json'))['privateKeyPath'])")
rm -f build/Samesnap-$VERSION.zip
ditto -c -k --keepParent "$APP" build/notarize.zip
xcrun notarytool submit build/notarize.zip --key "$KEY_PATH" --key-id "$KEY_ID" --issuer "$ISSUER" --wait | tee build/notary.log
grep "status: Accepted" build/notary.log >/dev/null || { echo "Notarization failed; aborting." >&2; exit 1; }
xcrun stapler staple "$APP"
spctl --assess --type execute --verbose "$APP"
ditto -c -k --keepParent "$APP" build/Samesnap-$VERSION.zip
git tag -a v$VERSION -m "v$VERSION"
git push -q origin main v$VERSION
gh release create v$VERSION build/Samesnap-$VERSION.zip --title "v$VERSION" --notes "$NOTES"

# Update the Homebrew tap (github.com/mnurullahsaglam/homebrew-tap) to this release.
SHA=$(shasum -a 256 build/Samesnap-$VERSION.zip | awk '{print $1}')
TAP=build/homebrew-tap
rm -rf "$TAP"
gh repo clone mnurullahsaglam/homebrew-tap "$TAP" -- -q
sed -i '' -E "s/^  version \".*\"/  version \"$VERSION\"/; s/^  sha256 \".*\"/  sha256 \"$SHA\"/" "$TAP/Casks/samesnap.rb"
git -C "$TAP" commit -qam "samesnap $VERSION"
git -C "$TAP" push -q
echo "Homebrew tap updated to $VERSION"
