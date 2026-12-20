// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Lumo",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CMultitouch"),
        .target(name: "LumoCore"),
        .executableTarget(name: "Lumo", dependencies: ["CMultitouch", "LumoCore"]),
        .executableTarget(name: "LumoProbe", dependencies: ["CMultitouch", "LumoCore"]),
        // Pengganti unit test: XCTest tidak tersedia tanpa Xcode penuh.
        .executableTarget(name: "LumoChecks", dependencies: ["LumoCore"]),
    ]
)
