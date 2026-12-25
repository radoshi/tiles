// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tiles",
    platforms: [.macOS("27.3")],  // Supports the explicit all-apps permission request.
    targets: [
        .executableTarget(name: "Tiles"),
        .testTarget(name: "TilesTests", dependencies: ["Tiles"]),
    ]
)
