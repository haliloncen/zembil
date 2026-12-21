// Pictures of the tool marks and of where they show, drawn off screen: no window is ever shown, nothing needs the display.
//
//   tools-demo marks PATH        every mark at 13, 16 and 32 pt, dark and light, at 2x
//   tools-demo tabs PATH         a tab strip with several tools and a renamed tab (dark above, light below)
//   tools-demo topics PATH       five Claude Code tabs named after their sessions, at the usual width and at the narrowest
//   tools-demo island PATH       the island's card, list and ears, and the capsule, with tool marks
//   tools-demo metrics           coverage and solid pixels of every mark at 13 and 16 pt, 1x and 2x
import AppKit
import NotchKit
import PanelKit
import SideChannel
import ToolKit
import ToolMarks

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = CommandLine.arguments.dropFirst()
let command = arguments.first ?? "marks"
let path = arguments.dropFirst().first ?? "/tmp/tools-\(command).png"

func write(_ image: CGImage, to path: String) {
    guard let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return print("cannot write \(path)") }
    CGImageDestinationAddImage(out, image, nil)
    print("wrote \(path): \(CGImageDestinationFinalize(out))")
}

/// A y-down bitmap context of `size` points at 2x.
func canvas(_ size: CGSize, scale: CGFloat = 2) -> CGContext {
    let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.translateBy(x: 0, y: size.height * scale)
    context.scaleBy(x: scale, y: -scale)
    return context
}

func text(_ string: String, at point: CGPoint, size: CGFloat, color: NSColor, in context: CGContext, weight: NSFont.Weight = .regular) {
    let graphics = NSGraphicsContext(cgContext: context, flipped: true)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = graphics
    (string as NSString).draw(at: point, withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color])
    NSGraphicsContext.restoreGraphicsState()
}

func marks(_ path: String) {
    let all = ToolMark.allCases
    let column: CGFloat = 92, rowHeight: CGFloat = 58, top: CGFloat = 34, left: CGFloat = 24
    let size = CGSize(width: left * 2 + column * CGFloat(all.count), height: top + rowHeight * 6 + 20)
    let context = canvas(size)
    for (band, dark) in [false, true].enumerated() {
        let y0 = top + CGFloat(band) * rowHeight * 3
        context.setFillColor(dark ? CGColor(red: 0.09, green: 0.09, blue: 0.1, alpha: 1) : CGColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1))
        context.fill(CGRect(x: 0, y: y0 - 6, width: size.width, height: rowHeight * 3))
        let ink = dark ? CGColor(gray: 0.93, alpha: 1) : CGColor(gray: 0.12, alpha: 1)
        for (i, mark) in all.enumerated() {
            let x = left + CGFloat(i) * column
            for (r, points) in [CGFloat(13), 16, 32].enumerated() {
                let y = y0 + CGFloat(r) * rowHeight * 0.92 + (32 - points) / 2
                ToolMarkImage.draw(mark, in: context, rect: CGRect(x: x + (column - 24 - points) / 2, y: y, width: points, height: points), color: ink)
            }
        }
    }
    for (i, mark) in all.enumerated() {
        let label = mark.rawValue + (mark.isFamily ? " ●" : "")
        text(label, at: CGPoint(x: left + CGFloat(i) * column, y: 8), size: 11, color: .darkGray, in: context, weight: .medium)
    }
    write(context.makeImage()!, to: path)
}

