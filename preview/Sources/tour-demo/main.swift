// tour-demo: pictures of the tour without a screen. Nothing is ever shown: the window is never ordered in, the glass is a
// still stand-in (the system draws real glass only on screen), and the frames are drawn from the layers.
//
//   tour-demo render OUT.png [light] [task=split] [mood=asking|done] [mascot=bat|cat|flame|zembil|none] [greet] [farewell]
//                            [size=980x560] [contrast] [solid] [island=notch|capsule|none] [done=N] [tabs=N] [panes=N]
//   tour-demo strip OUT.png [light] [task=newTab] [mascot=…]   one task from arriving to done, then the next, in frames
//   tour-demo cards OUT.png [light] [options]                 every note of the tour in a grid
//   tour-demo notepicture OUT.png [options]                    one note with real glass, drawn as the app's `ctl tour render` does
//   tour-demo walk                                             the guide through a scripted session, printed as lines
//   tour-demo settings OUT.png [light]                         the settings with the tour's door at their foot; this one orders
//                                                              a window in far outside every display (SwiftUI draws only then)
import AppKit
import NotchKit
import PanelKit
import SettingsKit
import TourKit

setvbuf(stdout, nil, _IOLBF, 0)

func log(_ s: String) { print("tour-demo: \(s)") }

struct Options {
    var dark = true
    var task = TourTask.split
    var mood = TourGuide.Mood.asking
    var mascot: MascotKind? = .bat
    var greet = false
    var farewell = false
    var size = CGSize(width: 980, height: 560)
    var contrast = false
    var solid = false
    var island = TourIsland.notch
    var done: Int?
    var tabs = 3
    var panes = 1

    init(_ args: ArraySlice<String>) {
        for arg in args {
            let kv = arg.split(separator: "=", maxSplits: 1).map(String.init)
            switch (kv[0], kv.count > 1 ? kv[1] : "") {
            case ("light", _): dark = false
            case ("dark", _): dark = true
            case ("task", let v): task = TourTask(rawValue: v) ?? task
            case ("mood", let v): mood = v == "done" ? .done : .asking
            case ("mascot", let v): mascot = MascotKind(rawValue: v)
            case ("greet", _): greet = true
            case ("farewell", _): farewell = true
            case ("contrast", _): contrast = true
            case ("solid", _): solid = true
            case ("island", let v): island = TourIsland(rawValue: v) ?? island
            case ("done", let v): done = Int(v)
            case ("tabs", let v): tabs = Int(v) ?? tabs
            case ("panes", let v): panes = Int(v) ?? panes
            case ("size", let v):
                let n = v.split(separator: "x").compactMap { Double($0) }
                if n.count == 2 { size = CGSize(width: n[0], height: n[1]) }
            default: if !arg.hasPrefix("-AppleLanguages"), !arg.hasPrefix("(") { log("unknown option \(arg)") }
            }
        }
    }

    var look: TourLook {
        dark ? TourLook(isDark: true, background: 0x171717, foreground: 0xE6E6E6, accent: 0x6CC5B0, reduceMotion: false, reduceTransparency: solid, increaseContrast: contrast)
            : TourLook(isDark: false, background: 0xFBFBFD, foreground: 0x1D1D1F, accent: 0x2F7D6D, reduceMotion: false, reduceTransparency: solid, increaseContrast: contrast)
    }

    var context: TourContext { TourContext(keyLabel: "F1", tabCount: tabs, paneCount: panes, island: island) }

    /// A note as the guide would make it, for a task in the middle of the tour.
    func note(task: TourTask? = nil, mood: TourGuide.Mood? = nil) -> TourGuide.Note {
        let task = task ?? self.task, mood = mood ?? self.mood
        let offered = TourTask.allCases.filter { $0.isOffered(in: context) }
        let index = offered.firstIndex(of: task) ?? 0
        let doneCount = done ?? index
        let dots: [TourGuide.Dot] = offered.indices.map { i in
            if farewell { return .done }
            if i == index { return mood == .done ? .done : .current }
            return i < doneCount ? .done : .todo
        }
        return TourGuide.Note(card: farewell ? .farewell : .task(task), mood: mood, dots: dots, greets: greet)
    }
}

