// The smart card alone: a fake terminal with Claude-like output, and the card and the ⌘Y list over it.
//
//   smart-demo [--files DIR] [--theme dark|light] [--size WxH] [--big]
//
// Driven by `ctl smart <command> [args]`; points are in the panel, from its top left corner.
//   state | quit | show | hide
//   cmd N              ⌘-click on mention N (1-based), as SmartKit would: opens the card or switches it
//   click X Y [cmd]    a click at a point (plain: outside the card it closes the card and is swallowed)
//   dbl X Y            a double click
//   key NAME           space esc return up down pgdn tab a..z, cmd-w cmd-s cmd-z cmd-shift-z cmd-f cmd-o cmd-y cmd-c
//   type TEXT          keys, one per character
//   list               the ⌘Y list
//   press NAME         a card button: edit save editor preview finder browser close wrap reload discard cancel view source play mute
//   claude LINE TEXT   rewrites src/arama/dizin.ts as Claude Code does (temporary file, rename), line LINE becomes TEXT
//   theme dark|light | reduce on|off | contrast on|off | transparency on|off
//   render OUT.png     the panel, card and list as a picture, made without a screen (stand-ins for glass and Quick Look)
//   events on|off      each command ends as an event does, closing its undo group (default on)
//   measure            open times: 1 MB, 10 MB, 50 MB (part), a big picture; three runs each
//
// Nothing is opened: actions are written to the log. The window is never shown unless `show` (under the screen lock).
import AppKit
import PanelKit
import SmartCardKit
import SmartKit

setvbuf(stdout, nil, _IOLBF, 0)

func log(_ text: String) { print("[\(String(format: "%.3f", ProcessInfo.processInfo.systemUptime))] \(text)") }

/// What lies behind the panel: a desktop of our own, so pictures show nothing of the owner's.
final class Stage: NSView {
    var dark = true { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) {
        let wall = NSGradient(colors: (dark ? [0x2B4A66, 0x1C2B3A, 0x6B4A48, 0x20242C] : [0x8CBCE4, 0xDCE8EE, 0xF0D9C0, 0x9AB7C4]).map { NSColor(hex: $0) })
        wall?.draw(in: bounds, angle: -35)
    }
}

/// The panel's sheet: the theme's colour with design B's radius; the card's host.
final class Sheet: NSView {
    var color: UInt32 = 0x171717 { didSet { layer?.backgroundColor = NSColor(hex: color, alpha: 0.96).cgColor } }
    override var isFlipped: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 26
        layer?.cornerCurve = .continuous
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor(hex: color, alpha: 0.96).cgColor
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
}

