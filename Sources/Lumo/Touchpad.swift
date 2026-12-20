import CMultitouch
import Foundation
import LumoCore

/// Meneruskan posisi jari dari touchpad bawaan ke main thread.
enum Touchpad {
    static var onTouches: (([Touch]) -> Void)?

    static func start() -> Bool {
        LumoMTLoad() && LumoMTStart { _, touches, count, _, _ in
            var active: [Touch] = []
            if let touches {
                for touch in UnsafeBufferPointer(start: touches, count: Int(count)) where touch.state == 4 {
                    let p = touch.normalized.position
                    active.append(Touch(id: touch.identifier, x: p.x, y: p.y))
                }
            }
            DispatchQueue.main.async { Touchpad.onTouches?(active) }
        } > 0
    }

    static func stop() { LumoMTStop() }
}