/// The desktop and a stand-in for the panel's backdrop behind the real sheet.
final class Stage: NSView {
    var dark = true
    var sheetRect = CGRect.zero
    var background: UInt32 = 0x171717
    override var isFlipped: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        let wall = NSGradient(colors: (dark ? [0x2B4A66, 0x1C2B3A, 0x4E3B48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]).map { NSColor(hex: $0) })
        wall?.draw(in: bounds, angle: -35)
        let path = NSBezierPath(roundedRect: sheetRect, xRadius: 26, yRadius: 26)
        NSColor(hex: background, alpha: 0.93).setFill()
        path.fill()
    }
}

/// Lines of a terminal session, drawn in the theme's colours: what the note sits over.
final class FakeTerminal: NSView {
    var dark = true
    var lines: [(String, Int)] = []
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let font = NSFont.monospacedSystemFont(ofSize: 12.5, weight: .regular)
        let colours: [NSColor] = dark
            ? [NSColor(hex: 0xE6E6E6), NSColor(hex: 0x6CC5B0), NSColor(hex: 0x8AA2C8), NSColor(hex: 0xA0A0A0), NSColor(hex: 0xE5B567)]
            : [NSColor(hex: 0x1D1D1F), NSColor(hex: 0x2F7D6D), NSColor(hex: 0x3B5B9A), NSColor(hex: 0x6E6E73), NSColor(hex: 0x9A6A12)]
        for (i, line) in lines.enumerated() {
            (line.0 as NSString).draw(at: NSPoint(x: 0, y: CGFloat(i) * 18), withAttributes: [.font: font, .foregroundColor: colours[line.1]])
        }
    }
}

@MainActor
final class Pictures {
    let o: Options
    let window: NSWindow
    let stage: Stage
    let sheet: SheetView
    let terminal = FakeTerminal()
    let note: TourNoteView

    init(_ o: Options) {
        self.o = o
        let full = CGRect(origin: .zero, size: CGSize(width: o.size.width + 48, height: o.size.height + 48))
        window = NSWindow(contentRect: full, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: o.dark ? .darkAqua : .aqua)
        stage = Stage(frame: full)
        stage.wantsLayer = true
        stage.dark = o.dark
        stage.background = o.dark ? 0x171717 : 0xFBFBFD
        stage.sheetRect = CGRect(x: 24, y: 24, width: o.size.width, height: o.size.height)
        window.contentView = stage
        terminal.dark = o.dark
        terminal.lines = [
            ("~/projects/web  main", 1), ("❯ pnpm test", 0), ("", 0), (" ✓ src/money.test.ts (14)", 1), (" ✓ src/dates.test.ts (9)", 1),
            (" Test Files  2 passed (2)", 3), ("      Tests  23 passed (23)", 3), ("   Duration  812ms", 3), ("", 0),
            ("~/projects/web  main", 1), ("❯ ", 0),
        ]
        sheet = SheetView(content: terminal, theme: PanelTheme(background: stage.background, isDark: o.dark))
        sheet.requestedMode = .opaque
        sheet.opacity = 0.93
        sheet.chrome.apply(dark: o.dark)
        stage.addSubview(sheet)
        sheet.standStill(in: stage.sheetRect, theme: PanelTheme(background: stage.background, isDark: o.dark))
        let titles = ["web", "api", "notes", "logs", "build"]
        sheet.chrome.tabStrip.update((0 ..< max(1, o.tabs)).map { TabItem(titles[$0 % titles.count], id: "t\($0)") }, selected: 0, animated: false)
        note = TourNoteView(look: o.look, mascot: o.mascot)
        note.stillGlass = true
        stage.layoutSubtreeIfNeeded()
        standInForGlass(in: sheet.chrome)
        sheet.addSubview(note)
    }

