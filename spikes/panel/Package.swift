// swift-tools-version: 6.2
// M0 panel lane: the reusable body panel of design B (PanelKit), a spike app driven by ctl,
// and a small measuring tool for screenshots (WCAG contrast, blur statistics).
import PackageDescription

let package = Package(
    name: "PanelSpike",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "PanelKit", targets: ["PanelKit"]),
        .executable(name: "panel-spike", targets: ["panel-spike"]),
        .executable(name: "panel-measure", targets: ["panel-measure"]),
    ],
    targets: [
        .target(name: "PanelKit"),
        .executableTarget(name: "panel-spike", dependencies: ["PanelKit"]),
        .executableTarget(name: "panel-measure"),
    ],
    swiftLanguageModes: [.v6]
)
