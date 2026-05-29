// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PicSplit",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "PicSplit",
            path: "Sources/PicSplit"
        ),
        .testTarget(
            name: "PicSplitTests",
            dependencies: ["PicSplit"],
            path: "Tests/PicSplitTests"
        ),
    ]
)
