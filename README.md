# Scroll Flipper

A tiny macOS menu bar app that reverses your mouse wheel and leaves your trackpad alone.

macOS uses one "natural scrolling" setting for both. Scroll Flipper lets you keep natural scrolling on the trackpad and have a traditional mouse wheel.

## Privacy and security

- **No internet access.** The app runs in Apple's App Sandbox without any network permission, so macOS blocks its connections.
- **Scroll events only.** It never asks macOS for key presses, clicks or pointer movement.
- **Nothing collected.** No analytics, logging or updater. It saves one setting: whether reversing is on.
- **No dependencies.** Only Apple's frameworks, in two short source files.

macOS requires the Accessibility permission to change scroll events. That permission is broader than what the app uses, so you are welcome to read the code first: [`Reverse.swift`](Sources/Reverse.swift) flips the scrolling and [`main.swift`](Sources/main.swift) does the rest.

You can check the built app's permissions yourself. The only entry should be `com.apple.security.app-sandbox`:

```sh
codesign -d --entitlements - "/Applications/Scroll Flipper.app"
```

## Install

You need macOS 14 or later, on an Apple silicon or Intel Mac.

1. Download `Scroll-Flipper-<version>.dmg` from the [Releases page](https://github.com/DaveenJay/scroll-flipper/releases).
2. Open it and drag **Scroll Flipper** onto **Applications**.
3. Open Scroll Flipper from Applications. It has no Dock icon; it lives in the menu bar.

The app is signed with a Developer ID and notarized by Apple, so it opens without Gatekeeper warnings. You can check the download against the `.sha256` file next to it:

```sh
shasum -a 256 ~/Downloads/Scroll-Flipper-*.dmg
```

Quit any other scroll-reversing app first, or the two will cancel out.

## Allow the permission

macOS only lets an app change scroll events if you allow it under **Accessibility**. Scroll Flipper doesn't need Input Monitoring or anything else.

1. The first time it opens, Scroll Flipper explains what it needs. Click **Continue**.
2. macOS then asks for itself. Click **Open System Settings**.
3. In **Privacy & Security → Accessibility**, turn on **Scroll Flipper**. If it isn't listed, click **+** and choose it from Applications.
4. Within a few seconds the menu bar icon turns into a filled mouse. That means it's working.

If you chose **Not Now**, the menu bar shows a warning triangle. Click it and choose **Allow in Accessibility Settings…** to pick up where you left off.

## Use

Click the mouse icon in the menu bar:

- **Reverse Mouse Wheel** turns reversing on or off. The icon is an outline when it's off.
- **Start at Login** opens Scroll Flipper when you log in. If macOS asks, approve it in System Settings → General → Login Items.
- **Quit Scroll Flipper** stops it. Your mouse wheel goes back to the macOS setting.

## Build from source

You need Apple's command line tools (`xcode-select --install`):

```sh
git clone https://github.com/DaveenJay/scroll-flipper.git
cd scroll-flipper
./build.sh
ditto "build/Scroll Flipper.app" "/Applications/Scroll Flipper.app"
open "/Applications/Scroll Flipper.app"
```

The build script signs with your Developer ID certificate if you have one. Otherwise it uses an ad hoc signature, and macOS may ask for the permission again after each rebuild.

Maintainers make the release DMG with `./release.sh`, which needs a Developer ID Application certificate and a `notarytool` keychain profile; see the top of the script. The app icon and DMG background are drawn by `swift Art/make-art.swift`; run it again after changing the drawing. The first time `release.sh` runs, macOS asks to let your terminal control Finder, which lays out the DMG window.

## Limits

- Only vertical scrolling is reversed.
- Devices that scroll continuously, including Apple's Magic Mouse and some mice with smooth-scrolling drivers, are treated like a trackpad and not reversed.

## Uninstall

Turn off **Start at Login**, quit the app and delete it from Applications. Then remove it from System Settings → Privacy & Security → Accessibility.

## Tests

`./build.sh` runs the tests before building. They use simulated events in memory and don't scroll anything on your Mac.