@MainActor
final class Demo: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let stage = Stage()
    let sheet = Sheet()
    var terminal: FakeTerminal!
    let presenter = SmartCardPresenter()
    var files = FileManager.default.temporaryDirectory.appendingPathComponent("smart-demo/files", isDirectory: true)
    var size = CGSize(width: 1240, height: 700)
    let margin: CGFloat = 40
    var dark = true

    static let darkTerminal = FakeTerminal.Theme(background: 0x171717, foreground: 0xCACACA, ansi: CardTheme.wombat.ansi, dark: true)
    static let lightTerminal = FakeTerminal.Theme(background: 0xFBFBFD, foreground: 0x1D1D1F, ansi: CardTheme.gun.ansi, dark: false)

    func applicationDidFinishLaunching(_: Notification) {
        let args = CommandLine.arguments
        func value(_ name: String) -> String? { args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
        if let f = value("--files") { files = URL(fileURLWithPath: f) }
        if let s = value("--size")?.split(separator: "x").compactMap({ Double($0) }), s.count == 2 { size = CGSize(width: s[0], height: s[1]) }
        dark = value("--theme") != "light"
        do {
            try Samples.write(into: files)
            let log = files.appendingPathComponent("logs/sunucu.log")
            if args.contains("--big") || !FileManager.default.fileExists(atPath: log.path) {
                try FileManager.default.createDirectory(at: log.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Samples.log(megabytes: args.contains("--big") ? 50 : 14, to: log)
            }
            try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-4000)], ofItemAtPath: log.path)
        } catch { print("samples: \(error)") }

        let full = CGRect(x: 0, y: 0, width: size.width + 2 * margin, height: size.height + 2 * margin)
        window = NSWindow(contentRect: full, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.level = .floating
        stage.frame = full
        stage.wantsLayer = true
        window.contentView = stage
        sheet.frame = CGRect(x: margin, y: margin, width: size.width, height: size.height)
        stage.addSubview(sheet)
        terminal = FakeTerminal(theme: Self.darkTerminal, root: files)
        terminal.frame = sheet.bounds
        terminal.autoresizingMask = [.width, .height]
        sheet.addSubview(terminal)
        window.makeFirstResponder(terminal)

        presenter.paneView = { [unowned self] _ in terminal }
        presenter.listHost = { [unowned self] in sheet }
        presenter.onAction = { action, t in log("ACTION \(action.rawValue) \(t.url.isFileURL ? t.url.path : t.url.absoluteString) line=\(t.line.map(String.init) ?? "-") col=\(t.column.map(String.init) ?? "-")") }
        presenter.onSelect = { [unowned self] t in terminal.marked = t.flatMap { t in terminal.mentions.firstIndex { $0.target.url == t.url } } }
        presenter.onClosed = { [unowned self] in terminal.marked = nil; log("closed: card and list") }
        presenter.onReady = { kind, ms in log("READY \(kind) \(String(format: "%.1f", ms)) ms") }
        presenter.log = { log($0) }
        applyTheme()
        terminal.layoutSubtreeIfNeeded()
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"),
                                                            object: "smart", suspensionBehavior: .deliverImmediately)
        log("ready pid=\(getpid()) files=\(files.path) mentions=\(terminal.mentions.count)")
        for (i, m) in terminal.mentions.enumerated() { log("mention \(i + 1): \(m.text) at \(m.rect.integral)") }
    }

    func applyTheme() {
        presenter.theme = dark ? .wombat : .gun
        terminal.theme = dark ? Self.darkTerminal : Self.lightTerminal
        sheet.color = dark ? 0x171717 : 0xFBFBFD
        stage.dark = dark
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    }

    /// A point in the sheet, given from its top left, in window coordinates.
    func windowPoint(_ x: Double, _ y: Double) -> CGPoint { sheet.convert(CGPoint(x: x, y: y), to: nil) }

    func mouse(_ type: NSEvent.EventType, at p: CGPoint, clicks: Int = 1, flags: NSEvent.ModifierFlags = []) -> NSEvent? {
        NSEvent.mouseEvent(with: type, location: p, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                           windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: type == .leftMouseUp ? 0 : 1)
    }

    /// As the app would: the presenter's monitor first, then the window.
    func send(_ e: NSEvent?) {
        guard let e else { return }
        if e.type == .keyDown ? presenter.handle(key: e) : presenter.handle(mouse: e) { return }
        window.sendEvent(e)
    }

    func click(_ x: Double, _ y: Double, clicks: Int = 1, command: Bool = false) {
        let p = windowPoint(x, y)
        let flags: NSEvent.ModifierFlags = command ? .command : []
        if command, let i = terminal.mention(at: CGPoint(x: x, y: y)) {
            // SmartKit's part: a ⌘-click on a verified target is ours, whole.
            cmd(i + 1)
            return
        }
        for n in 1 ... clicks {
            send(mouse(.leftMouseDown, at: p, clicks: n, flags: flags))
            send(mouse(.leftMouseUp, at: p, clicks: n, flags: flags))
        }
    }

    /// ⌘-click on mention `n`, as SmartKit does it: links open at once, everything else gets the card.
    func cmd(_ n: Int) {
        guard terminal.mentions.indices.contains(n - 1) else { return log("no mention \(n)") }
        var m = terminal.mentions[n - 1]
        terminal.marked = n - 1
        if m.target.isWeb { return log("ACTION openInBrowser \(m.target.url.absoluteString) (SmartKit opens links itself; no card)") }
        let rect = terminal.convert(m.rect, to: sheet)
        m.target.screenRect = window.convertToScreen(sheet.convert(rect, to: nil))
        if presenter.isCardOpen { presenter.switchTo(target: m.target) } else { presenter.show(target: m.target, from: rect, in: sheet, keysToCard: false) }
    }

    func key(_ name: String) {
        var parts = name.lowercased().split(separator: "-").map(String.init)
        let base = parts.removeLast()
        var flags: NSEvent.ModifierFlags = []
        if parts.contains("cmd") { flags.insert(.command) }
        if parts.contains("shift") { flags.insert(.shift) }
        if parts.contains("ctrl") { flags.insert(.control) }
        if parts.contains("opt") { flags.insert(.option) }
        let named: [String: (UInt16, String)] = [
            "space": (49, " "), "esc": (53, "\u{1b}"), "return": (36, "\r"), "up": (126, "\u{F700}"), "down": (125, "\u{F701}"),
            "pgdn": (121, "\u{F72D}"), "pgup": (116, "\u{F72C}"), "tab": (48, "\t"), "delete": (51, "\u{7f}"), "left": (123, "\u{F702}"), "right": (124, "\u{F703}"),
        ]
        let letters: [String: UInt16] = ["a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15,
                                         "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46]
        let (code, chars): (UInt16, String) = named[base] ?? (letters[base] ?? 0, base)
        if flags == .command, base == "y" {
            // SmartKit's ⌘Y: the list of what is on screen.
            presenter.showList(targets: terminal.mentions.map(\.target))
            return
        }
        let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                 context: nil, characters: chars, charactersIgnoringModifiers: chars, isARepeat: false, keyCode: code)
        send(e)
    }

    func type(_ text: String) {
        for ch in text {
            let s = String(ch)
            let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                                     context: nil, characters: s, charactersIgnoringModifiers: s, isARepeat: false, keyCode: s == " " ? 49 : 0)
            send(e)
        }
    }

    /// Writes the file as Claude Code does: a new file next to it, then a rename over it.
    func claude(line: Int, text: String) {
        let u = files.appendingPathComponent("src/arama/dizin.ts")
        guard var lines = try? String(contentsOf: u, encoding: .utf8).components(separatedBy: "\n"), lines.indices.contains(line - 1) else { return }
        lines[line - 1] = text
        let tmp = u.deletingLastPathComponent().appendingPathComponent(".dizin.ts.claude")
        do {
            try Data(lines.joined(separator: "\n").utf8).write(to: tmp)
            _ = rename(tmp.path, u.path)
            log("claude wrote line \(line)")
        } catch { log("claude: \(error)") }
    }

    // MARK: pictures

    func render(to path: String) {
        presenter.stillGlass = true
        stage.layoutSubtreeIfNeeded()
        // Let the code view lay out and colour what it shows.
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        stage.layoutSubtreeIfNeeded()
        stage.display()
        let scale: CGFloat = 2, full = stage.bounds
        guard let ctx = CGContext(data: nil, width: Int(full.width * scale), height: Int(full.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let layer = stage.layer else { return }
        ctx.translateBy(x: 0, y: full.height * scale)
        ctx.scaleBy(x: scale, y: -scale)
        CATransaction.flush()
        layer.render(in: ctx)
        guard let image = ctx.makeImage(), let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(out, image, nil)
        log("wrote \(path): \(CGImageDestinationFinalize(out))")
    }

    // MARK: measuring

    func measure() async {
        let dir = files.appendingPathComponent("olcum")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let one = dir.appendingPathComponent("bir.ts"), ten = dir.appendingPathComponent("on.ts"), fifty = dir.appendingPathComponent("elli.log")
        let picture = dir.appendingPathComponent("buyuk.png")
        do {
            if !FileManager.default.fileExists(atPath: one.path) { try Samples.code(megabytes: 1, to: one) }
            if !FileManager.default.fileExists(atPath: ten.path) { try Samples.code(megabytes: 10, to: ten) }
            if !FileManager.default.fileExists(atPath: fifty.path) { try Samples.log(megabytes: 50, to: fifty) }
            if !FileManager.default.fileExists(atPath: picture.path) { try Samples.picture(width: 6000, height: 4000).write(to: picture) }
        } catch { return log("measure: \(error)") }
        let rect = CGRect(x: 40, y: 200, width: 120, height: 20)
        for (name, url, line) in [("1 MB", one, 20000), ("10 MB", ten, 200_000), ("50 MB tail", fifty, nil), ("50 MB :L", fifty, 300_000), ("picture", picture, nil)] as [(String, URL, Int?)] {
            var times: [Double] = []
            for _ in 0 ..< 3 {
                let t0 = CACurrentMediaTime()
                let got: Double = await withCheckedContinuation { c in
                    var done = false
                    presenter.onReady = { _, ms in if !done { done = true; c.resume(returning: ms) } }
                    presenter.show(target: SmartTarget(url: url, line: line, sourcePaneID: "pane-1"), from: rect, in: sheet, keysToCard: false)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 20) { if !done { done = true; c.resume(returning: -1) } }
                }
                // Main thread blocked inside show(): what the terminal would feel.
                let blocked = presenter.lastShowMs
                _ = t0
                times.append(got)
                log("measure \(name): ready \(String(format: "%.1f", got)) ms, main thread busy in show \(String(format: "%.1f", blocked)) ms, in the load \(String(format: "%.1f", presenter.lastLoadMs)) ms")
                presenter.discardAndClose()
                try? await Task.sleep(for: .milliseconds(300))
            }
            let sorted = times.sorted()
            log("MEASURE \(name): median \(String(format: "%.1f", sorted[sorted.count / 2])) ms (\(times.map { String(format: "%.1f", $0) }.joined(separator: ", ")))")
        }
        if let bytes = try? Data(contentsOf: picture) {
            let t = CACurrentMediaTime()
            let image = NSImage(data: bytes)
            let rep = image?.representations.first
            let ms = (CACurrentMediaTime() - t) * 1000
            log("MEASURE picture decode header: \(String(format: "%.1f", ms)) ms, \(rep?.pixelsWide ?? 0)×\(rep?.pixelsHigh ?? 0), \(bytes.count) bytes (Quick Look draws it in its own process)")
        }
        presenter.onReady = { kind, ms in log("READY \(kind) \(String(format: "%.1f", ms)) ms") }
    }

    // MARK: control

    @objc func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        log("ctl: \(cmd) \(arg)")
        let a = arg.split(separator: " ").map(String.init), n = a.compactMap { Double($0) }
        switch cmd {
        case "quit": NSApp.terminate(nil)
        case "state": log("state\n" + presenter.describe + "\nterminal received=\(terminal.received) typed=\(terminal.typed)")
        case "show":
            let screen = NSScreen.screens.first { !NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.screens[0]
            window.setFrameOrigin(CGPoint(x: screen.frame.minX + 40, y: screen.frame.maxY - window.frame.height - 60))
            window.orderFrontRegardless()
        case "hide": window.orderOut(nil)
        case "cmd": self.cmd(Int(n.first ?? 1))
        case "click": if n.count >= 2 { click(n[0], n[1], command: a.contains("cmd")) }
        case "dbl": if n.count >= 2 { click(n[0], n[1], clicks: 2) }
        case "key": a.forEach(key)
        case "type": type(arg)
        case "list": presenter.showList(targets: terminal.mentions.map(\.target))
        case "press": log("press \(arg): \(presenter.press(arg))")
        case "claude": if a.count >= 2, let l = Int(a[0]) { claude(line: l, text: a.dropFirst().joined(separator: " ")) }
        case "theme": dark = a.first != "light"; applyTheme()
        case "reduce": CardAccessibility.reduceMotionOverride = a.first == "on"
        case "contrast": CardAccessibility.increaseContrastOverride = a.first == "on"; refreshStyle()
        case "transparency": CardAccessibility.reduceTransparencyOverride = a.first == "on"; refreshStyle()
        case "render": if let p = a.first { render(to: p) }
        case "still": presenter.stillGlass = a.first != "off"
        case "measure": Task { await measure() }
        case "events": endEvents = a.first != "off"
        default: log("unknown command \(cmd)")
        }
        if endEvents { endOfEvent() }
    }

    /// AppKit closes the undo group of an event once the event is done. A ctl command is not an event, so without this
    /// everything typed and pressed would share one group; each command ends with an empty event of the app's own, as a
    /// key press or a click does. (`events off` leaves it out.)
    var endEvents = true
    func endOfEvent() {
        guard let e = NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                         windowNumber: 0, context: nil, subtype: 0, data1: 0, data2: 0) else { return }
        NSApp.postEvent(e, atStart: false)
    }

    func refreshStyle() { presenter.refreshStyle() }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let demo = Demo()
app.delegate = demo
app.run()
