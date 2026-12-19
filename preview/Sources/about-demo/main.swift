// "Zembil Hakkında" alone: a panel with a page of terminal text, the glass chrome, and the about page in its surface.
//
//   about-demo [--size W%xH%] [--info path/to/Info.plist] [--key]
//
// Driven by `ctl about <command> [args]`; points are measured from the page's top left corner.
//   show [key] | hide | quit | state | describe
//   open | close | theme dark|light|nord|paper|gruvbox | opening automatic|full|short|still
//   reduce on|off | contrast on|off | transparency on|off
//   press basket|bat|cat|flame|version|thanks|credit N|<link title> | hover X Y|off | focus N | key esc|tab|shift-tab|return
//   do KIND GESTURE | quiet | size W% H% | rect | render OUT.png [W [H]] | film OUT.png [W]
//   (render and film need no screen: a stand-in for the glass; film is the full opening as a strip of frames)
//
// Links are not opened: they are written to the log. It becomes key only when started with --key and nobody has touched
// the Mac for two minutes, and lets go at the first touch.
import AboutKit
import AppKit
import NotchKit
import ImageIO
import PanelKit

setvbuf(stdout, nil, _IOLBF, 0)

func log(_ text: String) { print("[\(String(format: "%.3f", ProcessInfo.processInfo.systemUptime))] \(text)") }

/// A page of text, so that the glass has something to lie over.
final class PageText: NSView {
    var dark = true { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) {
        let font = NSFont(name: "FiraCode-Regular", size: 14) ?? .monospacedSystemFont(ofSize: 14, weight: .regular)
        let fg = NSColor(hex: dark ? 0xCACACA : 0x1D1D1F), blue = NSColor(hex: dark ? 0x5DA9F6 : 0x0054BD)
        let green = NSColor(hex: dark ? 0xB1E969 : 0x16702F), yellow = NSColor(hex: dark ? 0xEBD99C : 0x7D5200), red = NSColor(hex: dark ? 0xFF615A : 0xC4001A)
        let lines: [[(String, NSColor)]] = [
            [("~/projeler/katalog ", blue), ("ana ", NSColor(hex: dark ? 0xE86AFF : 0x9229A6)), ("❯ ", green), ("git log --oneline -6", fg)],
            [("c41aa02", yellow), (" Merge branch 'yayin-oncesi'", fg)],
            [("77d0b5e", yellow), (" fiyat: kuruş yuvarlaması tam sayıya taşındı", fg)],
            [("19c4f83", yellow), (" arayüz: boş sonuç ekranı ve “şunu mu demek istedin” satırı", fg)],
            [("e5a6620", yellow), (" dizin: kayıt ekleme toplu hale getirildi, 40.000 kitapta 3,1 sn → 0,4 sn", fg)],
            [("~/projeler/katalog ", blue), ("ana ", NSColor(hex: dark ? 0xE86AFF : 0x9229A6)), ("❯ ", green), ("pnpm test", fg)],
            [(" ✓ ", green), ("test/arama/dizin.test.ts (112 test) 1198 ms", fg)],
            [(" ✗ ", red), ("test/arama/para.test.ts beklenen 12,40 ₺, gelen 12.4", fg)],
        ]
        var y: CGFloat = 60, i = 0
        while y < bounds.height {
            let text = NSMutableAttributedString()
            for (s, c) in lines[i % lines.count] { text.append(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: c])) }
            text.draw(at: CGPoint(x: 18, y: y))
            y += 21
            i += 1
        }
    }
}

/// A desktop picture behind the panel: colours for the glass, and nothing of the owner's windows in the captures.
final class Plate: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        level = .floating
        let v = NSView()
        v.wantsLayer = true
        contentView = v
    }
    override var canBecomeKey: Bool { false }
    func paint(dark: Bool) {
        guard let layer = contentView?.layer else { return }
        layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        let g = CAGradientLayer()
        g.frame = layer.bounds
        g.startPoint = CGPoint(x: 0, y: 1)
        g.endPoint = CGPoint(x: 1, y: 0)
        g.colors = (dark ? [0x2B4A66, 0x1C2B3A, 0x6B4A48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]).map { NSColor(hex: $0).cgColor }
        layer.addSublayer(g)
        for (i, c) in [0xC8553D, 0x3F7D6E, 0xE0A458, 0x4C6FA5].enumerated() {
            let d = CALayer()
            d.backgroundColor = NSColor(hex: UInt32(c), alpha: 0.75).cgColor
            let s = 150 + CGFloat(i) * 40
            d.frame = CGRect(x: layer.bounds.width * (0.12 + 0.23 * CGFloat(i)), y: layer.bounds.height * (i % 2 == 0 ? 0.58 : 0.1), width: s, height: s)
            d.cornerRadius = s / 2
            layer.addSublayer(d)
        }
    }
}


