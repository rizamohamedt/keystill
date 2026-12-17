// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KeyStill",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "KeyStill"),
        .testTarget(name: "KeyStillTests", dependencies: ["KeyStill"])
    ]
)
