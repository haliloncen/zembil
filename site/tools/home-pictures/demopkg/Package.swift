// swift-tools-version: 6.2
// Four of the app's demos with the site's own made-up data: the same code, the same kits, other sample words.
// `prepare.zsh` fills `Sources/` in a scratch copy: the app's kits by symlink, the demos' files copied and patched (see
// there). Nothing of the app is changed.
//   accounts-pictures  accounts-demo, as it is
//   smart-pictures     smart-demo, with an English sample project and an English Claude Code session behind the card
//   tabs-pictures      tabs-demo, with an English page behind the resources card and the first tab called "catalog"
//   split-pictures     split-demo, with the second tab's progress as a number (the app writes the percent in the
//                      page's own way) and its Info.plist linked, so that SplitKit speaks the page's language
import PackageDescription

let checkouts = (Context.environment["ZEMBIL_PREVIEW"] ?? "../../../../preview") + "/.build/checkouts"
let ghosttySwiftSettings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("ExistentialAny"),
]
func plist(_ name: String) -> [LinkerSetting] {
    [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", Context.packageDirectory + "/plists/\(name).plist"])]
}

let package = Package(
    name: "demopkg",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(path: checkouts + "/libghostty-spm"),
        .package(path: checkouts + "/DisplayLink"),
        .package(path: checkouts + "/SwiftHighlight"),
        .package(path: checkouts + "/swift-cmark"),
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
        .target(name: "SplitKit", dependencies: ["PanelKit", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "AccountKit"),
        .target(name: "AccountViewKit", dependencies: ["AccountKit", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "SmartKit", dependencies: ["GhosttyTerminalFixed", "EngineKit", "PtyKit", "ResourceKit", "SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "MarkdownKit", dependencies: [.product(name: "cmark-gfm", package: "swift-cmark"), .product(name: "cmark-gfm-extensions", package: "swift-cmark")]),
        .target(name: "SmartCardKit", dependencies: ["SmartKit", "PanelKit", "LocaleKit", "SideChannel", "MarkdownKit", .product(name: "SwiftHighlight", package: "SwiftHighlight")],
                resources: [.process("Resources")]),
        .executableTarget(name: "accounts-pictures", dependencies: ["AccountKit", "AccountViewKit", "NotchKit"], linkerSettings: plist("accounts-pictures")),
        .executableTarget(name: "smart-pictures", dependencies: ["SmartCardKit", "SmartKit", "PanelKit"], linkerSettings: plist("smart-pictures")),
        .executableTarget(name: "tabs-pictures", dependencies: ["PanelKit", "ResourceKit"], linkerSettings: plist("tabs-pictures")),
        .executableTarget(name: "split-pictures", dependencies: ["SplitKit", "PanelKit", "EngineKit", "PtyKit", "GhosttyTerminalFixed"], linkerSettings: plist("split-pictures")),
    ],
    swiftLanguageModes: [.v6]
)
