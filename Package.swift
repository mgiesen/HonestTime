// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "HonestTime",
    platforms: [.macOS(.v26)],
    targets: [
        .executableTarget(
            name: "HonestTime",
            path: "Sources/HonestTime"
        ),
        .testTarget(
            name: "HonestTimeTests",
            dependencies: ["HonestTime"],
            path: "Tests/HonestTimeTests"
        ),
    ]
)
