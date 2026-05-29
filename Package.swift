// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SpriteSplit",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SpriteSplit",
            path: "Sources/SpriteSplit"
        ),
        .testTarget(
            name: "SpriteSplitTests",
            dependencies: ["SpriteSplit"],
            path: "Tests/SpriteSplitTests"
        ),
    ]
)
