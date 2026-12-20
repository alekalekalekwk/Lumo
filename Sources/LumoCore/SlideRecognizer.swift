/// Satu jari yang menempel di touchpad. Koordinat 0...1, (0,0) = kiri bawah.
public struct Touch: Equatable {
    public var id: Int32
    public var x: Float
    public var y: Float

    public init(id: Int32, x: Float, y: Float) {
        self.id = id
        self.x = x
        self.y = y
    }
}

public enum Side { case left, right }

public enum SlideEvent: Equatable {
    /// Jari mendarat di strip, belum tentu slide.
    case armed
    case began(Side)
    /// Perubahan posisi vertikal, 1.0 = setinggi touchpad.
    case moved(Side, delta: Float)
    case ended(Side)
}

/// Slide hanya aktif kalau satu jari mulai dari strip pinggir lalu bergerak vertikal.
/// Selain itu, sentuhan diabaikan sampai semua jari dilepas.
public struct SlideRecognizer {
    private enum State {
        case idle
        case candidate(start: Touch, side: Side)
        case sliding(id: Int32, side: Side, lastY: Float)
        case ignored
    }

    /// Lebar touchpad dibanding tingginya, supaya jarak x dan y sebanding.
    static let aspect: Float = 1.6
    static let threshold: Float = 0.03

    private var state = State.idle

    public init() {}

    /// `canBegin` false = sentuhan baru diabaikan (misalnya lagi ngetik atau nge-drag).
    public mutating func update(_ touches: [Touch], canBegin: Bool = true) -> SlideEvent? {
        guard let touch = touches.first else { return finish(next: .idle) }
        guard touches.count == 1 else { return finish(next: .ignored) }

        switch state {
        case .ignored:
            return nil

        case .idle:
            guard canBegin, let side = Self.side(x: touch.x) else {
                state = .ignored
                return nil
            }
            state = .candidate(start: touch, side: side)
            return .armed

        case .candidate(let start, let side):
            guard touch.id == start.id, canBegin else {
                state = .ignored
                return nil
            }
            let dx = abs(touch.x - start.x) * Self.aspect
            let dy = abs(touch.y - start.y)
            guard max(dx, dy) > Self.threshold else { return nil }
            guard dy > dx * 1.5 else {
                state = .ignored
                return nil
            }
            state = .sliding(id: touch.id, side: side, lastY: touch.y)
            return .began(side)

        case .sliding(let id, let side, let lastY):
            guard touch.id == id else { return finish(next: .ignored) }
            guard touch.y != lastY else { return nil }
            state = .sliding(id: id, side: side, lastY: touch.y)
            return .moved(side, delta: touch.y - lastY)
        }
    }

    /// Batalkan apa pun yang sedang berjalan.
    public mutating func cancel() -> SlideEvent? { finish(next: .idle) }

    /// Abaikan sentuhan yang sedang berlangsung sampai semua jari dilepas.
    public mutating func ignoreUntilLift() -> SlideEvent? { finish(next: .ignored) }

    public var isSliding: Bool {
        if case .sliding = state { return true }
        return false
    }

    private mutating func finish(next: State) -> SlideEvent? {
        defer { state = next }
        if case .sliding(_, let side, _) = state { return .ended(side) }
        return nil
    }

    private static func side(x: Float) -> Side? {
        if x < Zone.edgeWidth { return .left }
        if x > 1 - Zone.edgeWidth { return .right }
        return nil
    }
}
