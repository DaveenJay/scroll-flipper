#!/bin/bash
# Tests, builds and signs build/Scroll Flipper.app. No downloads, no dependencies.
set -euo pipefail
cd "$(dirname "$0")"
rm -rf build
APP="build/Scroll Flipper.app"
mkdir -p "$APP/Contents/MacOS"
swiftc -swift-version 5 Sources/Reverse.swift Tests/main.swift -o build/tests
build/tests
swiftc -swift-version 5 -O -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$APP/Contents/MacOS/Scroll Flipper"
cp Info.plist "$APP/Contents/"
# The app icon: Assets.xcassets holds the PNGs (made by Art/make-art.swift); iconutil packs them.
mkdir -p "$APP/Contents/Resources" build/AppIcon.iconset
cp Assets.xcassets/AppIcon.appiconset/icon_*.png build/AppIcon.iconset/
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf build/AppIcon.iconset
# Optional: BUNDLE_ID=com.example.app ./build.sh
if [ -n "${BUNDLE_ID:-}" ]; then plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$APP/Contents/Info.plist"; fi
# Readable by every user on the Mac, whatever the umask.
chmod -R u+rwX,go+rX "$APP"
# A stable signature keeps the Accessibility permission valid across rebuilds.
ID=$(security find-identity -v -p codesigning | awk '/Developer ID Application/{print $2; exit}')
codesign --force --options runtime --timestamp=none --entitlements ScrollFlipper.entitlements --sign "${ID:--}" "$APP"
codesign --verify --strict "$APP"
echo "Built $APP"