func metrics() {
    for mark in ToolMark.allCases {
        var parts: [String] = []
        for (points, scale) in [(CGFloat(13), CGFloat(1)), (13, 2), (16, 1), (16, 2)] {
            let image = ToolMarkImage.bitmap(mark, points: points, scale: scale)!
            let side = image.width
            var bytes = [UInt8](repeating: 0, count: side * side * 4)
            let context = CGContext(data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            let alpha = stride(from: 3, to: bytes.count, by: 4).map { Double(bytes[$0]) / 255 }
            let coverage = alpha.reduce(0, +) / Double(alpha.count)
            let solid = alpha.filter { $0 > 0.85 }.count, half = alpha.filter { $0 > 0.5 }.count
            parts.append(String(format: "%2.0f@%1.0fx cov %.2f solid %3d half %3d", points, scale, coverage, solid, half))
        }
        print(mark.rawValue.padding(toLength: 10, withPad: " ", startingAt: 0), parts.joined(separator: " | "))
    }
}

/// What a command line reads as, through the same rules the app uses.
func reading(_ line: String, _ activity: ToolActivity? = nil, counts: TestCounts? = nil, title: String? = nil) -> ToolReading {
    var sense = ToolSense()
    sense.handle(.semanticPrompt(.commandStart(commandLine: line)))
    if let title { sense.handle(.title(title)) }
    var r = sense.current!
    if let activity { r.activity = activity }
    r.counts = counts
    return r
}

/// A tab strip in an offscreen window that is never shown; the glass is drawn as a plain plate.
@MainActor
func strip(dark: Bool, items: [TabItem], selected: Int, width: CGFloat) -> CGImage? {
    let height: CGFloat = 64
    let theme = PanelTheme(background: dark ? 0x171717 : 0xFBFBFD, isDark: dark)
    let sheet = SheetView(content: NSView(), theme: theme)
    let window = NSWindow(contentRect: CGRect(x: -40000, y: 0, width: width, height: 300), styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSView(frame: CGRect(x: 0, y: 0, width: width, height: 300))
    host.wantsLayer = true
    window.contentView = host
    host.addSubview(sheet)
    sheet.standStill(in: host.bounds, theme: theme)
    sheet.chrome.apply(dark: dark)
    sheet.chrome.tabStrip.update(items, selected: selected, animated: false)
    host.layoutSubtreeIfNeeded()
    sheet.chrome.tabStrip.update(items, selected: selected, animated: false)
    host.layoutSubtreeIfNeeded()
    print("tab width \(sheet.chrome.tabStrip.debugState["tabWidth"] ?? "-"): \(sheet.chrome.tabStrip.debugState["shown"] ?? "-")")
    host.display()
    CATransaction.flush()
    let scale: CGFloat = 2
    let context = CGContext(data: nil, width: Int(width * scale), height: Int(height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.scaleBy(x: scale, y: scale)
    // The top of the host (y up): the strip's band.
    context.translateBy(x: 0, y: height - host.bounds.height)
    let bg = NSColor(hex: theme.background).cgColor
    context.setFillColor(bg)
    context.fill(CGRect(x: 0, y: host.bounds.height - height, width: width, height: height))
    // Glass does not render off screen (it comes out as a white sheet): its own layers are hidden and a plain plate
    // stands in for each piece, the lens a little brighter.
    func glasses(in view: NSView) -> [NSGlassEffectView] {
        view.subviews.flatMap { ($0 as? NSGlassEffectView).map { [$0] } ?? [] + glasses(in: $0) }
    }
    for glass in glasses(in: host) where !glass.isHidden && glass.alphaValue > 0 {
        let lens = glass.superview is TabStripView
        func holds(_ layer: CALayer, _ inner: CALayer?) -> Bool {
            var l = inner
            while let x = l { if x === layer { return true }; l = x.superlayer }
            return false
        }
        for layer in glass.layer?.sublayers ?? [] where !holds(layer, glass.contentView?.layer) { layer.isHidden = true }
        let plate = CALayer()
        plate.frame = glass.bounds
        plate.cornerRadius = min(glass.cornerRadius, glass.bounds.height / 2)
        plate.cornerCurve = .continuous
        plate.backgroundColor = dark ? CGColor(gray: 1, alpha: lens ? 0.14 : 0.07) : (lens ? CGColor(gray: 1, alpha: 1) : CGColor(gray: 0, alpha: 0.05))
        if lens, !dark {
            plate.borderColor = CGColor(gray: 0, alpha: 0.1)
            plate.borderWidth = 0.5
        }
        glass.layer?.insertSublayer(plate, at: 0)
    }
    host.layer?.render(in: context)
    window.close()
    return context.makeImage()
}

/// A tab as the app names it: an agent by its topic alone, any other tool by its name.
func item(_ id: String, _ r: ToolReading?, _ title: String, _ accessory: TabItem.Accessory = .none) -> TabItem {
    var t = TabItem(r?.topic ?? r?.label ?? title, accessory: accessory, id: id)
    t.agent = r?.topic == nil ? nil : r?.label
    t.tool = r?.mark
    return t
}

/// Pictures of the same width or not, one under the other.
func stack(_ images: [CGImage], to path: String) {
    let width = images.map(\.width).max() ?? 0, height = images.reduce(0) { $0 + $1.height }
    let out = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    var y = height
    for image in images {
        y -= image.height
        out.draw(image, in: CGRect(x: 0, y: y, width: image.width, height: image.height))
    }
    write(out.makeImage()!, to: path)
}

@MainActor
func topics(_ path: String) {
    let titles = ["✳ Fix the login form", "⠂ Tab names from sessions", "✳ Retry failed account switches", "✳ Dark theme contrast", "✳ Flaky parser tests"]
    let items = titles.enumerated().map { i, title in item("\(i)", reading("claude", title: title), "", i == 1 ? .progress(nil) : .none) }
    // Five tabs are 212 points wide in the first and 128 in the second.
    let images = [CGFloat(1320), 795].flatMap { width in [true, false].compactMap { strip(dark: $0, items: items, selected: 0, width: width) } }
    stack(images, to: path)
}

@MainActor
func tabs(_ path: String) {
    // A tab the user renamed: its own name, the automatic one kept for "Restore Automatic Name".
    func renamed(_ tab: TabItem, to name: String) -> TabItem {
        var t = tab
        t.automatic = t.title
        t.title = name
        t.agent = nil
        return t
    }
    let darkItems = [
        item("1", reading("claude --continue", title: "✳ Fix login"), ""),
        item("2", reading("pnpm test"), "", .progress(nil)),
        item("3", reading("docker compose up"), ""),
        item("4", reading("kubectl --context prod-eu logs -f deploy/api"), ""),
        item("5", reading("nvim README.md"), ""),
        renamed(item("6", reading("pnpm dev"), ""), to: "API server"),
    ]
    let lightItems = [
        item("1", reading("gemini"), ""),
        item("2", reading("ssh deploy@build-01"), ""),
        item("3", reading("git rebase -i main"), ""),
        item("4", reading("htop"), ""),
        item("5", reading("opencode", title: "OC | Parser"), ""),
        item("6", nil, "web"),
    ]
    let width: CGFloat = 1320
    guard let a = strip(dark: true, items: darkItems, selected: 0, width: width), let b = strip(dark: false, items: lightItems, selected: 1, width: width) else { return print("no picture") }
    stack([a, b], to: path)
}

@MainActor
func island(_ path: String) {
    func model(_ entries: [(NotchState, String, String, String, ToolReading?, Double?)]) -> NotchModel {
        var m = NotchModel()
        for (state, tab, name, text, r, progress) in entries {
            // As the app does: a result's line does not repeat the command its headline names.
            let line = state == .done || state == .failed ? r?.detail(text) ?? text : text
            m.apply(state: state, tab: tab, name: name, text: line, progress: progress, headline: r.map { $0.sentence }, what: r?.label,
                    started: RunClock.now - 42, mark: r?.mark, status: r?.stateWords)
        }
        return m
    }
    let claude = reading("claude", .working), passed = reading("pnpm test", .done, counts: TestCounts(passed: 214, failed: 0))
    // A permission question by OSC 7501: the island says what the agent waits for.
    var asks = reading("claude", .waiting)
    asks.asks = .permission
    let compose = reading("docker compose up"), failed = reading("cargo test", .failed, counts: TestCounts(passed: 211, failed: 3))
    var pictures: [(String, CGImage)] = []
    func add(_ label: String, _ image: CGImage?) { if let image { pictures.append((label, image)) } }
    add("mini", IslandPicture.render(model([(.busy, "1", "web", "", claude, nil)]), look: .rest, size: CGSize(width: 420, height: 50)))
    add("ask", IslandPicture.render(model([(.waiting, "2", "api", "Bash: pnpm db:migrate --env test", asks, nil)]), look: .card, size: CGSize(width: 520, height: 160)))
    add("done", IslandPicture.render(model([(.done, "3", "web", "pnpm test", passed, nil)]), look: .card, size: CGSize(width: 520, height: 120)))
    add("list", IslandPicture.render(model([(.busy, "1", "web", "", claude, nil), (.busy, "4", "infra", "docker compose up", compose, nil),
                                             (.busy, "5", "web", "pnpm test", reading("pnpm test"), 0.4)]), look: .list, size: CGSize(width: 520, height: 200)))
    add("capsule busy", IslandPicture.render(model([(.busy, "1", "web", "", claude, nil)]), look: .rest, plain: true, size: CGSize(width: 420, height: 40)))
    add("capsule ask", IslandPicture.render(model([(.waiting, "2", "api", "", asks, nil)]), look: .rest, plain: true, size: CGSize(width: 420, height: 40)))
    let topic = "Fix the login form"
    add("capsule busy, topic", IslandPicture.render(model([(.busy, "1", topic, "", claude, nil)]), look: .rest, plain: true, size: CGSize(width: 420, height: 40)))
    add("capsule ask, topic", IslandPicture.render(model([(.waiting, "2", topic, "Claude needs your permission to use Bash", asks, nil)]), look: .rest, plain: true,
                                                   size: CGSize(width: 420, height: 40)))
    add("capsule failed", IslandPicture.render(model([(.failed, "6", "core", "cargo test", failed, nil)]), look: .rest, plain: true, telling: true,
                                     size: CGSize(width: 420, height: 40)))
    add("capsule done", IslandPicture.render(model([(.done, "3", "web", "pnpm test", passed, nil)]), look: .rest, plain: true, telling: true,
                                     size: CGSize(width: 420, height: 40)))
    let gap: CGFloat = 16, width = pictures.map { CGFloat($0.1.width) / 2 }.max() ?? 0
    let height = pictures.reduce(0) { $0 + CGFloat($1.1.height) / 2 + gap + 16 }
    let context = canvas(CGSize(width: width + 32, height: height))
    context.setFillColor(CGColor(red: 0.42, green: 0.47, blue: 0.55, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width + 32, height: height))
    var y: CGFloat = 8
    for (label, image) in pictures {
        text(label, at: CGPoint(x: 16, y: y), size: 10, color: .white, in: context, weight: .semibold)
        y += 16
        let w = CGFloat(image.width) / 2, h = CGFloat(image.height) / 2
        // The bitmaps are y up; the canvas is y down.
        context.saveGState()
        context.translateBy(x: 16 + (width - w) / 2, y: y + h)
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        context.restoreGState()
        y += h + gap
    }
    write(context.makeImage()!, to: path)
}

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
MainActor.assumeIsolated {
    switch command {
    case "marks": marks(path)
    case "metrics": metrics()
    case "tabs": tabs(path)
    case "topics": topics(path)
    case "island": island(path)
    default: print("unknown command \(command)")
    }
}
