// M0 notch spike (Q6). Accessory app, never activates, never registers a hot key.
// Driven through the ctl channel: `ctl notch <cmd> [arg]` (distributed notification "works.halil.terminal.ctl",
// object "notch"). Every command is logged to stdout.
//
// Commands
//   show | hide | toggle | quit             hide = draw nothing (same as "panel open")
//   state <idle|busy|done|failed|waiting> [pct] [tab=<id>] [name=<n>] [text=<rest of line>]
//   clear [tab] | hover on|off | click | answer yes|no
//   display auto|notch|plain|<i>|plain<i>   statusitem auto|always|off
//   level <n>|mainMenu+1|mainMenu+3|statusBar
//   toast <sec> | key <label> | idlealpha <a> | spinner full|capped [fps]|stepped [n]|ticked [per-s]|still | panel open|closed
//   geometry | menubar | hittest | front | morph | info | rebuild | simulate wake|screens
//   selftest click|yes|no                   real HID click on the island (screen lock first), cursor restored
import AppKit
import NotchIsland

setvbuf(stdout, nil, _IOLBF, 0)

func log(_ s: String) {
    let f = DateFormatter()
    f.dateFormat = "HH:mm:ss.SSS"
    print("[\(f.string(from: Date()))] \(s)")
}

func r(_ rect: CGRect) -> String {
    "x \(fmt(rect.minX)) y \(fmt(rect.minY)) w \(fmt(rect.width)) h \(fmt(rect.height))"
}

func fmt(_ v: CGFloat) -> String {
    v == v.rounded() ? String(Int(v)) : String(format: "%.1f", Double(v))
}

@MainActor
final class Spike: NSObject {
    let island = NotchIsland()
    private var hidden = false
    private var lastEvent = ""

