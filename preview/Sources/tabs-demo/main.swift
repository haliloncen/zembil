// The tab strip and the glass chrome alone, over a page of terminal text that does nothing.
//
//   tabs-demo [--size 1180x520] [--screen auto|N] [--key]
//
// Driven by `ctl tabs <command> [args]`; points are measured from the sheet's top left corner.
//   show [bare] [key] | hide | quit | state
//   sample open|many|one|N | select N | close N | new | title N TEXT | status N busy:66|busy|wait|fail|done|unread|none | panes N COUNT
//   press X Y | move X Y [MS] | release | click X Y | middle X Y | drag X1 Y1 X2 Y2 [MS] | scroll DX | hover X Y|off | option on|off | key esc|left|right|up|down|return
//   surface open [HEIGHT]|close | pos open|close | list open|close | preset ust|orta|tam | insertion N|off
//   dark on|off | slow FACTOR | reduce on|off | contrast on|off | accept on|off | size W H | focus on|off | plate on|off | split on|off | report on|off
//   scene | hold | real | card: see Load.swift
//   run COMMAND; COMMAND; … with `wait MS` between them
//
// It becomes key only when started with --key and the owner has been away for two minutes, and it sends its test events to
// its own window only.
import AppKit
import PanelKit

setvbuf(stdout, nil, _IOLBF, 0)

func log(_ text: String) { print("[\(String(format: "%.3f", ProcessInfo.processInfo.systemUptime))] \(text)") }

