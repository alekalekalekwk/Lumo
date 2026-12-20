/// Area touchpad. Koordinat 0...1, (0,0) = kiri bawah.
public enum Zone: String {
    case topLeft = "KIRI ATAS"
    case topRight = "KANAN ATAS"
    case bottomLeft = "KIRI BAWAH"
    case bottomRight = "KANAN BAWAH"
    case leftEdge = "STRIP KIRI (volume)"
    case rightEdge = "STRIP KANAN (brightness)"
    case center = "tengah"

    public static let edgeWidth: Float = 0.08
    public static let cornerWidth: Float = 0.15
    public static let cornerHeight: Float = 0.20

    public init(x: Float, y: Float) {
        let top = y > 1 - Self.cornerHeight
        let bottom = y < Self.cornerHeight
        if x < Self.cornerWidth && top { self = .topLeft }
        else if x > 1 - Self.cornerWidth && top { self = .topRight }
        else if x < Self.cornerWidth && bottom { self = .bottomLeft }
        else if x > 1 - Self.cornerWidth && bottom { self = .bottomRight }
        else if x < Self.edgeWidth { self = .leftEdge }
        else if x > 1 - Self.edgeWidth { self = .rightEdge }
        else { self = .center }
    }
}
