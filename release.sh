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
mkdir "$STAGE/.background"
cp Art/dmg-background.tiff "$STAGE/.background/background.tiff"
chmod -R go+rX "$STAGE"
# A writable image first, so Finder can save the window layout, then compressed.
# Made outside the project: Finder's .DS_Store records this image's path, which would
# otherwise put the maintainer's home folder (and user name) inside the public DMG.
RWDIR=$(mktemp -d /tmp/scrollflipper.XXXXXX)
RW="$RWDIR/Scroll Flipper.dmg"
hdiutil create -quiet -volname "Scroll Flipper" -srcfolder "$STAGE" -fs HFS+ -format UDRW -ov "$RW"
rm -rf "$STAGE"
MOUNT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | awk -F'\t' '/\/Volumes\//{print $NF; exit}')
# Lays out the window to match Art/dmg-background.tiff. Finder may ask once for Automation access.
if ! osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$(basename "$MOUNT")"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set bounds of container window to {200, 120, 800, 548}
    set opts to icon view options of container window
    set arrangement of opts to not arranged
    set icon size of opts to 128
    set text size of opts to 13
    set background picture of opts to file ".background:background.tiff"
    set position of item "Scroll Flipper.app" of container window to {150, 190}
    set position of item "Applications" of container window to {450, 190}
    update without registering applications
    delay 1
    -- Again: Finder may have restored a size it remembered for a disk with this name.
    set bounds of container window to {200, 120, 800, 548}
    delay 1
    close
  end tell
end tell
APPLESCRIPT
then
  echo "Warning: Finder didn't lay out the DMG window; the DMG works but has no background."
fi
# Finder saves the window size in .DS_Store; check it is the background's 600 x 428.
SIZE=$(python3 -c '
import plistlib, sys
d = open(sys.argv[1], "rb").read(); i = d.find(b"bwspblob")
n = int.from_bytes(d[i + 8:i + 12], "big")
print(plistlib.loads(d[i + 12:i + 12 + n])["WindowBounds"].split("}, {")[1].rstrip("}"))
' "$MOUNT/.DS_Store" 2>/dev/null || echo unknown)
[ "$SIZE" = "600, 428" ] || echo "Warning: Finder saved the DMG window as $SIZE, not 600, 428. Eject any open Scroll Flipper disk and run again."
# The disk's own icon (desktop, sidebar). After Finder, which deletes it while laying out the window.
cp "$APP/Contents/Resources/AppIcon.icns" "$MOUNT/.VolumeIcon.icns"
SetFile -c icnC "$MOUNT/.VolumeIcon.icns"
SetFile -a C "$MOUNT"
chflags hidden "$MOUNT/.background"
sync
hdiutil detach -quiet "$MOUNT"
hdiutil convert -quiet "$RW" -format UDZO -imagekey zlib-level=9 -ov -o "$DMG"
rm -rf "$RWDIR"
codesign --force --timestamp --sign "$ID" "$DMG"
codesign --verify --strict "$DMG"

if [ "$NOTARIZE" = 1 ]; then
  notarize "$DMG"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  spctl --assess --type open --context context:primary-signature --verbose "$DMG"
fi
(cd build && shasum -a 256 "$(basename "$DMG")" | tee "$(basename "$DMG").sha256")