/// A page of text, so that the glass has something to lie over.
final class PageView: NSView {
    var dark = true { didSet { needsDisplay = true } }
    var tab = "" { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) {
        let font = NSFont(name: "FiraCode-Regular", size: 14) ?? .monospacedSystemFont(ofSize: 14, weight: .regular)
        let fg = NSColor(hex: dark ? 0xCACACA : 0x1D1D1F)
        let blue = NSColor(hex: dark ? 0x5DA9F6 : 0x0054BD), green = NSColor(hex: dark ? 0xB1E969 : 0x16702F)
        let red = NSColor(hex: dark ? 0xFF615A : 0xC4001A), yellow = NSColor(hex: dark ? 0xEBD99C : 0x7D5200)
        let lines: [[(String, NSColor)]] = [
            [("* ", fg), ("c41aa02", yellow), (" Merge branch 'yayin-oncesi'", fg)],
            [("| ", red), ("* ", fg), ("77d0b5e", yellow), (" fiyat: kuruş yuvarlaması tam sayıya taşındı", fg)],
            [("| ", red), ("* ", fg), ("19c4f83", yellow), (" arayüz: boş sonuç ekranı ve “şunu mu demek istedin” satırı", fg)],
            [("* ", fg), ("e5a6620", yellow), (" dizin: kayıt ekleme toplu hale getirildi, 40.000 kitapta 3,1 sn → 0,4 sn", fg)],
            [("~/projeler/\(tab) ", blue), ("ana ", NSColor(hex: dark ? 0xE86AFF : 0x9229A6)), ("❯ ", green), ("git diff src/arama/dizin.ts", fg)],
            [("@@ -38,12 +38,14 @@ export class Dizin {", NSColor(hex: dark ? 0x82FFF7 : 0x006A78))],
            [("    ara(sorgu: string, sinir = 20): Sonuc[] {", fg)],
            [("-     const aranan = sorgu.toLowerCase().trim()", red)],
            [("-     const adaylar = this.#kayitlar.get(aranan) ?? []", red)],
            [("+     const aranan = anahtar(sorgu)", green)],
            [("+     const adaylar = this.#kayitlar.get(aranan) ?? this.#yakin(aranan, ESIK)", green)],
            [("      return [...adaylar]", fg)],
            [("        .sort((a, b) => b.puan - a.puan || a.baslik.localeCompare(b.baslik, 'tr'))", fg)],
            [("  }", fg)],
            [("~/projeler/\(tab) ", blue), ("ana ", NSColor(hex: dark ? 0xE86AFF : 0x9229A6)), ("❯ ", green), ("pnpm olcum --karsilastir ana~3", fg)],
            [("  ara            0,41 µs →   0,38 µs   ", fg), ("%7 hızlı", green), ("                 ekle(40.000)    3,1 sn →   412 ms   ", fg), ("7,6 kat hızlı", green)],
            [("  yakin          5,24 µs →   5,31 µs   ", fg), ("%1 yavaş", yellow), ("                 siralama        15,9 µs →  16,3 µs  ", fg), ("%2 yavaş", yellow)],
        ]
        var y: CGFloat = 2, i = 0
        while y < bounds.height {
            let text = NSMutableAttributedString()
            for (s, c) in lines[i % lines.count] { text.append(NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: c])) }
            for (s, c) in lines[(i + 5) % lines.count] where bounds.width > 1000 {
                text.append(NSAttributedString(string: "    " + s, attributes: [.font: font, .foregroundColor: c]))
            }
            text.draw(at: CGPoint(x: 0, y: y))
            y += 20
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

final class DemoPanel: NSPanel {
    /// Only while nobody has touched the Mac for two minutes; see `takeKey`.
    var mayBecomeKey = false
    override var canBecomeKey: Bool { mayBecomeKey }
    override func constrainFrameRect(_ r: NSRect, to _: NSScreen?) -> NSRect { r }
}

/// Stand-in for the settings page.
final class FakeSettings: NSView {
    private let knob = CALayer()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let ink: CGFloat = dark ? 1 : 0
        func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ w: NSFont.Weight, _ a: CGFloat) {
            (s as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: w), .foregroundColor: NSColor(white: ink, alpha: a)])
        }
        text("Görünüm", 16, 17, 13, .semibold, 0.95)
        text("Tema", 16, 60, 12, .semibold, 0.74)
        let swatches: [UInt32] = [0x171717, 0x1C1C1E, 0x2E3440, 0x282828, 0x1A1B26, 0x1E1E2E, 0x191724, 0x282A36, 0xFBFBFD, 0xF6F1E6, 0xFBF1C7, 0xEEF3F7]
        for (i, c) in swatches.enumerated() {
            let r = CGRect(x: 16 + CGFloat(i % 4) * 86, y: 84 + CGFloat(i / 4) * 64, width: 76, height: 50)
            NSColor(hex: c).setFill()
            NSBezierPath(roundedRect: r, xRadius: 9, yRadius: 9).fill()
            NSColor(white: ink, alpha: 0.2).setStroke()
            NSBezierPath(roundedRect: r.insetBy(dx: 0.5, dy: 0.5), xRadius: 9, yRadius: 9).stroke()
        }
        for (i, s) in ["Punto", "Satır aralığı", "Opaklık"].enumerated() {
            let y = 290 + CGFloat(i) * 36
            text(s, 16, y, 13, .regular, 0.95)
            NSColor(white: ink, alpha: 0.2).setFill()
            NSBezierPath(roundedRect: CGRect(x: 130, y: y + 6, width: 170, height: 4), xRadius: 2, yRadius: 2).fill()
            NSColor(hex: 0x0A84FF).setFill()
            NSBezierPath(roundedRect: CGRect(x: 130, y: y + 6, width: 60 + CGFloat(i) * 30, height: 4), xRadius: 2, yRadius: 2).fill()
        }
    }
}

@MainActor
final class Demo: NSObject, NSApplicationDelegate {
    var items: [TabItem] = []
    var selected = 0
    var recent: [String] = []
    var accepts = true
    var dark = true
    var nextID = 100
    let page = PageView()
    let plate = Plate()
    var panel: DemoPanel!
    var sheet: SheetView!
    let host = NSView()
    var pointer = CGPoint.zero
    var queue: [String] = []
    var isRunning = false
    var pressFlags: NSEvent.ModifierFlags = []
    var mayTakeKey = false
    var watch: Timer?
    var load: DemoLoad!

