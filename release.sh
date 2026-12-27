#!/bin/bash
# Maintainer only: builds a universal app, has Apple notarize it, and zips it.
# Needs a Developer ID certificate and a notarytool keychain profile:
#   NOTARY_PROFILE=scroll-flipper ./release.sh
set -euo pipefail
cd "$(dirname "$0")"
PROFILE="${NOTARY_PROFILE:-scroll-flipper}"
./build.sh
APP="build/Scroll Flipper.app"
BIN="$APP/Contents/MacOS/Scroll Flipper"
VERSION=$(plutil -extract CFBundleShortVersionString raw Info.plist)
ZIP="build/Scroll-Flipper-$VERSION.zip"
for ARCH in arm64 x86_64; do
  swiftc -swift-version 5 -O -target "$ARCH-apple-macosx14.0" Sources/*.swift -o "build/$ARCH"
done
lipo -create build/arm64 build/x86_64 -output "$BIN"
ID=$(security find-identity -v -p codesigning | awk '/Developer ID Application/{print $2; exit}')
[ -n "$ID" ] || { echo "No Developer ID Application certificate found"; exit 1; }
codesign --force --options runtime --timestamp --entitlements ScrollFlipper.entitlements --sign "$ID" "$APP"
codesign --verify --strict --all-architectures "$APP"
[ "${1:-}" = "--no-notarize" ] && exit 0
ditto -c -k --keepParent "$APP" build/upload.zip
xcrun notarytool submit build/upload.zip --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"
spctl --assess --type execute --verbose "$APP"
ditto -c -k --keepParent "$APP" "$ZIP"
(cd build && shasum -a 256 "$(basename "$ZIP")" | tee "$(basename "$ZIP").sha256")