    func placeNote(_ n: TourGuide.Note) {
        note.show(n, context: o.context, animated: false)
        let size = note.preferredSize(width: min(TourNoteView.Metrics.width, sheet.bounds.width - 32))
        note.frame = CGRect(x: sheet.bounds.width - size.width - 16, y: 16, width: size.width, height: size.height)
        note.show(n, context: o.context, animated: false)
    }

    /// Real glass draws white without a screen: each piece of the chrome's glass gets a quiet still stand-in.
    func standInForGlass(in view: NSView) {
        for child in view.subviews {
            if let glass = child as? NSGlassEffectView, !glass.isHidden, glass.frame.width > 0 {
                glass.isHidden = true
                let still = NSView(frame: glass.frame)
                still.wantsLayer = true
                still.layer?.backgroundColor = NSColor(white: o.dark ? 1 : 0, alpha: o.dark ? 0.09 : 0.06).cgColor
                still.layer?.cornerRadius = glass.cornerRadius
                still.layer?.cornerCurve = .continuous
                still.layer?.borderWidth = 0.5
                still.layer?.borderColor = NSColor(white: o.dark ? 1 : 0, alpha: o.dark ? 0.14 : 0.08).cgColor
                still.autoresizingMask = glass.autoresizingMask
                view.addSubview(still, positioned: .below, relativeTo: glass)
                // What the glass holds (the + of the new tab button) moves onto the stand-in.
                if let content = glass.contentView {
                    glass.contentView = nil
                    content.frame = still.bounds
                    still.addSubview(content)
                }
            } else {
                standInForGlass(in: child)
            }
        }
    }

    func picture(presentation: Bool = false) -> CGImage? {
        let scale: CGFloat = 2, full = stage.bounds
        guard let root = stage.layer, let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        stage.layoutSubtreeIfNeeded()
        stage.display()
        CATransaction.flush()
        (presentation ? (root.presentation() ?? root) : root).render(in: ctx)
        return ctx.makeImage()
    }

    /// One still: the note in its place.
    func render(to path: String) {
        placeNote(o.note())
        note.appear(animated: false)
        note.settleForPicture()
        if let image = picture() { write(image, to: path) }
    }

    func reframe() {
        let size = note.preferredSize(width: min(TourNoteView.Metrics.width, sheet.bounds.width - 32))
        note.frame = CGRect(x: sheet.bounds.width - size.width - 16, y: 16, width: size.width, height: size.height)
    }

