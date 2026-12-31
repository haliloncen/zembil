// swift-tools-version: 6.2
// The M0 preview: the code of the engine, panel and notch spikes, put together as one app.
// Library targets are copies of the spikes' sources, adapted here; `spikes/` stays as evidence.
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
    name: "preview",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "TerminalPreview", targets: ["TerminalPreview"]),
    ],
    dependencies: [
        // Exact pins: the embedder API is not stable, upgrades are deliberate.
        // Only the prebuilt binary (product GhosttyKit) is used from this package.
        .package(url: "https://github.com/Lakr233/libghostty-spm.git", exact: "2.2.2026121401"),
        .package(url: "https://github.com/Lakr233/DisplayLink.git", exact: "3.0.2"),
        // Syntax colours for the smart card's code view. MIT, pure Swift, no dependencies; measured in spike/smart-view.
        .package(url: "https://github.com/CreatureSurvive/SwiftHighlight.git", exact: "1.0.0"),
        // Reads Markdown for the smart card (MarkdownKit). BSD-2-Clause with MIT parts, C, no dependencies: GitHub's own
        // reading of tables, task lists and footnotes, as the Swift project keeps it.
        .package(url: "https://github.com/swiftlang/swift-cmark.git", exact: "0.9.0"),
        // In-app updates (docs/v2/updates.md). MIT; the binary framework of its release, embedded by scripts/bundle.sh.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0"),
    ],
    targets: [
        // MARK: engine
        .target(name: "SideChannel"),
        .target(name: "CPty"),
        .target(name: "PtyKit", dependencies: ["CPty"]),
        // libghostty-spm's GhosttyTerminal wrapper (MIT) with the issue #128 fix; see its PATCHES.md.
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
        .target(name: "EngineKit", dependencies: ["SideChannel", "PtyKit", "GhosttyTerminalFixed"]),

        // What the processes of a tab use: CPU, memory, GPU. No windows, no permission, tested.
        .target(name: "ResourceKit", dependencies: ["LocaleKit"], resources: [.process("Resources")]),

        // MARK: windows
        // The status marks of the island and of the tabs: one drawing, one clock.
        .target(name: "MarkKit"),
        // The tools a developer runs (agents, package managers, containers, git, ssh, editors) and what they are doing,
        // from the side channel alone. Pure and tested; its words are in its own string catalog.
        .target(name: "ToolKit", dependencies: ["SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        // Our own small glyph for each family of tools and for the main ones; drawn from paths, tinted by the theme.
        .target(name: "ToolMarks", dependencies: ["ToolKit"]),
        .target(name: "PanelKit", dependencies: ["MarkKit", "ResourceKit", "ToolKit", "ToolMarks", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "NotchKit", dependencies: ["MarkKit", "ToolKit", "ToolMarks", "LocaleKit"], resources: [.process("Resources")]),

        // MARK: app logic without windows
        // The languages Zembil ships, the in-app choice (the app's AppleLanguages) and locale-aware formatting. No AppKit.
        .target(name: "LocaleKit", resources: [.process("Resources")]),
        // What a tab should show outside its grid (notch, capsule), from side-channel events. Pure and tested.
        .target(name: "SessionKit", dependencies: ["SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        // Restoring tabs (docs/v2/tabs.md, "Restoring tabs"): the saved session (versioned JSON), its folder of owner-only
        // files, the panes' saved output (cleaned, capped), when to write and read. No AppKit, no words of its own.
        .target(name: "RestoreKit"),
        // The user's global key: Carbon RegisterEventHotKey, UserDefaults form, recorder.
        .target(name: "HotKeyKit", dependencies: ["LocaleKit"], resources: [.process("Resources")]),

        // Sounds for the island's news (feat/v2-sounds): the events, the catalogue of the Mac's and the user's sounds by name,
        // the router with its rules (looking, repeats, echoes, bursts, launch quiet) and the player behind a protocol, whose
        // fake every test, demo and agent run uses. No words of its own: the settings say them.
        .target(name: "SoundKit"),

        // Nested splits: tree model (pure) and the view with dividers and drop zones.
        .target(name: "SplitKit", dependencies: ["PanelKit", "LocaleKit"], resources: [.process("Resources")]),
        // The floating glass settings and its control set. Knows nothing about the engine or the windows; SmartKit gives only
        // the words and the editor tiles of its row in Genel (the link to the engine comes along, unused here).
        .target(name: "SettingsKit", dependencies: ["HotKeyKit", "PanelKit", "LocaleKit", "AccountKit", "AccountViewKit", "SmartKit", "LoginItemKit", "SoundKit"],
                resources: [.process("Resources")]),
        // "About Zembil": the page with the basket, the creatures, the developer and the thanks. Licence texts and its strings as resources.
        .target(name: "AboutKit", dependencies: ["NotchKit", "LocaleKit"], resources: [.copy("Licenses"), .process("Resources")]),
        // What the command-line agents spent: readers for their local files, an incremental index, the numbers. No AppKit.
        .target(name: "AgentKit", linkerSettings: [.linkedLibrary("sqlite3")]),
        // The agents dashboard: a pane of the split layout, with its own strings.
        .target(name: "AgentPanelKit", dependencies: ["AgentKit", "LocaleKit"], resources: [.process("Resources")]),
        // In-app updates (docs/v2/updates.md): Sparkle behind a protocol, the channels, the development feed's loopback server,
        // the island's notice and Restart Now. Agent runs get an updater that never touches Sparkle or the network.
        // PanelKit for the place of Sparkle's windows beside the panel.
        .target(name: "UpdateKit", dependencies: ["LocaleKit", "PanelKit", .product(name: "Sparkle", package: "Sparkle")], resources: [.process("Resources")]),
        // The first-launch tour: tasks done by real events, the guide (pure, tested) and the mascot's glass note.
        .target(name: "TourKit", dependencies: ["NotchKit", "LocaleKit"], resources: [.process("Resources")]),

        // Zembil's bundle identifier, the earlier ones, and the one-time move of the settings from an earlier identifier's
        // preference domain (docs/v2/settings.md, "The move to works.halil.zembil"). No windows, no words.
        .target(name: "IdentityKit"),
        // "Open at login": the system's login item (SMAppService.mainApp) behind a protocol, one in memory for tests, demos
        // and agent runs, the switch's model, the login launch's mark and the carry-over to a new bundle id. No windows, no words.
        .target(name: "LoginItemKit", dependencies: ["IdentityKit"]),

        // Claude Code accounts: keychain vault, switch transaction, usage, auto-switch policy. No windows, tested.
        .target(name: "AccountKit"),
        // Another app of the same developer asks for a switch on this Mac (docs/v2/accounts.md, "Asked by another app"): local Mach
        // messages, the sender's signature, one press one switch. No windows, no words, no network, tested.
        .target(name: "CompanionKit", dependencies: ["AccountKit"]),
        // The accounts' cards, menu and island line. English source strings with a Turkish catalog.
        .target(name: "AccountViewKit", dependencies: ["AccountKit", "LocaleKit"], resources: [.process("Resources")]),
        // Zembil's own menu bar item and the glass panel that hangs from it (feat/v2-zembil-panel): the state, the toggle,
        // the keyboard, the classic menu on a right click. In the accounts panel's design language (AccountViewKit).
        .target(name: "ZembilMenuKit", dependencies: ["AccountKit", "AccountViewKit", "NotchKit", "MarkKit", "ToolKit", "ToolMarks", "LocaleKit", "HotKeyKit"],
                resources: [.process("Resources")]),

        // Smart paths and links (feat/v2-smart): finding and verifying what lies under ⌘, the mark, the chip, the menu, links,
        // the hand-off to editors and the settings switch. The card that shows a file is SmartCardKit's (SmartPresenter).
        .target(name: "SmartKit", dependencies: ["GhosttyTerminalFixed", "EngineKit", "PtyKit", "ResourceKit", "SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        // The harm-free bench: the real engine view, headless, replays and live programs, feature off and on. Not part of the app.
        .target(name: "SmartBench", dependencies: ["SmartKit", "EngineKit", "GhosttyTerminalFixed", "PtyKit", "SideChannel"], resources: [.copy("Fixtures")]),
        // Markdown to safe HTML for the card. No AppKit, no WebKit, no words of its own; taken from Dikiz's MarkdownCore.
        .target(name: "MarkdownKit", dependencies: [.product(name: "cmark-gfm", package: "swift-cmark"), .product(name: "cmark-gfm-extensions", package: "swift-cmark")]),
        // The smart card: code, Markdown, web pages, Quick Look, folders, big files, editing with a safe save, and the ⌘Y list.
        .target(
            name: "SmartCardKit",
            dependencies: ["SmartKit", "PanelKit", "LocaleKit", "SideChannel", "MarkdownKit", .product(name: "SwiftHighlight", package: "SwiftHighlight")],
            resources: [.process("Resources")]
        ),

        .executableTarget(
            name: "TerminalPreview",
            dependencies: ["EngineKit", "PtyKit", "SideChannel", "PanelKit", "NotchKit", "SessionKit", "HotKeyKit", "SplitKit", "SettingsKit", "ResourceKit", "AboutKit", "LocaleKit",
                           "ToolKit", "ToolMarks", "AgentKit", "AgentPanelKit", "TourKit", "AccountKit", "AccountViewKit",
                           "SmartKit", "SmartCardKit", "LoginItemKit", "ZembilMenuKit", "UpdateKit", "SoundKit", "RestoreKit", "IdentityKit", "CompanionKit"],
            // The menus, the quit alert and the notices of the app's own glue (TerminalPreviewStrings).
            resources: [.process("Resources")],
            // Sparkle.framework is embedded in Zembil.app/Contents/Frameworks (scripts/bundle.sh); in .build it lies beside the binary.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        // One small app per lane, to see and drive its part alone (docs/v2.md). Not part of the app.
        // Every demo links an Info.plist that names the 20 languages, so that `-AppleLanguages (de)` shows its words in German.
        .executableTarget(name: "tabs-demo", dependencies: ["PanelKit", "ResourceKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/tabs-demo/Info.plist"])]),
        .executableTarget(name: "split-demo", dependencies: ["SplitKit", "PanelKit", "EngineKit", "PtyKit"]),
        // Its Info.plist is linked into the binary, so that it picks languages as the app does (docs/v2/i18n.md).
        // AboutKit for the settings window's About section (feat/v2-settings-window).
        .executableTarget(name: "settings-demo", dependencies: ["SettingsKit", "HotKeyKit", "PanelKit", "LocaleKit", "SmartKit", "LoginItemKit", "SoundKit", "AboutKit",
                                                          "NotchKit", "AccountKit"],
                          exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/settings-demo/Info.plist"])]),
        .executableTarget(name: "mascot-demo", dependencies: ["NotchKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/mascot-demo/Info.plist"])]),
        .executableTarget(name: "mark-demo", dependencies: ["MarkKit", "NotchKit", "PanelKit"]),
        .executableTarget(name: "body-demo", dependencies: ["PanelKit", "EngineKit", "PtyKit"]),
        // Its Info.plist names the languages, so that `-AppleLanguages (tr)` shows the page in Turkish.
        .executableTarget(name: "about-demo", dependencies: ["AboutKit", "NotchKit", "PanelKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/about-demo/Info.plist"])]),
        .executableTarget(name: "tools-demo", dependencies: ["ToolKit", "ToolMarks", "PanelKit", "NotchKit", "SideChannel"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/tools-demo/Info.plist"])]),
        .executableTarget(name: "agents-demo", dependencies: ["AgentPanelKit", "AgentKit", "SplitKit", "PanelKit", "ToolKit", "ToolMarks"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/agents-demo/Info.plist"])]),
        // Its Info.plist names the languages, so that `-AppleLanguages (tr)` picks the tour's Turkish words for pictures.
        .executableTarget(name: "tour-demo", dependencies: ["TourKit", "NotchKit", "PanelKit", "SettingsKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/tour-demo/Info.plist"])]),
        // Pictures of the accounts views from made-up accounts. Its Info.plist names the languages, so that
        // `-AppleLanguages (tr)` picks the Turkish words.
        .executableTarget(name: "accounts-demo", dependencies: ["AccountKit", "AccountViewKit", "NotchKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/accounts-demo/Info.plist"])]),
        // Pictures of Zembil's menu bar panel from made-up tabs and accounts, every language in one run (LanguageScope).
        .executableTarget(name: "zembilmenu-demo", dependencies: ["ZembilMenuKit", "AccountKit", "AccountViewKit", "LocaleKit", "NotchKit", "ToolKit", "UpdateKit", "TourKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/zembilmenu-demo/Info.plist"])]),
        .executableTarget(name: "smart-bench", dependencies: ["SmartBench", "SmartKit", "EngineKit", "GhosttyTerminalFixed", "LocaleKit"]),
        .executableTarget(name: "smart-demo", dependencies: ["SmartCardKit", "SmartKit", "PanelKit"], exclude: ["Info.plist"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Sources/smart-demo/Info.plist"])]),
        // Both sides of CompanionKit as programs of their own: a Zembil with made-up accounts, a companion app, and impostors.
        .executableTarget(name: "companion-demo", dependencies: ["CompanionKit", "AccountKit"]),
        // Measuring helper for the scripts: who owns the window at a point. Not part of the app.
        .executableTarget(name: "preview-probe"),

        // How the tests wait for what they expect; no test target of its own.
        .target(name: "TestWaits", path: "Tests/TestWaits"),
        .testTarget(name: "SideChannelTests", dependencies: ["TestWaits", "SideChannel"]),
        .testTarget(name: "PtyKitTests", dependencies: ["TestWaits", "PtyKit", "SideChannel"]),
        .testTarget(name: "GhosttyTerminalFixedTests", dependencies: ["TestWaits", "GhosttyTerminalFixed"]),
        // The engine itself, in a window that is never ordered in: restored output and the screen read at the quit; the
        // engine's config for a font (symbol fallbacks) and pictures of the real engine drawing it, off screen.
        .testTarget(name: "EngineKitTests", dependencies: ["TestWaits", "EngineKit", "GhosttyTerminalFixed", "PtyKit", "SideChannel", "RestoreKit", "SmartBench"]),
        .testTarget(name: "MarkKitTests", dependencies: ["TestWaits", "MarkKit"]),
        .testTarget(name: "NotchKitTests", dependencies: ["TestWaits", "NotchKit", "MarkKit", "ToolKit", "LocaleKit"]),
        .testTarget(name: "SessionKitTests", dependencies: ["TestWaits", "SessionKit", "SideChannel", "LocaleKit"]),
        .testTarget(name: "RestoreKitTests", dependencies: ["TestWaits", "RestoreKit"]),
        .testTarget(name: "HotKeyKitTests", dependencies: ["TestWaits", "HotKeyKit", "LocaleKit"]),
        .testTarget(name: "SplitKitTests", dependencies: ["TestWaits", "SplitKit", "LocaleKit", "PanelKit", "AgentPanelKit", "AgentKit"]),
        .testTarget(name: "SettingsKitTests", dependencies: ["TestWaits", "SettingsKit", "AccountKit", "AccountViewKit", "LocaleKit", "SmartKit", "PanelKit", "LoginItemKit", "SoundKit"]),
        .testTarget(name: "SoundKitTests", dependencies: ["TestWaits", "SoundKit"]),
        .testTarget(name: "PanelKitTests", dependencies: ["TestWaits", "PanelKit", "ToolKit", "LocaleKit"]),
        .testTarget(name: "ResourceKitTests", dependencies: ["TestWaits", "ResourceKit", "PtyKit", "LocaleKit"]),
        .testTarget(name: "AboutKitTests", dependencies: ["TestWaits", "AboutKit", "LocaleKit"]),
        .testTarget(name: "LocaleKitTests", dependencies: ["TestWaits", "LocaleKit"]),
        .testTarget(name: "ToolKitTests", dependencies: ["TestWaits", "ToolKit", "SideChannel"]),
        .testTarget(name: "ToolMarksTests", dependencies: ["TestWaits", "ToolMarks", "ToolKit"]),
        .testTarget(name: "AgentKitTests", dependencies: ["TestWaits", "AgentKit"]),
        .testTarget(name: "AgentPanelKitTests", dependencies: ["TestWaits", "AgentPanelKit", "AgentKit", "ToolKit", "ToolMarks", "PanelKit", "SplitKit", "LocaleKit"]),
        .testTarget(name: "TourKitTests", dependencies: ["TestWaits", "TourKit"]),
        .testTarget(name: "LoginItemKitTests", dependencies: ["TestWaits", "LoginItemKit"]),
        // The settings' move with throwaway preference domains only, and the login item's carry-over after it.
        .testTarget(name: "IdentityKitTests", dependencies: ["TestWaits", "IdentityKit", "LoginItemKit"]),
        .testTarget(name: "AccountKitTests", dependencies: ["TestWaits", "AccountKit"]),
        // companion-demo: the tests sign copies of it and let them talk to each other.
        .testTarget(name: "CompanionKitTests", dependencies: ["TestWaits", "CompanionKit", "AccountKit", "companion-demo"]),
        .testTarget(name: "AccountViewKitTests", dependencies: ["TestWaits", "AccountViewKit", "AccountKit"]),
        .testTarget(name: "SmartKitTests", dependencies: ["TestWaits", "SmartKit", "LocaleKit"]),
        .testTarget(name: "SmartBenchTests", dependencies: ["TestWaits", "SmartBench", "SmartKit", "GhosttyTerminalFixed", "EngineKit"], resources: [.copy("Baseline")]),
        .testTarget(name: "MarkdownKitTests", dependencies: ["MarkdownKit"]),
        // Fixtures: tiny silent clips (made with ffmpeg's testsrc2), read by path: a resource bundle of the tests' own would hide the card's
        // (`Bundle.module`) from the tests of its words.
        .testTarget(name: "SmartCardKitTests", dependencies: ["TestWaits", "SmartCardKit", "SmartKit", "LocaleKit"], exclude: ["Fixtures"]),
        // UpdateKit for its words only: the panel's update row is measured with them in every language.
        .testTarget(name: "ZembilMenuKitTests", dependencies: ["TestWaits", "ZembilMenuKit", "AccountKit", "AccountViewKit", "NotchKit", "ToolKit", "LocaleKit", "HotKeyKit",
                                                               "UpdateKit"]),
        .testTarget(name: "UpdateKitTests", dependencies: ["TestWaits", "UpdateKit", "LocaleKit", "NotchKit", "AboutKit", "PanelKit", .product(name: "Sparkle", package: "Sparkle")]),
        // The app's own glue (feat/v2-settings-window, phase 1): the settings window's doors, its activation and the keyboard's
        // way back, the panel's rules beside it. Fakes only: no AppController is launched, nothing is shown or activated.
        // SmartBench, ToolKit and the engine for ⌘V of a picture (docs/v2/paste.md): the app's answer, driven with a real program
        // in a real terminal and the real engine, on a private pasteboard.
        .testTarget(name: "TerminalPreviewTests", dependencies: ["TestWaits", "TerminalPreview", "SettingsKit", "PanelKit", "AboutKit", "TourKit", "LocaleKit",
                                                                 "AccountKit", "AccountViewKit", "ZembilMenuKit", "SmartBench", "ToolKit",
                                                                 "GhosttyTerminalFixed", "PtyKit", "EngineKit", "SplitKit", "RestoreKit",
                                                                 "SmartCardKit", "SmartKit"]),
    ],
    swiftLanguageModes: [.v6]
)
