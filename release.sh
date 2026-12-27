#!/bin/bash
# Maintainer only: builds a universal app signed with Developer ID and the hardened
# runtime, has Apple notarize it, staples the ticket and packages it as a DMG.
# Needs a Developer ID Application certificate and a notarytool keychain profile:
#   xcrun notarytool store-credentials scroll-flipper --apple-id ... --team-id ...
#   NOTARY_PROFILE=scroll-flipper ./release.sh
#   ./release.sh --no-notarize    # signed app and DMG, without Apple's check
set -euo pipefail
cd "$(dirname "$0")"
PROFILE="${NOTARY_PROFILE:-scroll-flipper}"
NOTARIZE=1
[ "${1:-}" = "--no-notarize" ] && NOTARIZE=0

ID=$(security find-identity -v -p codesigning | awk '/Developer ID Application/{print $2; exit}')
[ -n "$ID" ] || { echo "No Developer ID Application certificate found"; exit 1; }
if [ "$NOTARIZE" = 1 ] && ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
  echo "No notarytool keychain profile named '$PROFILE'. Create it with:"
  echo "  xcrun notarytool store-credentials $PROFILE --apple-id YOU@EXAMPLE.COM --team-id TEAMID"
  exit 1
fi

./build.sh
APP="build/Scroll Flipper.app"
BIN="$APP/Contents/MacOS/Scroll Flipper"
VERSION=$(plutil -extract CFBundleShortVersionString raw Info.plist)
DMG="build/Scroll-Flipper-$VERSION.dmg"
for ARCH in arm64 x86_64; do
  swiftc -swift-version 5 -O -target "$ARCH-apple-macosx14.0" Sources/*.swift -o "build/$ARCH"
done
lipo -create build/arm64 build/x86_64 -output "$BIN"
rm build/arm64 build/x86_64
codesign --force --options runtime --timestamp --entitlements ScrollFlipper.entitlements --sign "$ID" "$APP"
codesign --verify --strict --all-architectures "$APP"

# Submits a file and fails unless Apple accepts it, printing Apple's log if not.
notarize() {
  local out sid status
  out=$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait --output-format json) || true
  sid=$(plutil -extract id raw - <<<"$out")
  status=$(plutil -extract status raw - <<<"$out")
  echo "Notarization of $1: $status ($sid)"
  if [ "$status" != "Accepted" ]; then
    xcrun notarytool log "$sid" --keychain-profile "$PROFILE"
    exit 1
  fi
}

# The app gets its own ticket so it opens offline after it's copied out of the DMG.
if [ "$NOTARIZE" = 1 ]; then
  ditto -c -k --keepParent "$APP" build/upload.zip
  notarize build/upload.zip
  rm build/upload.zip
  xcrun stapler staple "$APP"
  spctl --assess --type execute --verbose "$APP"
fi

STAGE=build/dmg
rm -rf "$STAGE" "$DMG"
mkdir "$STAGE"
ditto "$APP" "$STAGE/Scroll Flipper.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "Scroll Flipper" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG"
rm -rf "$STAGE"
codesign --force --timestamp --sign "$ID" "$DMG"
codesign --verify --strict "$DMG"

if [ "$NOTARIZE" = 1 ]; then
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi
(cd build && shasum -a 256 "$(basename "$DMG")" | tee "$(basename "$DMG").sha256")