    /// One task from arriving to done, then the next one taking its place: the layer clock is held and set to each moment.
    func strip(to path: String) {
        guard let root = stage.layer else { return }
        let first = o.note(mood: .asking)
        let offered = TourTask.allCases.filter { $0.isOffered(in: o.context) }
        let next = offered.firstIndex(of: o.task).flatMap { offered.indices.contains($0 + 1) ? offered[$0 + 1] : nil } ?? o.task
        var after = o.note(task: next, mood: .asking)
        after.dots = after.dots.enumerated().map { i, d in i == offered.firstIndex(of: o.task) ? .done : d }
        placeNote(first)
        root.speed = 0
        root.timeOffset = 0
        var frames: [(String, CGImage)] = []
        func shoot(_ label: String, at t: Double) {
            root.timeOffset = t
            if let image = picture(presentation: true) { frames.append((label, image)) }
        }
        shoot("before", at: 0)
        note.appear(animated: true)
        for (label, t) in [("0.06 s", 0.06), ("0.14 s", 0.14), ("0.3 s", 0.3), ("asking", 0.9)] { shoot(label, at: t) }
        note.show(o.note(mood: .done), context: o.context, animated: true)
        reframe()
        for (label, t) in [("done +0.1", 1.0), ("done +0.25", 1.15), ("done +0.6", 1.5)] { shoot(label, at: t) }
        note.show(after, context: o.context, animated: true)
        reframe()
        for (label, t) in [("next +0.1", 2.4), ("next", 2.8)] { shoot(label, at: t) }
        root.speed = 1
        // A grid of frames, each labelled.
        let crop = CGRect(x: (stage.sheetRect.maxX - 420) * 2, y: 0, width: 420 * 2, height: 220 * 2)
        let columns = 3, rows = (frames.count + columns - 1) / columns
        let cell = CGSize(width: crop.width, height: crop.height + 40)
        guard let ctx = CGContext(data: nil, width: Int(cell.width) * columns, height: Int(cell.height) * rows, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        ctx.setFillColor(NSColor(white: o.dark ? 0.06 : 0.94, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        for (i, frame) in frames.enumerated() {
            let x = CGFloat(i % columns) * cell.width, y = CGFloat(rows - 1 - i / columns) * cell.height
            // The image is y down in its pixels; the crop is the lower right corner of the stage.
            let flipped = CGRect(x: crop.minX, y: CGFloat(frame.1.height) - crop.height - crop.minY, width: crop.width, height: crop.height)
            if let piece = frame.1.cropping(to: flipped) { ctx.draw(piece, in: CGRect(x: x, y: y, width: crop.width, height: crop.height)) }
            let text = NSAttributedString(string: frame.0, attributes: [.font: NSFont.systemFont(ofSize: 22, weight: .medium), .foregroundColor: NSColor(white: o.dark ? 0.8 : 0.2, alpha: 1)])
            let line = CTLineCreateWithAttributedString(text)
            ctx.textPosition = CGPoint(x: x + 16, y: y + crop.height + 10)
            CTLineDraw(line, ctx)
        }
        if let image = ctx.makeImage() { write(image, to: path) }
    }

    /// Every note of the tour, one under another in two columns: each task asking, one praise, the last note.
    func cards(to path: String) {
        var notes: [TourGuide.Note] = TourTask.allCases.filter { $0.isOffered(in: o.context) }.map { o.note(task: $0, mood: .asking) }
        notes[0].greets = true
        notes.insert(o.note(task: .split, mood: .done), at: 4)
        var last = o
        last.farewell = true
        notes.append(last.note())
        var images: [CGImage] = []
        for n in notes {
            placeNote(n)
            note.appear(animated: false)
            note.settleForPicture()
            if let image = note.picture() { images.append(image) }
        }
        let gap = 24, columns = 2
        let w = images.map(\.width).max() ?? 0, rows = (images.count + columns - 1) / columns
        let rowHeights = (0 ..< rows).map { r in images[(r * columns) ..< min(images.count, r * columns + columns)].map(\.height).max() ?? 0 }
        let height = rowHeights.reduce(gap) { $0 + $1 + gap }
        guard let ctx = CGContext(data: nil, width: columns * w + (columns + 1) * gap, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        ctx.setFillColor(NSColor(hex: o.dark ? 0x1B1B1D : 0xE9E9EE).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        var top = gap
        for r in 0 ..< rows {
            for c in 0 ..< columns where r * columns + c < images.count {
                let image = images[r * columns + c]
                ctx.draw(image, in: CGRect(x: gap + c * (w + gap), y: height - top - image.height, width: image.width, height: image.height))
            }
            top += rowHeights[r] + gap
        }
        if let image = ctx.makeImage() { write(image, to: path) }
    }

    func write(_ image: CGImage, to path: String) {
        guard let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(out, image, nil)
        log("wrote \(path): \(CGImageDestinationFinalize(out)) note=\(note.frame.size)")
    }
}

/// The settings window with "Tour" at its sidebar's foot (the panel's surface, where it stood beside "Hakkında", is
/// retired), drawn by cacheDisplay in a window that is never shown (no glass, layout and text).
@MainActor
func settingsPicture(to path: String, dark: Bool) {
    let model = SettingsModel()
    var context = SettingsContext(fontFamilies: ["SF Mono", "Menlo"])
    context.showTour = { log("tour") }
    let view = SettingsWindowView(model: model, context: context)
    let size = SettingsWindowMetrics.defaultSize
    let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -30000, y: -30000), size: size), styleMask: [.borderless], backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    // The window follows the system's appearance, not the theme's.
    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let back = NSView(frame: CGRect(origin: .zero, size: size))
    back.wantsLayer = true
    back.layer?.backgroundColor = NSColor(hex: dark ? 0x2A2A2C : 0xF2F2F4).cgColor
    window.contentView = back
    view.frame = back.bounds
    back.addSubview(view)
    for _ in 0 ..< 6 {
        back.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    }
    guard let rep = back.bitmapImageRepForCachingDisplay(in: back.bounds) else { return }
    back.cacheDisplay(in: back.bounds, to: rep)
    let written = (try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))) != nil
    log("settings \(written ? path : "failed") \(size)")
}

/// The guide alone, through a made-up session, so that its rules can be read as a story.
@MainActor
func walk() {
    var guide = TourGuide(progress: TourProgress(), context: TourContext())
    var t = 0.0
    func say(_ what: String) { print(String(format: "%6.1f  %-34@ %@", t, what as NSString, guide.describe(now: t) as NSString)) }
    func at(_ time: Double, _ what: String, _ body: (inout TourGuide) -> Void) {
        // Wakes the guide at each time it asked for on the way.
        while let wake = guide.nextWake(now: t), wake <= time { t = wake; guide.update(now: t); say("(wake)") }
        t = time
        body(&guide)
        say(what)
    }
    at(0, "welcome") { $0.welcome(now: 0) }
    at(0.4, "panel shown") { $0.handle(.panelShown, now: 0.4) }
    at(5, "hidden with F1") { $0.handle(.panelHidden, now: 5) }
    at(6, "back with F1") { $0.handle(.panelShown, now: 6) }
    at(9.5, "⌘T") { $0.handle(.tabOpened, now: 9.5) }
    at(12, "typed") { $0.handle(.typed, now: 12) }
    at(12.5, "command runs") { $0.handle(.busy, now: 12.5) }
    at(30, "command ends") { $0.handle(.free, now: 30) }
    at(45, "tab dragged") { $0.handle(.tabMoved, now: 45) }
    at(48, "Later") { $0.later(now: 48) }
    at(60, "panel hidden") { $0.handle(.panelHidden, now: 60) }
    at(70, "from the menu") { $0.restart(now: 70) }
    at(70.2, "panel shown") { $0.handle(.panelShown, now: 70.2) }
    at(80, "") { _ in }
}

let arguments = CommandLine.arguments.dropFirst()
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
MainActor.assumeIsolated {
    switch arguments.first {
    case "render": if arguments.count >= 2 { Pictures(Options(arguments.dropFirst(2))).render(to: arguments[arguments.startIndex + 1]) }
    case "strip": if arguments.count >= 2 { Pictures(Options(arguments.dropFirst(2))).strip(to: arguments[arguments.startIndex + 1]) }
    case "walk": walk()
    case "cards": if arguments.count >= 2 { Pictures(Options(arguments.dropFirst(2))).cards(to: arguments[arguments.startIndex + 1]) }
    case "notepicture":
        // As the app does it: a note with real glass, drawn by `picture()`.
        if arguments.count >= 2 {
            let pictures = Pictures(Options(arguments.dropFirst(2)))
            pictures.note.stillGlass = false
            pictures.placeNote(pictures.o.note())
            pictures.note.appear(animated: false)
            if let image = pictures.note.picture() { pictures.write(image, to: arguments[arguments.startIndex + 1]) }
        }
    case "settings": if arguments.count >= 2 { settingsPicture(to: arguments[arguments.startIndex + 1], dark: !arguments.contains("light")) }
    default: log("usage: render OUT.png [options] | strip OUT.png [options] | walk")
    }
}
