// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "notch",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "NotchIsland", targets: ["NotchIsland"]),
        .executable(name: "notch-spike", targets: ["notch-spike"]),
    ],
    targets: [
        .target(name: "NotchIsland"),
        .executableTarget(name: "notch-spike", dependencies: ["NotchIsland"]),
        .testTarget(name: "NotchIslandTests", dependencies: ["NotchIsland"]),
    ],
    swiftLanguageModes: [.v6]
)
