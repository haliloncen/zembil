// swift-tools-version: 6.2
// The homepage's notch pictures: Zembil's own NotchKit (IslandPicture, the renderer tools-demo and the update tests use),
// built from the app's sources by symlink, drawn off screen in every language. Nothing of the app is changed.
import PackageDescription

let package = Package(
    name: "islandpkg",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "SideChannel"),
        .target(name: "MarkKit"),
        .target(name: "LocaleKit", resources: [.process("Resources")]),
        .target(name: "ToolKit", dependencies: ["SideChannel", "LocaleKit"], resources: [.process("Resources")]),
        .target(name: "ToolMarks", dependencies: ["ToolKit"]),
        .target(name: "NotchKit", dependencies: ["MarkKit", "ToolKit", "ToolMarks", "LocaleKit"], resources: [.process("Resources")]),
        .executableTarget(name: "island-home", dependencies: ["NotchKit", "ToolKit", "ToolMarks", "LocaleKit", "SideChannel"],
                          linkerSettings: [.unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist",
                                                         "-Xlinker", Context.packageDirectory + "/Info.plist"])]),
    ],
    swiftLanguageModes: [.v6]
)