    override init() {
        super.init()
        island.onEvent = { [weak self] e in
            self?.lastEvent = e.line
            log("event: \(e.line)")
        }
        island.onLog = { log($0) }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(onCtl(_:)), name: Notification.Name("works.halil.terminal.ctl"),
            object: "notch", suspensionBehavior: .deliverImmediately)
        geometry()
    }

    @objc func onCtl(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? ""
        let arg = note.userInfo?["arg"] as? String ?? ""
        log("ctl: \(cmd) \(arg)")
        handle(cmd, arg)
    }

    func handle(_ cmd: String, _ arg: String) {
        let words = arg.split(separator: " ").map(String.init)
        switch cmd {
        case "quit":
            island.invalidate()
            NSApp.terminate(nil)
        case "show":
            hidden = false; island.isPanelOpen = false
        case "hide":
            hidden = true; island.isPanelOpen = true
        case "toggle":
            hidden.toggle(); island.isPanelOpen = hidden
        case "panel":
            island.isPanelOpen = words.first == "open"
        case "state":
            state(arg)
        case "clear":
            if let t = words.first { island.clear(tab: t) } else { island.clearAll() }
        case "hover":
            island.setHoverForTesting(words.first != "off")
        case "click":
            island.clickForTesting()
        case "answer":
            let yes = words.first != "no"
            if !island.pressForTesting(yes: yes) { log("answer: no card button on screen") }
        case "display":
            let a = words.first ?? "auto"
            switch a {
            case "auto": island.displayPolicy = .auto
            case "notch": island.displayPolicy = .notchOnly
            case "plain": island.displayPolicy = .plainEverywhere
            default:
                if a.hasPrefix("plain"), let i = Int(a.dropFirst(5)) { island.displayPolicy = .screenPlain(i) }
                else if let i = Int(a) { island.displayPolicy = .screen(i) }
                else { log("display: unknown \(a)") }
            }
            info()
        case "statusitem":
            island.statusItemPolicy = StatusItemPolicy(rawValue: words.first ?? "auto") ?? .auto
            let s = island.statusItemInfo
            log("statusitem visible \(s.visible) frame \(s.frame.map(r) ?? "-")")
        case "level":
            let a = words.first ?? ""
            let v: Int
            switch a {
            case "mainMenu+1": v = NSWindow.Level.mainMenu.rawValue + 1
            case "mainMenu+3": v = NSWindow.Level.mainMenu.rawValue + 3
            case "statusBar": v = NSWindow.Level.statusBar.rawValue
            case "popUpMenu": v = NSWindow.Level.popUpMenu.rawValue
            default: v = Int(a) ?? island.level.rawValue
            }
            island.level = NSWindow.Level(rawValue: v)
            for p in island.presenterInfo {
                log("level set \(v): screen \(p.screenIndex) window \(p.windowNumber) CG layer \(MenuBarProbe.layer(ofWindow: p.windowNumber).map(String.init) ?? "-")")
            }
        case "toast":
            island.cardSeconds = Double(words.first ?? "5") ?? 5
        case "key":
            island.keyLabel = words.first ?? "F2"
        case "spinner":
            switch words.first ?? "stepped" {
            case "full": island.spinner = .full
            case "still": island.spinner = .still
            case "ticked": island.spinner = .ticked(steps: 12, perSecond: Double(words.dropFirst().first ?? "4") ?? 4)
            case let w where w.hasPrefix("capped"): island.spinner = .capped(fps: Float(words.dropFirst().first ?? "15") ?? 15)
            default: island.spinner = .stepped(steps: Int(words.dropFirst().first ?? "12") ?? 12)
            }
            log("spinner \(island.spinner)")
        case "idlealpha":
            island.idleAlpha = CGFloat(Double(words.first ?? "0.01") ?? 0.01)
        case "geometry": geometry()
        case "menubar": menubar()
        case "hittest": hittest()
        case "front": front()
        case "morph":
            if let m = island.morph() {
                log("morph kind \(m.kind.rawValue) frame \(r(m.frame)) bottomRadius \(m.bottomRadius) topFillet \(m.topFillet) notch \(m.notchRect.map(r) ?? "-")")
            } else { log("morph: none") }
        case "info": info()
        case "rebuild": island.rebuild(reason: "ctl")
        case "simulate":
            if words.first == "wake" {
                NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.didWakeNotification, object: NSWorkspace.shared)
            } else {
                NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: NSApp)
            }
        case "selftest":
            selftest(words.first ?? "click")
        default:
            log("unknown command \(cmd)")
        }
    }

    // MARK: state parsing

    func state(_ arg: String) {
        var rest = Substring(arg)
        func next() -> Substring? {
            rest = rest.drop { $0 == " " }
            guard !rest.isEmpty else { return nil }
            if rest.hasPrefix("text=") { let t = rest.dropFirst(5); rest = ""; return "text=" + t }
            let w = rest.prefix { $0 != " " }
            rest = rest.dropFirst(w.count)
            return w
        }
        guard let first = next(), let st = NotchState(rawValue: String(first)) else {
            log("state: expected idle|busy|done|failed|waiting")
            return
        }
        var tab = "1", name: String?, text: String?, progress: Double?
        while let w = next() {
            if w.hasPrefix("tab=") { tab = String(w.dropFirst(4)) }
            else if w.hasPrefix("name=") {
                var parts = [String(w.dropFirst(5))]
                while let peeked = rest.drop(while: { $0 == " " }).split(separator: " ").first, !peeked.contains("="), let word = next() { parts.append(String(word)) }
                name = parts.joined(separator: " ")
            }
            else if w.hasPrefix("text=") { text = String(w.dropFirst(5)) }
            else if let p = Double(w) { progress = p > 1 ? p / 100 : p }
        }
        // Design B sample texts when none are given.
        switch st {
        case .busy: name = name ?? "pnpm test"
        case .done: name = name ?? "test"; text = text ?? "pnpm test · 214 test · 1 dk 42 sn"
        case .failed: name = name ?? "test"; text = text ?? "test/arama/dizin.test.ts:48"
        case .waiting: name = name ?? "claude"; text = text ?? "pnpm db:gecis --ortam test"
        case .idle: break
        }
        island.show(st, tab: tab, name: name, text: text, progress: progress)
        info()
    }

    // MARK: diagnostics

    func info() {
        for p in island.presenterInfo {
            log("screen \(p.screenIndex) kind \(p.geometry.kind.rawValue) view \(p.view.rawValue) onScreen \(p.onScreen) window#\(p.windowNumber) clicks [\(p.clickRects.map(r).joined(separator: " | "))] window \(r(p.windowFrame)) shape \(r(p.shapeFrame)) layout \(fmt(p.layout.width))x\(fmt(p.layout.height)) r\(fmt(p.layout.radius)) top \(fmt(p.layout.top))")
        }
        let s = island.statusItemInfo
        log("statusitem visible \(s.visible) frame \(s.frame.map(r) ?? "-")")
    }

    func geometry() {
        log("screensHaveSeparateSpaces \(NSScreen.screensHaveSeparateSpaces)")
        for (i, s) in NSScreen.screens.enumerated() {
            log("NSScreen \(i) \(s.localizedName) frame \(r(s.frame)) visible \(r(s.visibleFrame)) safeTop \(s.safeAreaInsets.top) left \(s.auxiliaryTopLeftArea.map(r) ?? "nil") right \(s.auxiliaryTopRightArea.map(r) ?? "nil") scale \(s.backingScaleFactor)")
            let g = NotchIsland.geometry(for: s, forcePlain: false)
            log("  -> kind \(g.kind.rawValue) notch \(g.notchRect.map(r) ?? "-") menuBar \(fmt(g.menuBarHeight)) centerX \(fmt(g.centerX))")
        }
        info()
    }

    func front() {
        let f = NSWorkspace.shared.frontmostApplication
        let focus = MenuBarProbe.focusSnapshot()
        log("front \(f?.bundleIdentifier ?? "-") pid \(f?.processIdentifier ?? 0) menuBarOwner \(NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "-") | our app active \(NSApp.isActive) keyWindow \(NSApp.keyWindow.map { "\($0.windowNumber)" } ?? "none") | AX focused app \(focus.app) element \(focus.element)")
    }

    func menubar() {
        let items = MenuBarProbe.items()
        let layer25 = MenuBarProbe.windows(layer: 25)
        log("CG windows at layer 25 (status level): \(layer25.count)")
        for w in layer25 { log("  layer25 \(w.owner) \(r(w.bounds))") }
        let me = Int(getpid())
        for p in island.presenterInfo where p.onScreen || !p.clickRects.isEmpty {
            let here = items.filter { $0.frame.intersects(p.geometry.screenFrame) }
            let taken = here.filter { i in p.clickRects.contains { $0.intersects(i.frame) } }
            let covered = p.layout.visible ? here.filter { $0.frame.intersects(p.shapeFrame) } : []
            log("island screen \(p.screenIndex) view \(p.view.rawValue): click area [\(p.clickRects.map(r).joined(separator: " | "))] drawn \(p.layout.visible ? r(p.shapeFrame) : "nothing")")
            log("  items \(here.count); click area overlaps \(taken.count) \(taken.map { "\($0.kind) \($0.owner)/\($0.title) \(r($0.frame))" }); drawing covers part of \(covered.count) \(covered.map { "\($0.kind) \($0.owner)/\($0.title) \(r($0.frame))" })")
            if let n = p.geometry.notchRect { log("  ears \(fmt((p.shapeFrame.width - n.width) / 2)) pt each side") }
            // Every second point of the menu bar: who would get a click?
            var oursOutside = 0, oursInside = 0, total = 0
            let y = p.geometry.screenTop - max(10, p.geometry.menuBarHeight / 2)
            for x in stride(from: p.geometry.screenFrame.minX + 1, to: p.geometry.screenFrame.maxX, by: 2) {
                let pt = CGPoint(x: x, y: y)
                total += 1
                if MenuBarProbe.windowAt(pt).pid == me {
                    if p.clickRects.contains(where: { $0.insetBy(dx: -0.5, dy: 0).contains(pt) }) { oursInside += 1 } else { oursOutside += 1 }
                }
            }
            log("  menu bar scan at y \(fmt(y)): \(total) points, ours inside click area \(oursInside), ours outside it \(oursOutside)")
        }
        for it in items where it.kind != "hidden-menu" {
            let w = MenuBarProbe.windowAt(CGPoint(x: it.frame.midX, y: it.frame.midY))
            log("  item \(it.kind) \(it.owner) '\(it.title)' \(r(it.frame)) click -> \(w.owner) layer \(w.layer)\(w.pid == me ? " OURS" : "")")
        }
    }

    func hittest() {
        for p in island.presenterInfo where p.onScreen {
            let f = p.windowFrame
            let pts: [(String, CGPoint)] = [
                ("centre", CGPoint(x: f.midX, y: f.midY)),
                ("inside top-left +1", CGPoint(x: f.minX + 1, y: f.maxY - 1)),
                ("inside bottom-right -1", CGPoint(x: f.maxX - 1, y: f.minY + 1)),
                ("outside left -1", CGPoint(x: f.minX - 1, y: f.midY)),
                ("outside right +1", CGPoint(x: f.maxX + 1, y: f.midY)),
                ("outside below -1", CGPoint(x: f.midX, y: f.minY - 1)),
                ("menu bar 60 pt left", CGPoint(x: f.minX - 60, y: f.maxY - 10)),
                ("menu bar 60 pt right", CGPoint(x: f.maxX + 60, y: f.maxY - 10)),
            ]
            for (label, pt) in pts {
                let w = MenuBarProbe.windowAt(pt)
                log("hittest screen \(p.screenIndex) view \(p.view.rawValue) \(label) (\(fmt(pt.x)),\(fmt(pt.y))) -> #\(w.number) \(w.owner) layer \(w.layer)\(w.pid == Int(getpid()) ? " OURS" : "")")
            }
        }
    }

    // MARK: real click self-test

    /// Posts a real left click at the island (or a card button), restores the cursor, then reports whether the
    /// frontmost app, our activation state or the system-wide keyboard focus changed.
    func selftest(_ what: String) {
        guard CGPreflightPostEventAccess() else { log("selftest: no post-event access"); return }
        guard let p = island.presenterInfo.first(where: { $0.onScreen && $0.geometry.kind == .notch }) ?? island.presenterInfo.first(where: { $0.onScreen }) else {
            log("selftest: no island on screen"); return
        }
        var target = CGPoint(x: p.shapeFrame.midX, y: p.shapeFrame.maxY - min(16, p.shapeFrame.height / 2))
        if what == "yes" || what == "no" {
            guard let b = buttonFrame(yes: what == "yes") else { log("selftest: no \(what) button on screen"); return }
            target = CGPoint(x: b.midX, y: b.midY)
        }
        let hit = MenuBarProbe.windowAt(target)
        guard hit.pid == Int(getpid()) else {
            log("selftest: refused, point (\(fmt(target.x)),\(fmt(target.y))) belongs to \(hit.owner) #\(hit.number), not us")
            return
        }
        let before = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-"
        let focusBefore = MenuBarProbe.focusSnapshot()
        let barBefore = NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "-"
        let mainH = NSScreen.screens.first?.frame.height ?? 0
        let cg = CGPoint(x: target.x, y: mainH - target.y)
        let saved = CGEvent(source: nil)?.location ?? cg
        lastEvent = ""
        let src = CGEventSource(stateID: .hidSystemState)
        for type in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
            let e = CGEvent(mouseEventSource: src, mouseType: type, mouseCursorPosition: cg, mouseButton: .left)
            e?.post(tap: .cghidEventTap)
            usleep(type == .mouseMoved ? 60_000 : 30_000)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            CGWarpMouseCursorPosition(saved)
            CGAssociateMouseAndMouseCursorPosition(1)
            let after = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-"
            let focusAfter = MenuBarProbe.focusSnapshot()
            log("selftest \(what): clicked (\(fmt(target.x)),\(fmt(target.y))) on #\(hit.number); event '\(self.lastEvent)'; front before \(before) after \(after); menu bar owner before \(barBefore) after \(NSWorkspace.shared.menuBarOwningApplication?.bundleIdentifier ?? "-"); our app active \(NSApp.isActive); keyWindow \(NSApp.keyWindow.map { "\($0.windowNumber)" } ?? "none"); AX focus unchanged \(focusBefore.app == focusAfter.app && focusBefore.element == focusAfter.element) (\(focusBefore.app) \(focusBefore.element) -> \(focusAfter.app) \(focusAfter.element)); cursor restored to (\(fmt(saved.x)),\(fmt(saved.y)))")
        }
    }

    func buttonFrame(yes: Bool) -> CGRect? {
        for w in NSApp.windows where w.isVisible {
            if let f = findButton(in: w.contentView, title: yes ? "Evet" : "Hayır") {
                return w.convertToScreen(f)
            }
        }
        return nil
    }

    func findButton(in v: NSView?, title: String) -> CGRect? {
        guard let v else { return nil }
        for s in v.subviews {
            if let tf = s as? NSTextField, tf.stringValue == title, let b = tf.superview {
                return b.convert(b.bounds, to: nil)
            }
            if let f = findButton(in: s, title: title) { return f }
        }
        return nil
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let args = CommandLine.arguments
log("notch-spike pid \(getpid()) args \(args.dropFirst().joined(separator: " ")) (no global hot key is ever registered)")
let spike = Spike()
if let i = args.firstIndex(of: "--level"), i + 1 < args.count { spike.handle("level", args[i + 1]) }
if let i = args.firstIndex(of: "--display"), i + 1 < args.count { spike.handle("display", args[i + 1]) }
if let i = args.firstIndex(of: "--idle-alpha"), i + 1 < args.count { spike.handle("idlealpha", args[i + 1]) }
signal(SIGTERM) { _ in exit(0) }
app.run()
