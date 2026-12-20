import AppKit
import LumoCore

/// Mengubah slide di pinggir touchpad jadi perubahan volume (kiri) dan brightness (kanan).
final class SlideController {
    /// Slide setinggi touchpad = 120% rentang, jadi 0 ke 100 tidak perlu mentok ke ujung.
    private static let sensitivity: Float = 1.2

    let cursorLock = CursorLock()
    var onChange: ((Side, Float) -> Void)?
    var onEnd: (() -> Void)?
    var isEnabled = true {
        didSet { if !isEnabled { handle(recognizer.cancel()) } }
    }

    private var recognizer = SlideRecognizer()
    private var anchor = CGPoint.zero
    private var value: Float?

    func update(_ touches: [Touch]) {
        guard isEnabled else { return }
        handle(recognizer.update(touches, canBegin: canBegin))
    }

    var isSliding: Bool { recognizer.isSliding }

    /// Pojok baru saja diklik: sentuhan ini jangan jadi slide.
    func ignoreCurrentTouch() { handle(recognizer.ignoreUntilLift()) }

    func reset() { handle(recognizer.cancel()) }

    /// Abaikan sentuhan saat tombol ditekan (lagi nge-drag) atau baru ngetik (telapak tangan).
    private var canBegin: Bool {
        !CGEventSource.buttonState(.combinedSessionState, button: .left)
            && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) > 0.4
    }

    private func handle(_ event: SlideEvent?) {
        switch event {
        case nil:
            break
        case .armed:
            anchor = CursorLock.currentPosition
        case .began(let side):
            value = side == .left ? Volume.get() : Brightness.get()
            cursorLock.lock(at: anchor)
            if let value { onChange?(side, value) }
        case .moved(let side, let delta):
            guard let old = value else { return }
            let new = min(max(old + delta * Self.sensitivity, 0), 1)
            guard new != old else { return }
            value = new
            switch side {
            case .left:
                if delta > 0 { Volume.unmute() }
                Volume.set(new)
            case .right:
                Brightness.set(new)
            }
            // Getaran kecil tiap 10% dan saat mentok.
            if Int(old * 10) != Int(new * 10) || new == 0 {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
            onChange?(side, new)
        case .ended:
            cursorLock.unlock()
            value = nil
            onEnd?()
        }
    }
}
