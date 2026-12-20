public enum Corner: String, CaseIterable, Codable {
    case topLeft, topRight, bottomLeft, bottomRight

    public init?(x: Float, y: Float) {
        switch Zone(x: x, y: y) {
        case .topLeft: self = .topLeft
        case .topRight: self = .topRight
        case .bottomLeft: self = .bottomLeft
        case .bottomRight: self = .bottomRight
        default: return nil
        }
    }
}

/// Menentukan apakah klik yang baru terjadi berasal dari pojok touchpad.
///
/// Klik fisik terjadi saat jari masih menempel, sedangkan tap-to-click baru terkirim
/// setelah jari dilepas. Jadi tap otomatis tidak dihitung.
public struct CornerTracker {
    private var starts: [Int32: Corner] = [:]
    private var known: Set<Int32> = []
    private var current: [Touch] = []

    public init() {}

    public mutating func update(_ touches: [Touch]) {
        let ids = Set(touches.map(\.id))
        starts = starts.filter { ids.contains($0.key) }
        for touch in touches where !known.contains(touch.id) {
            starts[touch.id] = Corner(x: touch.x, y: touch.y)
        }
        known = ids
        current = touches
    }

    /// Pojok yang sedang ditekan: cuma satu jari, dan jarinya memang mulai dari pojok itu.
    public var pressed: Corner? {
        guard current.count == 1, let touch = current.first,
              let start = starts[touch.id], start == Corner(x: touch.x, y: touch.y) else { return nil }
        return start
    }
}