/// Stand-in for the glass of the surface in renders made without a screen (the system draws real glass only on screen):
/// the panel's sheet with its text, and over it a lit, slightly lighter body with a rim, as design B draws it.
final class OffscreenStage: NSView {
    var dark = true
    var background: UInt32 = 0x171717
    var surface = CGRect.zero
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        guard let cg = NSGraphicsContext.current?.cgContext else { return }
        // The desktop.
        let wall = NSGradient(colors: (dark ? [0x2B4A66, 0x1C2B3A, 0x6B4A48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]).map { NSColor(hex: $0) })
        wall?.draw(in: bounds, angle: -35)
        // The sheet: the theme's background at the panel's opacity.
        let sheet = bounds.insetBy(dx: 10, dy: 10)
        NSColor(hex: background, alpha: 0.9).setFill()
        NSBezierPath(roundedRect: sheet, xRadius: 26, yRadius: 26).fill()
        // The surface: light from the top left, a rim.
        let r = surface, path = CGPath(roundedRect: r, cornerWidth: 18, cornerHeight: 18, transform: nil)
        cg.saveGState()
        cg.addPath(path)
        cg.clip()
        NSColor(hex: background, alpha: 1).blended(withFraction: dark ? 0.07 : 0.35, of: .white)?.setFill()
        cg.fill(r)
        NSGradient(colors: [NSColor(white: 1, alpha: dark ? 0.06 : 0.25), NSColor(white: 1, alpha: 0)])?.draw(in: r, angle: -90)
        cg.restoreGState()
        cg.addPath(path)
        cg.setLineWidth(1)
        cg.replacePathWithStrokedPath()
        cg.clip()
        NSGradient(colors: [NSColor(white: 1, alpha: dark ? 0.4 : 0.9), NSColor(white: 1, alpha: 0.05), NSColor(white: dark ? 1 : 0, alpha: 0.15)])?.draw(in: r, angle: -55)
    }
}

@MainActor
final class Demo: NSObject, NSApplicationDelegate {
    var body: BodyPanelController!
    var sheet: SheetView { body.sheet }
    var panel: BodyPanel { body.panel }
    let text = PageText()
    let plate = Plate()
    var about: AboutView!
    var themeName = "dark"
    var mayTakeKey = false
    var watch: Timer?

    static let themes: [String: (AboutTheme, UInt32)] = [
        "dark": (.dark, 0x171717),
        "light": (.light, 0xFBFBFD),
        // Nord, Kâğıt and Gruvbox Dark of the catalogue: background, foreground, accent (blue, lifted), second colour.
        "nord": (AboutTheme(isDark: true, background: 0x2E3440, foreground: 0xD8DEE9, accent: 0x81A1C1, accent2: 0x88C0D0), 0x2E3440),
        "paper": (AboutTheme(isDark: false, background: 0xF6F1E6, foreground: 0x2B2B2B, accent: 0x2F5F9E, accent2: 0x8A3F8F), 0xF6F1E6),
        "gruvbox": (AboutTheme(isDark: true, background: 0x282828, foreground: 0xEBDBB2, accent: 0x83A598, accent2: 0x8EC07C), 0x282828),
    ]

