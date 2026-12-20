import AppKit
import LumoCore

/// Merekam kombinasi keyboard. Pakai event tap supaya shortcut sistem seperti ⌘⇧4 ikut kerekam.
final class KeyRecorder: ObservableObject {
    @Published private(set) var corner: Corner?
    private var tap: EventTap?
    private var timeout: Timer?

    func start(for corner: Corner, completion: @escaping (KeyCombo) -> Void) {
        cancel()
        tap = EventTap([.keyDown]) { [weak self] _, event in
            guard let self, self.corner != nil else { return false }
            let combo = Self.combo(from: event)
            let isEscape = event.getIntegerValueField(.keyboardEventKeycode) == 53
                && event.flags.isDisjoint(with: [.maskCommand, .maskShift, .maskAlternate, .maskControl])
            DispatchQueue.main.async {
                self.cancel()
                if !isEscape, let combo { completion(combo) }
            }
            return true
        }
        guard let tap else { return }
        tap.isEnabled = true
        self.corner = corner
        // Keyboard ditahan selama merekam, jadi jangan sampai lupa dimatikan.
        timeout = .scheduledTimer(withTimeInterval: 8, repeats: false) { [weak self] _ in self?.cancel() }
    }

    func cancel() {
        timeout?.invalidate()
        tap = nil
        corner = nil
    }

    private static let names: [UInt16: String] = [
        36: "↩", 48: "⇥", 49: "Spasi", 51: "⌫", 53: "Esc", 76: "⌅", 115: "Home", 116: "Page Up", 117: "⌦",
        119: "End", 121: "Page Down", 123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12",
    ]

    private static func combo(from event: CGEvent) -> KeyCombo? {
        let code = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        let modifiers: [(CGEventFlags, String)] = [
            (.maskControl, "⌃"), (.maskAlternate, "⌥"), (.maskShift, "⇧"), (.maskCommand, "⌘"),
        ]
        let special = names[code]
        guard let key = special ?? NSEvent(cgEvent: event)?.characters(byApplyingModifiers: [])?.uppercased(),
              !key.isEmpty else { return nil }
        var label = modifiers.filter { event.flags.contains($0.0) }.map(\.1).joined() + key
        // Tombol panah dan F1-F12 selalu bawa flag fn, jadi tidak perlu ditampilkan.
        if special == nil, event.flags.contains(.maskSecondaryFn) { label = "fn " + label }
        let kept: CGEventFlags = [.maskControl, .maskAlternate, .maskShift, .maskCommand, .maskSecondaryFn, .maskNumericPad]
        return KeyCombo(keyCode: code, flags: event.flags.intersection(kept).rawValue, label: label)
    }
}
