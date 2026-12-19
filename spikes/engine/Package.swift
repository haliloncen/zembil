// swift-tools-version: 6.2
// M0 engine spike: libghostty-spm (pinned exact), our own PTY, the OSC side-channel scanner.
import PackageDescription

// Same upcoming features libghostty-spm turns on for its targets, so the vendored
// wrapper compiles exactly as it does upstream.
let ghosttySwiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("ExistentialAny"),
]

let package = Package(
    name: "engine",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "SideChannel", targets: ["SideChannel"]),
        .library(name: "PtyKit", targets: ["PtyKit"]),
        .library(name: "EngineKit", targets: ["EngineKit"]),
        .library(name: "GhosttyTerminalFixed", targets: ["GhosttyTerminalFixed"]),
    ],
    dependencies: [
        // Exact pins: the embedder API is not stable, upgrades are deliberate.
        // We use only the prebuilt binary (product GhosttyKit) from this package.
        .package(url: "https://github.com/Lakr233/libghostty-spm.git", exact: "2.2.2026121401"),
        // The wrapper's own dependency, pinned to what 2.2.2026121401 resolves to.
        .package(url: "https://github.com/Lakr233/DisplayLink.git", exact: "3.0.2"),
    ],
    targets: [
        // Pure Swift byte scanner: OSC 7501 / 133 / 7 / 9;4 / 9 / 777, titles and BEL. No dependencies.
        .target(name: "SideChannel"),
        // forkpty + execve in C, so only async-signal-safe calls run in the child.
        .target(name: "CPty"),
        // Our PTY: shell launch (login -flp ... exec -l zsh), environment, LANG, zsh integration.
        .target(name: "PtyKit", dependencies: ["CPty"]),
        // libghostty-spm's GhosttyTerminal wrapper at tag 2.2.2026121401 (MIT), vendored
        // with the issue #128 fix applied (see PATCHES.md). Links the pinned binary.
        .target(
            name: "GhosttyTerminalFixed",
            dependencies: [
                .product(name: "GhosttyKit", package: "libghostty-spm"),
                .product(name: "DisplayLink", package: "DisplayLink"),
            ],
            exclude: ["LICENSE-libghostty-spm", "PATCHES.md"],
            resources: [
                .copy("Resources/Ghostty"),
                .copy("Resources/terminfo"),
                .process("Resources/Localization"),
            ],
            swiftSettings: ghosttySwiftSettings
        ),
        // The single adapter over libghostty: tab = surface + PTY + scanner.
        .target(
            name: "EngineKit",
            dependencies: ["SideChannel", "PtyKit", "GhosttyTerminalFixed"]
        ),
        // Accessory app: one non-activating NSPanel, driven by ctl.
        .executableTarget(name: "EngineSpike", dependencies: ["EngineKit"]),
        // Headless probe: PTY + scanner only, no window (Q2). Also a PNG pixel reader.
        .executableTarget(name: "EngineProbe", dependencies: ["SideChannel", "PtyKit"]),
        .testTarget(name: "SideChannelTests", dependencies: ["SideChannel"]),
        .testTarget(name: "PtyKitTests", dependencies: ["PtyKit"]),
        .testTarget(name: "GhosttyTerminalFixedTests", dependencies: ["GhosttyTerminalFixed"]),
    ],
    swiftLanguageModes: [.v6]
)
