import ApplicationServices

/// Menahan kursor selama slide. Tanpa izin Accessibility, slide tetap jalan
/// tapi kursornya ikut gerak. Event tap hanya hidup selama slide berlangsung.
final class CursorLock {
    private var tap: EventTap?
    private var anchor = CGPoint.zero

    static var currentPosition: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    func start() {
        guard tap == nil else { return }
        tap = EventTap([.mouseMoved]) { [unowned self] _, event in
            if event.location != anchor { CGWarpMouseCursorPosition(anchor) }
            return true
        }
    }

    func stop() { tap = nil }

    func lock(at point: CGPoint) {
        guard let tap else { return }
        anchor = point
        CGWarpMouseCursorPosition(point)
        tap.isEnabled = true
    }

    func unlock() {
        guard let tap else { return }
        tap.isEnabled = false
        // Tanpa ini kursor bisa macet sebentar setelah warp.
        CGAssociateMouseAndMouseCursorPosition(1)
    }
}