    static var idleSeconds: Double {
        CGEventType(rawValue: ~0).map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) } ?? 0
    }

    /// Glass is bright only in the key window. The panel becomes key when the owner has been away for 120 s, and is gone
    /// the moment they touch anything.
    func takeKey() -> Bool {
        guard mayTakeKey, Self.idleSeconds >= 120 else { log("key refused: idle \(Int(Self.idleSeconds)) s"); return false }
        panel.mayBecomeKey = true
        panel.makeKeyAndOrderFront(nil)
        log("key=\(panel.isKeyWindow) idle=\(Int(Self.idleSeconds)) s")
        watch = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, Self.idleSeconds < 1 else { return }
                log("OWNER IS BACK")
                self.dropKey()
                self.panel.orderOut(nil)
                self.plate.orderOut(nil)
            }
        }
        return true
    }

    func dropKey() {
        watch?.invalidate()
        watch = nil
        panel.mayBecomeKey = false
    }

    func applicationDidFinishLaunching(_: Notification) {
        let args = CommandLine.arguments
        func value(_ name: String) -> String? { args.firstIndex(of: name).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
        let size = (value("--size") ?? "1180x520").split(separator: "x").compactMap { Double($0) }
        panel = DemoPanel(contentRect: CGRect(x: 0, y: 0, width: size[0], height: size[1]), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        mayTakeKey = args.contains("--key")
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .floating
        panel.animationBehavior = .none
        panel.allowsToolTipsWhenApplicationIsInactive = true
        sheet = SheetView(content: page, theme: PanelTheme(background: 0x171717, isDark: true))
        panel.contentView = host
        host.addSubview(sheet)
        place(CGSize(width: size[0], height: size[1]), screen: value("--screen").flatMap { Int($0) })
        wire()
        load = DemoLoad(chrome: sheet.chrome) { [unowned self] id in items.first { $0.id == id }?.title ?? "" }
        sample("open", animated: false)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"),
                                                            object: "tabs", suspensionBehavior: .deliverImmediately)
        log("ready pid=\(getpid())")
    }

    func place(_ size: CGSize, screen: Int?) {
        let m = NSEvent.mouseLocation, all = NSScreen.screens
        let s = screen.flatMap { all.indices.contains($0) ? all[$0] : nil } ?? all.first { !NSMouseInRect(m, $0.frame, false) } ?? all[0]
        let o = CGPoint(x: (s.frame.midX - size.width / 2).rounded(), y: (s.frame.midY - size.height / 2 + 40).rounded())
        panel.setFrame(CGRect(origin: o, size: size), display: false)
        sheet.standStill(in: CGRect(origin: .zero, size: size), theme: theme)
        plate.setFrame(panel.frame.insetBy(dx: -24, dy: -24), display: false)
        plate.paint(dark: dark)
        let r = plate.frame, top = all[0].frame.maxY
        log("RECT \(Int(r.minX)),\(Int(top - r.maxY)),\(Int(r.width)),\(Int(r.height)) scale=\(s.backingScaleFactor) screen=\(s.localizedName)")
    }

    var theme: PanelTheme { PanelTheme(background: dark ? 0x171717 : 0xFBFBFD, isDark: dark) }

    func wire() {
        let chrome = sheet.chrome, strip = chrome.tabStrip
        strip.onSelect = { [unowned self] i in log("onSelect \(i)"); choose(i) }
        strip.onClose = { [unowned self] i in log("onClose \(i)"); close(i) }
        strip.onMove = { [unowned self] from, to in
            log("onMove \(from)→\(to)")
            let id = items[selected].id
            items.insert(items.remove(at: from), at: to)
            selected = items.firstIndex { $0.id == id } ?? 0
            refresh()
        }
        strip.onDragOut = { [unowned self] d in
            switch d.phase {
            case .began:
                log("onDragOut began \(d.tabID) at \(Int(d.windowPoint.x)),\(Int(d.windowPoint.y))")
                // The dragged tab cannot be dropped on itself: show the one that was on screen before it.
                if items[selected].id == d.tabID, let back = recent.reversed().first(where: { $0 != d.tabID && items.map(\.id).contains($0) }) ?? items.first(where: { $0.id != d.tabID })?.id {
                    returnTo = d.tabID
                    selected = items.firstIndex { $0.id == back } ?? 0
                    refresh()
                }
            case .moved: moves += 1
            case .ended:
                log("onDragOut ended after \(moves) moves, accept=\(accepts)")
                moves = 0
                if accepts, let i = items.firstIndex(where: { $0.id == d.tabID }) {
                    let target = items[selected].id
                    items.remove(at: i)
                    selected = items.firstIndex { $0.id == target } ?? 0
                    items[selected].paneCount += 1
                    refresh()
                    strip.completeDragOut(accepted: true)
                } else {
                    strip.completeDragOut(accepted: false)
                    restore()
                }
                returnTo = nil
            case .cancelled:
                log("onDragOut cancelled \(d.tabID)")
                restore()
            }
        }
        chrome.onNewTab = { [unowned self] in log("onNewTab"); newTab() }
        chrome.onSplit = { [unowned self] r in log("onSplit \(r)"); items[selected].paneCount += 1; refresh() }
        chrome.onSettings = { [unowned self] _ in log("onSettings"); openSettings(height: 504) }
        chrome.onSurfaceDismissed = { log("onSurfaceDismissed") }
        chrome.onPreset = { [unowned self] p in log("onPreset \(p.rawValue)"); sheet.chrome.preset = p }
    }
    var returnTo: String?
    var moves = 0

    func restore() {
        guard let id = returnTo, let i = items.firstIndex(where: { $0.id == id }) else { return }
        returnTo = nil
        selected = i
        refresh()
    }

    func openSettings(height: CGFloat) {
        sheet.chrome.presentSurface(FakeSettings(frame: .zero), size: CGSize(width: 372, height: height), animated: true)
    }

    func refresh(animated: Bool = true) {
        page.tab = items.indices.contains(selected) ? items[selected].title : ""
        sheet.chrome.tabStrip.update(items, selected: selected, animated: animated)
    }

    func choose(_ i: Int) {
        guard items.indices.contains(i) else { return }
        selected = i
        recent.append(items[i].id)
        if items[i].accessory == .unread { items[i].accessory = .none }
        refresh()
    }

    func close(_ i: Int) {
        guard items.indices.contains(i), items.count > 1 else { return }
        items.remove(at: i)
        if i < selected || selected == items.count { selected = max(0, selected - 1) }
        refresh()
    }

    func newTab() {
        nextID += 1
        items.insert(TabItem("katalog", id: "t\(nextID)"), at: selected + 1)
        choose(selected + 1)
    }

    func sample(_ name: String, animated: Bool = true) {
        let many: [TabItem] = [
            TabItem("katalog", id: "a"), TabItem("pnpm test", accessory: .progress(0.66), id: "b"), TabItem("pnpm build", accessory: .progress(nil), id: "c", detail: "25 sn"),
            TabItem("pnpm dev", accessory: .unread, id: "d"), TabItem("ajan · para-birimi", accessory: .waiting("bekliyor"), id: "e"), TabItem("isci.log", id: "f"),
            TabItem("önizleme", id: "g", paneCount: 3), TabItem("dizin.sqlite", id: "h"), TabItem("ajan · belgeler", accessory: .progress(nil), id: "i", detail: "5 dk 44 sn"), TabItem("biome", id: "j"),
            TabItem("ölçüm", id: "k"), TabItem("notlar", id: "l"), TabItem("yedek.sh", accessory: .failed, id: "m"), TabItem("~", id: "n"),
        ]
        switch name {
        case "many": items = many; selected = 10
        case "one": items = [many[0]]; selected = 0
        case "open":
            items = [many[0], many[1], many[3], many[4], many[5]]
            selected = 0
        default:
            let n = max(1, Int(name) ?? 5)
            items = (0..<n).map { i in var t = many[i % many.count]; t.id = "s\(i)"; return t }
            selected = 0
        }
        recent = [items[selected].id]
        refresh(animated: animated)
    }

    // MARK: commands

    @objc func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        if cmd == "run" {
            queue += arg.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
            if !isRunning { isRunning = true; Task { await drain() } }
        } else {
            Task { await perform(cmd, arg.split(separator: " ").map(String.init)) }
        }
    }

    func drain() async {
        while !queue.isEmpty {
            let words = queue.removeFirst().split(separator: " ").map(String.init)
            if let first = words.first { await perform(first, Array(words.dropFirst())) }
        }
        isRunning = false
        log("run finished")
    }

    func window(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: sheet.bounds.height - y) }

    func send(_ type: NSEvent.EventType, _ p: CGPoint) {
        pointer = p
        guard let e = NSEvent.mouseEvent(with: type, location: p, modifierFlags: pressFlags, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: panel.windowNumber,
                                         context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1) else { return }
        NSApp.sendEvent(e)
    }

    func glide(to p: CGPoint, ms: Double) async {
        let from = pointer, start = ProcessInfo.processInfo.systemUptime
        while true {
            let t = min(1, (ProcessInfo.processInfo.systemUptime - start) * 1000 / max(1, ms)), e = t * t * (3 - 2 * t)
            send(.leftMouseDragged, CGPoint(x: from.x + (p.x - from.x) * e, y: from.y + (p.y - from.y) * e))
            if t >= 1 { break }
            try? await Task.sleep(for: .milliseconds(8))
        }
    }

    func perform(_ cmd: String, _ a: [String]) async {
        let n = a.compactMap { Double($0) }, chrome = sheet.chrome, first = a.first ?? ""
        let index = (Int(first) ?? 0)
        switch cmd {
        case "show":
            if first != "bare" { plate.orderFrontRegardless() }
            if a.last != "key" || !takeKey() { panel.orderFrontRegardless() }
            log("shown key=\(panel.isKeyWindow)")
        case "hide": dropKey(); panel.orderOut(nil); plate.orderOut(nil); log("hidden")
        case "quit": load.stop(); NSApp.terminate(nil)
        case "scene": if items.indices.contains(index), a.count > 1 { load.set(items[index].id, a[1]) }
        case "hold": load.holds = first != "off"
        case "real": if first == "off" { load.stop() } else if items.indices.contains(index) { load.measure(items[index].id, a.count > 1 ? a.dropFirst().joined(separator: " ") : "while :; do :; done") }
        case "card": if first == "off" { chrome.closeResources() } else if items.indices.contains(index) { chrome.showResources(of: items[index].id) }
        case "state":
            let d = (try? JSONSerialization.data(withJSONObject: chrome.debugState, options: [.sortedKeys])) ?? Data()
            log("state key=\(panel.isKeyWindow) \(String(decoding: d, as: UTF8.self))")
        case "wait": try? await Task.sleep(for: .milliseconds(Int(n.first ?? 100)))
        case "mark": log("MARK \(a.joined(separator: " "))")
        case "sample": sample(first)
        case "select": choose(index)
        case "close": close(index)
        case "new": newTab()
        case "title": if items.indices.contains(index) { items[index].title = a.dropFirst().joined(separator: " "); refresh() }
        case "panes": if items.indices.contains(index) { items[index].paneCount = Int(n.last ?? 1); refresh() }
        case "status":
            guard items.indices.contains(index), a.count > 1 else { return }
            let s = a[1]
            items[index].accessory = switch s {
            case "busy": .progress(nil)
            case "wait": .waiting("bekliyor")
            case "fail": .failed
            case "done": .done
            case "unread": .unread
            case _ where s.hasPrefix("busy:"): .progress((Double(s.dropFirst(5)) ?? 0) / 100)
            default: .none
            }
            refresh()
        case "press": if n.count >= 2 { chrome.simulateHover(atWindowPoint: window(n[0], n[1])); send(.leftMouseDown, window(n[0], n[1])) }
        case "move": if n.count >= 2 { await glide(to: window(n[0], n[1]), ms: n.count > 2 ? n[2] : 1) }
        case "release": send(.leftMouseUp, pointer)
        case "click": if n.count >= 2 {
            let p = window(n[0], n[1])
            chrome.simulateHover(atWindowPoint: p, option: pressFlags.contains(.option))
            send(.leftMouseDown, p)
            try? await Task.sleep(for: .milliseconds(60))
            send(.leftMouseUp, p)
        }
        case "middle": if n.count >= 2, let cg = CGEvent(mouseEventSource: nil, mouseType: .otherMouseUp, mouseCursorPosition: .zero, mouseButton: .center), let e = NSEvent(cgEvent: cg) {
            log("middle button event: number \(e.buttonNumber), not delivered (it would need a screen point)")
        }
        case "drag": if n.count >= 4 {
            chrome.simulateHover(atWindowPoint: window(n[0], n[1]))
            send(.leftMouseDown, window(n[0], n[1]))
            try? await Task.sleep(for: .milliseconds(40))
            await glide(to: window(n[2], n[3]), ms: n.count > 4 ? n[4] : 300)
            send(.leftMouseUp, pointer)
        }
        case "hover": chrome.simulateHover(atWindowPoint: n.count >= 2 ? window(n[0], n[1]) : nil, option: pressFlags.contains(.option))
        case "scroll":
            if let cg = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: 0, wheel2: Int32(n.first ?? 0), wheel3: 0), let e = NSEvent(cgEvent: cg) { chrome.tabStrip.scrollWheel(with: e) }
        case "option":
            pressFlags = first == "on" ? .option : []
            if let e = NSEvent.keyEvent(with: .flagsChanged, location: .zero, modifierFlags: pressFlags, timestamp: 0, windowNumber: panel.windowNumber, context: nil,
                                        characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 58) { NSApp.sendEvent(e) }
        case "key":
            let codes: [String: (UInt16, String)] = ["esc": (53, "\u{1B}"), "left": (123, ""), "right": (124, ""), "down": (125, ""), "up": (126, ""), "return": (36, "\r")]
            if let k = codes[first], let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: panel.windowNumber,
                                                             context: nil, characters: k.1, charactersIgnoringModifiers: k.1, isARepeat: false, keyCode: k.0) { NSApp.sendEvent(e) }
        case "surface": if first == "open" { openSettings(height: n.first ?? 504) } else { chrome.dismissSurface(animated: true) }
        case "pos": chrome.setPositionMenu(open: first == "open")
        case "list": chrome.setTabList(open: first == "open")
        case "preset": PanelPreset(rawValue: first).map { chrome.preset = $0 }
        case "insertion": chrome.tabStrip.showInsertion(at: Int(first))
        case "dark":
            dark = first != "off"
            page.dark = dark
            chrome.apply(dark: dark)
            panel.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            sheet.standStill(in: sheet.frame, theme: theme)
            plate.paint(dark: dark)
        case "slow": ChromeMotion.timeScale = n.first ?? 1
        case "reduce": ChromeMotion.reducedOverride = first == "on"
        case "contrast": ChromeMotion.contrastOverride = first == "on"; chrome.refreshStyle()
        case "accept": accepts = first != "off"
        case "focus": chrome.simulateFocus(first != "off"); log("first responder: \(panel.makeFirstResponder(first == "off" ? nil : chrome.tabStrip))")
        case "plate": if first == "off" { plate.orderOut(nil) } else { plate.order(.below, relativeTo: panel.windowNumber) }
        case "split": if first == "off" { chrome.onSplit = nil } else { wire() }
        case "report": ChromeMotion.report = first == "off" ? nil : { log($0) }
        case "size": if n.count >= 2 { place(CGSize(width: n[0], height: n[1]), screen: nil) }
        default: log("unknown command \(cmd)")
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let demo = Demo()
app.delegate = demo
app.run()