    static var idleSeconds: Double {
        CGEventType(rawValue: ~0).map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) } ?? 0
    }

    func applicationDidFinishLaunching(_: Notification) {
        let args = CommandLine.arguments
        func value(_ name: String) -> String? { args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
        mayTakeKey = args.contains("--key")
        var version = AboutVersion.current
        if let path = value("--info"), let info = NSDictionary(contentsOfFile: path) as? [String: Any] {
            version = AboutVersion(info: info, os: ProcessInfo.processInfo.operatingSystemVersion, osBuild: AboutVersion.current.system.split(separator: "(").last.map { String($0.dropLast()) })
        }
        AboutLinks.open = { log("link: \($0.absoluteString)") }
        AboutLinks.copy = { log("copy: \($0)") }
        about = AboutView(version: version, theme: .dark)
        about.onEvent = { log("about: \($0)") }

        body = BodyPanelController(content: text, theme: PanelTheme(background: 0x171717, isDark: true))
        body.log = { _ in }
        let m = NSEvent.mouseLocation
        body.forcedScreenIndex = NSScreen.screens.firstIndex { !NSMouseInRect(m, $0.frame, false) } ?? 0
        if let s = value("--size")?.split(separator: "x").compactMap({ Double($0) }), s.count == 2 { body.sizes[.ust] = PanelSize(width: s[0], height: s[1]) }
        body.focusView = { [unowned self] in sheet.chrome.isSurfaceOpen ? nil : text }
        sheet.chrome.tabStrip.update([TabItem("~/katalog", id: "1")], selected: 0, animated: false)
        sheet.chrome.onSettings = { [unowned self] _ in openAbout() }
        sheet.chrome.onSurfaceDismissed = { log("surface dismissed") }
        body.onSettled = { [unowned self] shown in
            if shown { logRect() } else { sheet.chrome.dismissSurface(animated: false) }
        }
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"),
                                                            object: "about", suspensionBehavior: .deliverImmediately)
        log("ready pid=\(getpid()) version=\(version.label) screen=\(body.forcedScreenIndex ?? -1)")
    }

    func applyTheme() {
        let (theme, background) = Self.themes[themeName] ?? Self.themes["dark"]!
        text.dark = theme.isDark
        body.setTheme(PanelTheme(background: background, isDark: theme.isDark))
        sheet.chrome.apply(dark: theme.isDark)
        about.theme = theme
        plate.paint(dark: theme.isDark)
    }

    func openAbout(animated: Bool = true) {
        let room = body.sheetRectInWindow.insetBy(dx: PanelMetrics.chromeInset, dy: PanelMetrics.chromeInset).size
        let want = about.preferredSize(width: room.width)
        sheet.chrome.presentSurface(about, size: CGSize(width: min(want.width, room.width), height: min(want.height, room.height)), animated: animated)
        panel.makeFirstResponder(about)
    }

    func logRect() {
        let r = body.animatedRectTopLeft
        log("RECT \(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(r.height)) scale=\(panel.screen?.backingScaleFactor ?? 0)")
    }

    func showPanel(key: Bool) {
        let screen = NSScreen.screens[body.forcedScreenIndex ?? 0]
        plate.setFrame(CGRect(x: screen.frame.minX, y: screen.frame.maxY - 900, width: screen.frame.width, height: 900), display: false)
        plate.paint(dark: Self.themes[themeName]?.0.isDark ?? true)
        plate.orderFrontRegardless()
        let takes = key && mayTakeKey && Self.idleSeconds >= 120
        if key, !takes { log("key refused: idle \(Int(Self.idleSeconds)) s") }
        body.show(makeKey: takes)
        if takes { watchOwner() }
    }

    func watchOwner() {
        watch?.invalidate()
        watch = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, Self.idleSeconds < 1 else { return }
                log("OWNER IS BACK")
                self.watch?.invalidate()
                self.watch = nil
                self.panel.orderOut(nil)
                self.plate.orderOut(nil)
            }
        }
    }


    /// A window that is never shown, with the stand-in for the panel and its glass, and the page in it.
    func stage(width: CGFloat, height: CGFloat) -> (window: NSWindow, stage: OffscreenStage) {
        if sheet.chrome.isSurfaceOpen { sheet.chrome.dismissSurface(animated: false) }
        let (theme, background) = Self.themes[themeName] ?? Self.themes["dark"]!
        let margin: CGFloat = 40
        let full = CGRect(x: 0, y: 0, width: width + 2 * margin, height: height + 2 * margin)
        let window = NSWindow(contentRect: full, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let stage = OffscreenStage(frame: full)
        stage.dark = theme.isDark
        stage.background = background
        stage.surface = CGRect(x: margin, y: margin, width: width, height: height)
        stage.wantsLayer = true
        window.contentView = stage
        about.frame = stage.surface
        // A closed surface leaves its content faded out.
        about.alphaValue = 1
        // The surface clips its contents to its corners.
        about.layer?.cornerRadius = 18
        about.layer?.cornerCurve = .continuous
        about.layer?.masksToBounds = true
        return (window, stage)
    }

    func unstage(_ window: NSWindow) {
        about.removeFromSuperview()
        about.layer?.masksToBounds = false
        about.layer?.cornerRadius = 0
        window.contentView = nil
    }

    /// The stage as a picture at twice its size. `presentation`: as Core Animation shows it at this moment, animations
    /// included; otherwise the layers' own values.
    func picture(of stage: NSView, presentation: Bool = false) -> CGImage? {
        let scale: CGFloat = 2, full = stage.bounds
        guard let model = stage.layer, let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // The bitmap is y up, the stage y down.
        ctx.translateBy(x: 0, y: full.height * scale)
        ctx.scaleBy(x: scale, y: -scale)
        CATransaction.flush()
        let layer = presentation ? (model.presentation() ?? model) : model
        if presentation, model.presentation() == nil { log("film: no presentation layer, drawing the model") }
        layer.render(in: ctx)
        return ctx.makeImage()
    }

    func write(_ image: CGImage, to path: String) {
        guard let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(out, image, nil)
        log("wrote \(path): \(CGImageDestinationFinalize(out))")
    }

    /// Draws the page without a screen: a stand-in for the panel and its glass, the page itself as it is.
    func render(to path: String, width: CGFloat, height: CGFloat) {
        let (window, stage) = stage(width: width, height: height)
        let saved = about.opening
        about.opening = .still
        stage.addSubview(about)
        about.opening = saved
        stage.layoutSubtreeIfNeeded()
        stage.display()
        let image = picture(of: stage)
        unstage(window)
        if let image { write(image, to: path) }
    }

    /// The full opening as a strip of frames, without a screen. The page's layer time is held and set to each moment in
    /// turn, and the frame is drawn from the presentation layers, so every Core Animation part of the opening is in it at
    /// its exact time. The creatures' own movements run on a display link, which does not run in a window that is never
    /// shown: they appear at their moment, at rest.
    func film(to path: String, width: CGFloat) {
        let times: [Double] = [0, 0.3, 0.6, 0.64, 0.68, 0.72, 0.78, 0.86, 0.94, 1.02, 1.1, 1.2, 1.32, 1.5, 2.0]
        let height = about.preferredSize(width: width).height
        let (window, stage) = stage(width: width, height: height)
        let saved = about.opening
        about.opening = .full
        stage.addSubview(about) // the page opens as it moves into the window
        about.opening = saved
        guard let start = about.openingStart, let layer = about.layer else { unstage(window); log("film: no opening"); return }
        layer.speed = 0
        layer.timeOffset = start
        var frames: [CGImage] = []
        func shoot(_ i: Int) {
            guard i < times.count else {
                layer.speed = 1
                layer.timeOffset = 0
                unstage(window)
                if let strip = Self.strip(frames, times: times, crop: CGRect(x: 40, y: 40, width: width, height: min(height, 620)), columns: 5) { write(strip, to: path) }
                log("film: \(frames.count) frames")
                return
            }
            // The page's own timers (the creatures' arrivals) run on the clock: wait for the moment, then set the layers to it.
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, start + times[i] - CACurrentMediaTime())) { [self] in
                layer.timeOffset = start + times[i]
                stage.display()
                if let image = picture(of: stage, presentation: true) { frames.append(image) }
                shoot(i + 1)
            }
        }
        shoot(0)
    }

    /// Frames side by side in rows, each cut to `crop` (stage points) at half their pixel size, with its time over it.
    static func strip(_ frames: [CGImage], times: [Double], crop: CGRect, columns: Int) -> CGImage? {
        guard !frames.isEmpty else { return nil }
        let label: CGFloat = 26, gap: CGFloat = 12
        let rows = (frames.count + columns - 1) / columns
        let size = CGSize(width: CGFloat(columns) * (crop.width + gap) + gap, height: CGFloat(rows) * (crop.height + label + gap) + gap)
        guard let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(NSColor(white: 0.12, alpha: 1).cgColor)
        ctx.fill(CGRect(origin: .zero, size: size))
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        for (i, frame) in frames.enumerated() {
            let col = CGFloat(i % columns), row = CGFloat(i / columns)
            let x = gap + col * (crop.width + gap), top = size.height - gap - row * (crop.height + label + gap)
            // The frame is at twice the stage's size, y down in the picture.
            if let cut = frame.cropping(to: CGRect(x: crop.minX * 2, y: crop.minY * 2, width: crop.width * 2, height: crop.height * 2)) {
                ctx.interpolationQuality = .high
                ctx.draw(cut, in: CGRect(x: x, y: top - label - crop.height, width: crop.width, height: crop.height))
            }
            let text = NSAttributedString(string: String(format: "%.2f s", times[i]), attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 15, weight: .semibold), .foregroundColor: NSColor.white])
            text.draw(at: CGPoint(x: x + 4, y: top - label + 5))
        }
        NSGraphicsContext.current = nil
        return ctx.makeImage()
    }

    @objc func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        log("ctl: \(cmd) \(arg)")
        let a = arg.split(separator: " ").map(String.init), n = a.compactMap { Double($0) }
        switch cmd {
        case "show":
            showPanel(key: a.first == "key")
            log("shown key=\(panel.isKeyWindow)")
        case "hide":
            watch?.invalidate()
            watch = nil
            body.hide()
            plate.orderOut(nil)
        case "quit": NSApp.terminate(nil)
        case "open":
            if !panel.isVisible { showPanel(key: false) }
            openAbout()
        case "close": sheet.chrome.dismissSurface(animated: true)
        case "theme":
            themeName = a.first ?? "dark"
            applyTheme()
        case "opening": AboutView.Opening(rawValue: a.first ?? "").map { about.opening = $0 }
        case "reduce": about.reduceMotionOverride = a.first == "on"; ChromeMotion.reducedOverride = a.first == "on"
        case "contrast": about.increaseContrastOverride = a.first == "on"
        case "transparency": about.reduceTransparencyOverride = a.first == "on"
        case "press": log("press \(arg): \(about.pressForTesting(arg))")
        case "hover": about.hoverForTesting(at: n.count == 2 ? CGPoint(x: n[0], y: n[1]) : nil)
        case "focus": about.focusForTesting(Int(n.first ?? 0))
        case "key": key(a.first ?? "")
        case "do":
            if a.count == 2, let kind = MascotKind(rawValue: a[0]) { log("do: \(about.figure(kind)?.perform(named: a[1]) ?? false)") }
        case "quiet": log("quiet=\(about.isQuiet)")
        case "describe": log("describe\n" + about.describeForTesting)
        case "state":
            log("state key=\(panel.isKeyWindow) visible=\(panel.isVisible) frame=\(panel.frame) sheet=\(sheet.frame) chrome=\(sheet.chrome.frame) open=\(sheet.chrome.isSurfaceOpen) thanks=\(about.isThanksOpen) size=\(about.bounds.size) first=\(String(describing: panel.firstResponder.map { type(of: $0) }))")
            let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
            for w in list where (w[kCGWindowOwnerPID as String] as? Int32) == getpid() {
                log("window \(w[kCGWindowNumber as String] ?? "?") layer=\(w[kCGWindowLayer as String] ?? "?") onscreen=\(w[kCGWindowIsOnscreen as String] ?? "?") alpha=\(w[kCGWindowAlpha as String] ?? "?") bounds=\(w[kCGWindowBounds as String] ?? "?")")
            }
        case "size":
            if n.count == 2 { body.sizes[.ust] = PanelSize(width: n[0], height: n[1]); if sheet.chrome.isSurfaceOpen { openAbout(animated: false) } }
        case "rect": logRect()
        case "render":
            guard a.count >= 1 else { break }
            let w = n.count >= 1 ? n[0] : AboutView.preferredWidth
            render(to: a[0], width: w, height: n.count >= 2 ? n[1] : about.preferredSize(width: w).height)
        case "film": if a.count >= 1 { film(to: a[0], width: n.first ?? AboutView.preferredWidth) }
        default: log("unknown command \(cmd)")
        }
    }

    /// Keys go to our own window only, through the app as a real key would.
    func key(_ name: String) {
        let codes: [String: (UInt16, String, NSEvent.ModifierFlags)] = [
            "esc": (53, "\u{1b}", []), "tab": (48, "\t", []), "shift-tab": (48, "\t", .shift), "return": (36, "\r", []),
        ]
        guard let k = codes[name], let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: k.2, timestamp: ProcessInfo.processInfo.systemUptime,
                                                         windowNumber: panel.windowNumber, context: nil, characters: k.1, charactersIgnoringModifiers: k.1,
                                                         isARepeat: false, keyCode: k.0) else { return }
        // Esc belongs to the chrome's monitor, which a sent event goes past; the rest goes to the first responder.
        if name == "esc" { log("esc handled: \(sheet.chrome.handleKey(e))") } else { panel.sendEvent(e) }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let demo = Demo()
app.delegate = demo
app.run()
