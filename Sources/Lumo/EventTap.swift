import ApplicationServices

/// Pembungkus CGEventTap yang bisa menahan event. Butuh izin Accessibility.
final class EventTap {
    private var port: CFMachPort!
    private var source: CFRunLoopSource!
    private let handler: (CGEventType, CGEvent) -> Bool

    /// `handler` mengembalikan true kalau event harus ditahan.
    init?(_ types: [CGEventType], handler: @escaping (CGEventType, CGEvent) -> Bool) {
        self.handler = handler
        guard AXIsProcessTrusted() else { return nil }
        let callback: CGEventTapCallBack = { _, type, event, info in
            let tap = Unmanaged<EventTap>.fromOpaque(info!).takeUnretainedValue()
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if tap.isEnabled, AXIsProcessTrusted() { CGEvent.tapEnable(tap: tap.port, enable: true) }
                return Unmanaged.passUnretained(event)
            }
            return tap.handler(type, event) ? nil : Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(
            tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: types.reduce(0) { $0 | 1 << $1.rawValue },
            callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return nil }
        self.port = port
        CGEvent.tapEnable(tap: port, enable: false)
        source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    var isEnabled = false {
        didSet { CGEvent.tapEnable(tap: port, enable: isEnabled) }
    }

    deinit {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        CFMachPortInvalidate(port)
    }
}
