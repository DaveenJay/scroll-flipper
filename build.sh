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
# Optional: BUNDLE_ID=com.example.app ./build.sh
if [ -n "${BUNDLE_ID:-}" ]; then plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$APP/Contents/Info.plist"; fi
# A stable signature keeps the Accessibility permission valid across rebuilds.
ID=$(security find-identity -v -p codesigning | awk '/Developer ID Application/{print $2; exit}')
codesign --force --options runtime --timestamp=none --entitlements ScrollFlipper.entitlements --sign "${ID:--}" "$APP"
codesign --verify --strict "$APP"
echo "Built $APP"
