import AppKit
import LumoCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let slides = SlideController()
    private let corners = CornerController(store: CornerStore())
    private let settingsModel = SettingsModel()
    private lazy var settings = SettingsWindow(store: corners.store, model: settingsModel) { [weak self] in
        self?.openAccessibilitySettings()
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let enabledItem = NSMenuItem(title: "Slide dan pojok aktif", action: #selector(toggleEnabled), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Buka otomatis saat login", action: #selector(toggleLoginItem), keyEquivalent: "")
    private let permissionItem = NSMenuItem(title: "Izinkan Accessibility (klik pojok dan kunci kursor)…",
                                            action: #selector(openAccessibilitySettings), keyEquivalent: "")
    private let errorItem = NSMenuItem(title: "Touchpad bawaan tidak terbaca", action: nil, keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenu()
        slides.onChange = { [weak self] side, value in
            self?.show(symbol: side == .left ? "speaker.wave.2.fill" : "sun.max.fill",
                       text: " \(Int((value * 100).rounded()))%")
        }
        slides.onEnd = { [weak self] in self?.showIdle() }
        corners.shouldPress = { [weak self] in !(self?.slides.isSliding ?? false) }
        corners.onPress = { [weak self] in self?.slides.ignoreCurrentTouch() }
        Touchpad.onTouches = { [weak self] touches in
            self?.corners.update(touches)
            self?.slides.update(touches)
        }
        startTouchpad()
        LoginItem.logStatus()

        // Callback touchpad bisa mati setelah Mac bangun dari sleep.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                Touchpad.stop()
                self?.slides.reset()
                self?.corners.update([])
                self?.startTouchpad()
            }
        }

        if !AXIsProcessTrusted() {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            AXIsProcessTrustedWithOptions(options)
        }
        refreshPermission()
        // Izin bisa dikasih atau dicabut kapan saja. Kalau dicabut, event tap harus dilepas
        // karena bisa bikin klik macet.
        let timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.refreshPermission() }
        timer.tolerance = 1

        if corners.store.isEmpty { settings.show() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.show()
        return false
    }

    private func startTouchpad() {
        let started = Touchpad.start()
        errorItem.isHidden = started
        log.notice("Touchpad aktif: \(started)")
    }

    private func refreshPermission() {
        let trusted = AXIsProcessTrusted()
        if trusted {
            slides.cursorLock.start()
            corners.start()
        } else {
            slides.cursorLock.stop()
            corners.stop()
        }
        permissionItem.isHidden = trusted
        if settingsModel.hasPermission != trusted { settingsModel.hasPermission = trusted }
        if loggedPermission != trusted {
            loggedPermission = trusted
            log.notice("Izin Accessibility: \(trusted)")
        }
    }
    private var loggedPermission: Bool?

    private func setUpMenu() {
        let menu = NSMenu()
        menu.delegate = self
        let settingsItem = NSMenuItem(title: "Pengaturan…", action: #selector(openSettings), keyEquivalent: ",")
        enabledItem.state = .on
        errorItem.isHidden = true
        menu.items = [enabledItem, permissionItem, errorItem, .separator(), settingsItem, loginItem, .separator(),
                      NSMenuItem(title: "Keluar dari Lumo", action: #selector(NSApplication.terminate), keyEquivalent: "q")]
        [enabledItem, loginItem, settingsItem, permissionItem].forEach { $0.target = self }
        statusItem.menu = menu
        showIdle()
    }

    private func showIdle() { show(symbol: "circle.lefthalf.filled", text: "") }

    private func show(symbol: String, text: String) {
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Lumo")
        statusItem.button?.imagePosition = .imageLeading
        statusItem.button?.title = text
    }

    @objc private func toggleEnabled() {
        slides.isEnabled.toggle()
        corners.isEnabled = slides.isEnabled
        enabledItem.state = slides.isEnabled ? .on : .off
    }

    func menuNeedsUpdate(_ menu: NSMenu) { loginItem.state = LoginItem.isEnabled ? .on : .off }

    @objc private func toggleLoginItem() { LoginItem.toggle() }

    @objc private func openSettings() { settings.show() }

    @objc private func openAccessibilitySettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
