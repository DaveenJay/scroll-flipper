<p align="center">
  <img src="Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="Scroll Flipper icon">
</p>

<h1 align="center">Scroll Flipper</h1>

<p align="center">
  <b>Your mouse wheel scrolls the classic way. Your trackpad stays natural.</b><br>
  A tiny, free menu bar app for macOS.
</p>

<p align="center">
  <a href="https://github.com/DaveenJay/scroll-flipper/releases/latest"><b>⬇︎ Download Scroll Flipper</b></a>
  &nbsp;·&nbsp; macOS 14 or later &nbsp;·&nbsp; Apple silicon and Intel
</p>

---

Mac has one "natural scrolling" setting for both the trackpad and the mouse, so one of them always feels backwards. Scroll Flipper flips only the mouse wheel. Keep natural scrolling turned on, and both will feel right.

## Install

1. **Download** the `.dmg` file from the [latest release](https://github.com/DaveenJay/scroll-flipper/releases/latest).
2. **Open it** and drag **Scroll Flipper** onto the **Applications** folder.
3. **Open Scroll Flipper** from your Applications folder.

<p align="center">
  <img src="Art/install.png" width="560" alt="The install window: drag Scroll Flipper to Applications">
</p>

Scroll Flipper is signed and checked by Apple, so it opens like any other app. It doesn't appear in the Dock. Look for its mouse icon in the menu bar at the top of your screen.

## Turn it on

The first time it opens, Scroll Flipper asks for one permission. macOS needs you to allow it before any app can change how scrolling works.

1. Click **Continue**, then **Open System Settings**.
2. Turn on **Scroll Flipper** in the list.
3. That's it. The menu bar icon becomes a filled mouse, and your wheel scrolls the classic way.

Skipped it? Click the ⚠︎ icon in the menu bar and choose **Allow in Accessibility Settings…**

## Use it

Click the mouse icon in the menu bar:

- **Reverse Mouse Wheel**: turn flipping on or off.
- **Start at Login**: open Scroll Flipper automatically when you start your Mac.
- **Quit Scroll Flipper**: stop it. Your mouse goes back to normal.

## Good to know

- **Using another scroll app?** Quit it first, or the two will cancel each other out.
- **Magic Mouse** scrolls like a trackpad, so Scroll Flipper leaves it alone. The same goes for some mice with smooth-scrolling software.
- Only up and down scrolling is flipped. Side-to-side stays as it is.

## Private by design

- **No internet.** Scroll Flipper can't go online at all. macOS blocks it.
- **Scrolling only.** It never sees your typing, clicks or where your pointer is.
- **Nothing collected.** No tracking, no accounts, no ads. It remembers one thing: whether flipping is on.

The permission macOS asks for is broader than what Scroll Flipper uses, so the code is short and open for anyone to check: [`Reverse.swift`](Sources/Reverse.swift) does the flipping and [`main.swift`](Sources/main.swift) does the rest.

## Uninstall

1. Click the menu bar icon, turn off **Start at Login**, and choose **Quit Scroll Flipper**.
2. Drag **Scroll Flipper** from Applications to the Trash.
3. Optional: remove it from System Settings → Privacy & Security → Accessibility.

---

<details>
<summary><b>For developers</b></summary>

### Build from source

You need Apple's command line tools (`xcode-select --install`). There are no dependencies.

```sh
git clone https://github.com/DaveenJay/scroll-flipper.git
cd scroll-flipper
./build.sh
ditto "build/Scroll Flipper.app" "/Applications/Scroll Flipper.app"
open "/Applications/Scroll Flipper.app"
```

`./build.sh` runs the tests first. They use simulated events in memory and don't scroll anything on your Mac. The script signs with your Developer ID certificate if you have one; otherwise it uses an ad hoc signature, and macOS may ask for the permission again after each rebuild.

### Check the app

The only entitlement should be `com.apple.security.app-sandbox`, and the download should match the `.sha256` file on the release page:

```sh
codesign -d --entitlements - "/Applications/Scroll Flipper.app"
shasum -a 256 ~/Downloads/Scroll-Flipper-*.dmg
```

### Make a release

`./release.sh` builds a universal app, signs it with Developer ID and the hardened runtime, has Apple notarize it, and packages it as a DMG. It needs a Developer ID Application certificate and a `notarytool` keychain profile; see the top of the script. The first run asks to let your terminal control Finder, which lays out the DMG window.

The app icon, the DMG background and the install picture above are drawn in code by `swift Art/make-art.swift`. Run it again after changing the drawing.

</details>
