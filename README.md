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

You need macOS 14 or later and Apple's command line tools (`xcode-select --install`). There is no prebuilt download; you build it from source:

```sh
git clone https://github.com/DaveenJay/scroll-flipper.git
cd scroll-flipper
./build.sh
ditto "build/Scroll Flipper.app" "/Applications/Scroll Flipper.app"
open "/Applications/Scroll Flipper.app"
```

Then:

1. Click the warning triangle in the menu bar and choose **Allow in Accessibility Settings…**
2. Turn on **Scroll Flipper**. If it isn't listed, add it with **+**.
3. The icon changes to a filled mouse when it is working. Turn on **Start at Login** if you like.

Quit any other scroll-reversing app first, or the two will cancel out.

The build script signs with your Developer ID certificate if you have one. Otherwise it uses an ad hoc signature, and macOS may ask for the permission again after each rebuild.

## Limits

- Only vertical scrolling is reversed.
- Devices that scroll continuously, including Apple's Magic Mouse and some mice with smooth-scrolling drivers, are treated like a trackpad and not reversed.

## Uninstall

Turn off **Start at Login**, quit the app and delete it from Applications. Then remove it from System Settings → Privacy & Security → Accessibility.

## Tests

`./build.sh` runs the tests before building. They use simulated events in memory and don't scroll anything on your Mac.
