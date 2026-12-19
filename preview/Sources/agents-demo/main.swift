import AgentKit
import AgentPanelKit
import AppKit

/// agents-demo measure [INDEX]          the first scan of this Mac's files: counts and times only
/// agents-demo render OUT.png [--light] [--size WxH] [--alone] [--scanning] [--locale ID]
///                            [--tools 1|2|3|5|claude,codex…] [--tab summary|claude|codex|opencode|gemini|cursor] [--today|--alltime]
///                                      the dashboard with made-up numbers, drawn off screen
///                                      (strings follow -AppleLanguages "(tr)" like any app)
/// agents-demo strip OUT.png --width W [--light] [--tools …] [--tab …]
///                                      the tabs alone at a width (how they fold and scroll)
import ToolKit
import ToolMarks

let arguments = CommandLine.arguments

func option(_ name: String) -> String? {
    guard let i = arguments.firstIndex(of: name), i + 1 < arguments.count else { return nil }
    return arguments[i + 1]
}

/// The tools lane's marks, as the app gives them.
@MainActor func toolMark(_ kind: AgentKind) -> NSImage? { ToolMark(rawValue: kind.rawValue).map { ToolMarkImage.make($0, size: 16) } }

if arguments.count > 2, arguments[1] == "strip" {
    MainActor.assumeIsolated { StripPicture.run(out: URL(fileURLWithPath: arguments[2])) }
    exit(0)
}
if arguments.count > 1, arguments[1] == "measure" {
    MainActor.assumeIsolated { Measure.run(index: arguments.count > 2 ? URL(fileURLWithPath: arguments[2]) : nil) }
    exit(0)
}

guard arguments.count > 2, arguments[1] == "render" else {
    print("usage: agents-demo measure [INDEX] | render OUT.png [--light] [--size WxH] [--alone] [--scanning] [--locale ID] [--tools N|list] [--tab NAME] [--today|--alltime] | strip OUT.png --width W")
    exit(2)
}

MainActor.assumeIsolated {
    let out = URL(fileURLWithPath: arguments[2])
    let flags = Set(arguments.dropFirst(3))
    var size = CGSize(width: 980, height: 640)
    if let i = arguments.firstIndex(of: "--size"), i + 1 < arguments.count {
        let parts = arguments[i + 1].split(separator: "x").compactMap { Double($0) }
        if parts.count == 2 { size = CGSize(width: parts[0], height: parts[1]) }
    }
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let theme = flags.contains("--light") ? Themes.light : Themes.dark
    let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -30000, y: -30000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let sheet = DemoSheet(theme: theme)
    sheet.showsTerminal = !flags.contains("--alone")
    window.contentView = sheet
    sheet.dashboard.reduceMotionOverride = true
    if let i = arguments.firstIndex(of: "--locale"), i + 1 < arguments.count { sheet.dashboard.locale = Locale(identifier: arguments[i + 1]) }
    sheet.dashboard.markImage = toolMark
    sheet.dashboard.show(Synthetic.snapshot(scanning: flags.contains("--scanning"), kinds: Synthetic.kinds(option("--tools"))))
    if let tab = option("--tab").flatMap(DashboardTab.init(rawValue:)) { sheet.dashboard.selectedTab = tab }
    if flags.contains("--today") { sheet.dashboard.summaryRangeIsToday = true }
    if flags.contains("--alltime") { sheet.dashboard.summaryRangeIsAllTime = true }
    window.orderFrontRegardless() // far outside every display: it draws, nobody sees it
    let until = Date().addingTimeInterval(1.2)
    while Date() < until { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
    sheet.layoutSubtreeIfNeeded()
    guard let rep = sheet.bitmapImageRepForCachingDisplay(in: sheet.bounds) else { print("no bitmap"); exit(1) }
    sheet.cacheDisplay(in: sheet.bounds, to: rep)
    do {
        try rep.representation(using: .png, properties: [:])?.write(to: out)
        print("wrote \(out.path) \(Int(size.width))x\(Int(size.height)) dashboard=\(sheet.dashboard.frame.integral) tabs=\(sheet.dashboard.tabs.map(\.rawValue).joined(separator: ",")) shown=\(sheet.dashboard.shownTab.rawValue) fit=\(sheet.dashboard.tabFit)")
    } catch {
        print("write failed: \(error)")
        exit(1)
    }
    window.orderOut(nil)
}

/// The tab strip alone, at a given width.
@MainActor
enum StripPicture {
    static func run(out: URL) {
        let width = option("--width").flatMap(Double.init) ?? 160
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let theme = arguments.contains("--light") ? Themes.light : Themes.dark
        let dashboard = AgentDashboardView(theme: theme)
        // The whole capsule with 8 pt under it: the strip starts `stripTop` below the dashboard's top.
        let size = CGSize(width: width + 24, height: 8 + dashboard.stripBottom + 8)
        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -30000, y: -30000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let ground = FlippedGround(frame: CGRect(origin: .zero, size: size))
        ground.wantsLayer = true
        ground.layer?.backgroundColor = NSColor(hex: theme.background).cgColor
        // As the panel does: the theme's light or dark look for everything in it.
        ground.appearance = NSAppearance(named: theme.isDark ? .darkAqua : .aqua)
        dashboard.reduceMotionOverride = true
        dashboard.markImage = toolMark
        dashboard.frame = CGRect(x: 12, y: 8, width: width, height: 400)
        dashboard.show(Synthetic.snapshot(kinds: Synthetic.kinds(option("--tools"))))
        if let tab = option("--tab").flatMap(DashboardTab.init(rawValue:)) { dashboard.selectedTab = tab }
        ground.addSubview(dashboard)
        window.contentView = ground
        window.orderFrontRegardless() // far outside every display
        let until = Date().addingTimeInterval(0.6)
        while Date() < until { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        ground.layoutSubtreeIfNeeded()
        guard let rep = ground.bitmapImageRepForCachingDisplay(in: ground.bounds) else { print("no bitmap"); exit(1) }
        ground.cacheDisplay(in: ground.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: out)
        print("wrote \(out.path) width=\(Int(width)) fit=\(dashboard.tabFit) shown=\(dashboard.shownTab.rawValue)")
        window.orderOut(nil)
    }
}

final class FlippedGround: NSView {
    override var isFlipped: Bool { true }
}
