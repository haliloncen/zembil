// swift-tools-version: 6.2
// The homepage's settings-file picture: Zembil's own settings window (SettingsKit) with a settings file read and not yet
// applied, drawn off screen in dark and light and in every language. The app's sources by symlink, settings-demo's
// WindowDemo.swift (its window pictures: context, bitmap, desktop) as is; nothing of the app is changed.
import PackageDescription

let checkouts = (Context.environment["ZEMBIL_PREVIEW"] ?? "../../../../preview") + "/.build/checkouts"
let ghosttySwiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("ExistentialAny"),
]

let package = Package(
    name: "settingspkg",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(path: checkouts + "/libghostty-spm"),
        .package(path: checkouts + "/DisplayLink"),
    ],
    targets: [
        .target(name: "SideChannel"),
        .target(name: "CPty"),
        .target(name: "PtyKit", dependencies: ["CPty"]),
        .target(name: "GhosttyTerminalFixed",
                dependencies: [.product(name: "GhosttyKit", package: "libghostty-spm"), .product(name: "DisplayLink", package: "DisplayLink")],
                exclude: ["LICENSE-libghostty-spm", "PATCHES.md"],
                resources: [.copy("Resources/Ghostty"), .copy("Resources/terminfo"), .process("Resources/Localization")],
                swiftSettings: ghosttySwiftSettings),
        .target(name: "EngineKit", dependencies: ["SideChannel", "PtyKit", "GhosttyTerminalFixed"]),
        .target(name: "ResourceKit", dependencies: ["LocaleKit"], resources: [.process("Resources")]),
        .target(name: "MarkKit"),
        .target(name: "ToolKit", dependencies: ["SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "ToolMarks", dependencies: ["ToolKit"]),
        .target(name: "PanelKit", dependencies: ["MarkKit", "ResourceKit", "ToolKit", "ToolMarks", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "NotchKit", dependencies: ["MarkKit", "ToolKit", "ToolMarks", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "LocaleKit", resources: [.process("Resources")]),
        .target(name: "HotKeyKit", dependencies: ["LocaleKit"], resources: [.process("Resources")]),
        .target(name: "SoundKit"),
        .target(name: "SettingsKit", dependencies: ["HotKeyKit", "PanelKit", "LocaleKit", "AccountKit", "AccountViewKit", "SmartKit", "LoginItemKit", "SoundKit"],
                resources: [.process("Resources")]),
        .target(name: "AboutKit", dependencies: ["NotchKit", "LocaleKit"], resources: [.copy("Licenses"), .process("Resources")]),
        .target(name: "LoginItemKit"),
        .target(name: "AccountKit"),
        .target(name: "AccountViewKit", dependencies: ["AccountKit", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "SmartKit", dependencies: ["GhosttyTerminalFixed", "EngineKit", "PtyKit", "ResourceKit", "SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        .executableTarget(name: "xfer-pictures", dependencies: ["SettingsKit", "HotKeyKit", "PanelKit", "LocaleKit", "SmartKit", "LoginItemKit", "SoundKit", "AboutKit",
                                                               "NotchKit", "AccountKit"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Info.plist"])]),
    ],
    swiftLanguageModes: [.v6]
)
