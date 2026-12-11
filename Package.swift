// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "StreakWidget",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "StreakWidget", targets: ["StreakWidget"]),
    ],
    targets: [
        .target(name: "StreakCore"),
        .executableTarget(name: "StreakWidget", dependencies: ["StreakCore"]),
        .testTarget(name: "StreakCoreTests", dependencies: ["StreakCore"]),
    ]
)
