import AppKit
import LumoCore

/// Menjalankan aksi saat pojok touchpad diklik, dan menahan klik aslinya.
final class CornerController {
    let store: CornerStore
    var isEnabled = true
    /// Mengembalikan false kalau klik tidak boleh dihitung (misalnya di tengah slide).
    var shouldPress: () -> Bool = { true }
    var onPress: () -> Void = {}

    private var tracker = CornerTracker()
    private var tap: EventTap?
    private var isSwallowing = false

    init(store: CornerStore) { self.store = store }

    func start() {
        guard tap == nil else { return }
        tap = EventTap([.leftMouseDown, .leftMouseDragged, .leftMouseUp,
                        .rightMouseDown, .rightMouseDragged, .rightMouseUp]) { [unowned self] type, _ in
            handle(type)
        }
        tap?.isEnabled = true
    }

    func stop() {
        tap = nil
        isSwallowing = false
    }

    func update(_ touches: [Touch]) { tracker.update(touches) }

    private func handle(_ type: CGEventType) -> Bool {
        switch type {
        case .leftMouseDown, .rightMouseDown:
            isSwallowing = false
            guard isEnabled, let corner = tracker.pressed, store[corner].isReady, shouldPress() else { return false }
            isSwallowing = true
            onPress()
            log.info("Pojok \(corner.rawValue, privacy: .public) diklik")
            // Di luar callback, supaya event tap tidak kena timeout.
            let action = store[corner]
            DispatchQueue.main.async { action.run() }
            return true
        case .leftMouseUp, .rightMouseUp:
            defer { isSwallowing = false }
            return isSwallowing
        default:
            return isSwallowing
        }
    }
}
