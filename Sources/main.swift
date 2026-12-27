import AppKit
import ServiceManagement

/// Owns the event tap. It only ever asks macOS for scroll events, never keys or clicks.
final class ScrollTap {
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    var isRunning: Bool { port.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func start() -> Bool {
        if isRunning { return true }
        stop()
        let callback: CGEventTapCallBack = { _, type, event, info in
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                let tap = Unmanaged<ScrollTap>.fromOpaque(info!).takeUnretainedValue()
                if let port = tap.port { CGEvent.tapEnable(tap: port, enable: true) }
            } else {
                reverseIfMouseWheel(event)
            }
            return Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .defaultTap,
            eventsOfInterest: CGEventMask(1) << CGEventType.scrollWheel.rawValue,
            callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        let source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        self.port = port
        self.source = source
        return isRunning
    }

    func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let port { CFMachPortInvalidate(port) }
        source = nil
        port = nil
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let tap = ScrollTap()
    private let menu = NSMenu()
    private var statusItem: NSStatusItem!
    private var timer: Timer?

    private var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "enabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "enabled") }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        menu.delegate = self
        statusItem.menu = menu
        refresh()
        if enabled && !tap.isRunning {
            // Let the menu bar icon appear before the alert takes focus.
            DispatchQueue.main.async { [weak self] in self?.explainPermission() }
        }
        // Picks up the permission once granted, and recovers if macOS stops the tap.
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.refresh() }
        timer?.tolerance = 1
    }

    private func refresh() {
        if enabled { _ = tap.start() } else { tap.stop() }
        let (symbol, text) = !enabled ? ("computermouse", "Scroll Flipper: off")
            : tap.isRunning ? ("computermouse.fill", "Scroll Flipper: mouse wheel reversed")
            : ("exclamationmark.triangle", "Scroll Flipper: needs Accessibility permission")
        guard let button = statusItem.button, button.toolTip != text else { return }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: text)
        button.toolTip = text
    }

    /// Says why the permission is needed before macOS shows its own, rather alarming, prompt.
    private func explainPermission() {
        guard enabled && !tap.isRunning else { return }
        let alert = NSAlert()
        alert.messageText = "Allow Scroll Flipper to reverse your mouse wheel"
        alert.informativeText = """
            macOS only lets apps change scroll events if you allow them under \
            Privacy & Security → Accessibility.

            Scroll Flipper only asks for scroll events. It never sees key presses, clicks or \
            pointer movement, and it has no internet access.

            Click Continue, then Open System Settings, and turn on Scroll Flipper. \
            The menu bar icon becomes a filled mouse when it's working.
            """
        alert.addButton(withTitle: "Continue")
        alert.addButton(withTitle: "Not Now")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { askForPermission() }
    }

    private func askForPermission() {
        _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        refresh()
        menu.removeAllItems()
        if enabled && !tap.isRunning {
            add("Allow in Accessibility Settings…", #selector(openSettings))
            menu.addItem(.separator())
        }
        if !NSRunningApplication.runningApplications(withBundleIdentifier: "com.pilotmoon.scroll-reverser").isEmpty {
            menu.addItem(withTitle: "Quit Scroll Reverser: the two cancel out", action: nil, keyEquivalent: "")
            menu.addItem(.separator())
        }
        add("Reverse Mouse Wheel", #selector(toggle)).state = enabled ? .on : .off
        add("Start at Login", #selector(toggleLogin)).state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Scroll Flipper", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func toggle() {
        enabled.toggle()
        refresh()
        explainPermission()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
        if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    @objc private func openSettings() {
        askForPermission()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
