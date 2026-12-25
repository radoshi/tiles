// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tiles",
    platforms: [.macOS("27.3")],  // First version with per-app access requests.
    targets: [
        .executableTarget(name: "Tiles"),
        .testTarget(name: "TilesTests", dependencies: ["Tiles"]),
    ]
)
