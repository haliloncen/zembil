// The real marks in their real places: the island of `NotchKit`, and a row of them on black, dark glass and light.
// Driven by `ctl mark <command> [arg]`.
import AppKit
import MarkKit
import NotchKit
import PanelKit

func log(_ s: String) { print(String(format: "[%.3f] %@", ProcessInfo.processInfo.systemUptime, s)) }

@MainActor
final class MarkDemo: NSObject {
    let island = NotchIsland()
    private var row: NSPanel?
    private var marks: [(MarkLayer, MarkColors)] = []
    private var ticks: [CGDirectDisplayID: [Double]] = [:]
    private var tabsPanel: NSPanel?
    private var sheet: SheetView?
    private var items: [TabItem] = []

    override init() {
        super.init()
        island.statusItemPolicy = .off
        island.mascot = nil
        island.cardSeconds = 0
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"), object: "mark", suspensionBehavior: .deliverImmediately)
    }

    @objc private func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        handle(cmd, arg.split(separator: " ").map(String.init))
    }

    private static let white = MarkColors(ink: .white, waiting: .systemOrange, done: .systemGreen, failed: .systemRed, onWaiting: .black, onDone: .black, onFailed: .white)
    private static let black = MarkColors(ink: NSColor(white: 0, alpha: 0.85), waiting: .systemOrange, done: .systemGreen, failed: .systemRed, onWaiting: .black, onDone: .black, onFailed: .white)

    func handle(_ cmd: String, _ a: [String]) {
        let first = a.first ?? ""
        switch cmd {
        case "state":
            guard let s = NotchState(rawValue: first) else { return log("state?") }
            let tab = a.first { $0.hasPrefix("tab=") }.map { String($0.dropFirst(4)) } ?? "1"
            island.show(s, tab: tab, name: ["pnpm test", "cargo build", "claude", "git push"][(Int(tab) ?? 1) % 4], text: s == .waiting ? "Devam edeyim mi?" : "", progress: a.dropFirst().compactMap(Double.init).first.map { $0 / 100 })
        case "clear": first.isEmpty ? island.clearAll() : island.clear(tab: first)
        case "kind": island.mascot = MascotKind(rawValue: first)
        case "display":
            if first == "plain" { island.displayPolicy = .plainEverywhere } else if first.hasPrefix("plain"), let i = Int(first.dropFirst(5)) { island.displayPolicy = .screenPlain(i) }
            else if let i = Int(first) { island.displayPolicy = .screen(i) } else { island.displayPolicy = .auto }
        case "hover": island.setHoverForTesting(first != "off")
        case "pace":
            island.spinner = ["normal": .normal, "low": .lowPower, "still": .still][first] ?? .automatic
            // A fixed rate, for measuring.
            if let fps = Float(first) { MarkClock.shared.paceForTesting = MarkPace(turning: fps, changing: 60, step: 0.01, period: MarkPace.normal.period) }
        case "row": showRow(first != "off", display: a.dropFirst().compactMap { Int($0) }.first ?? 1)
        case "mark":
            let shape: MarkShape = switch first {
            case "wait": .waiting
            case "done": .done
            case "fail": .failed
            case "prompt": .prompt
            case "busy": .working
            default: .progress((Double(first) ?? 0) / 100)
            }
            for (m, c) in marks { m.show(shape, colors: c) }
        case "tabs": showTabs(first != "off", display: a.dropFirst().compactMap { Int($0) }.first ?? 1)
        case "tab":
            guard let i = Int(first), items.indices.contains(i), a.count > 1 else { return }
            let s = a[1]
            items[i].accessory = s == "busy" ? .progress(nil) : s.hasPrefix("busy:") ? .progress((Double(s.dropFirst(5)) ?? 0) / 100)
                : s == "done" ? .done : s == "fail" ? .failed : s == "wait" ? .waiting("bekliyor") : .none
            sheet?.chrome.tabStrip.update(items, selected: 0)
        case "light": sheet?.chrome.apply(dark: first == "off")
        case "list": sheet?.chrome.setTabList(open: first == "open")
        case "ticks":
            ticks = [:]
            MarkClock.shared.onTick = first == "off" ? nil : { [weak self] d, t, _ in self?.ticks[d, default: []].append(t) }
        case "covered": MarkClock.shared.countsCoveredAsSeenForTesting = first == "on"
        case "info": info()
        case "quit":
            island.invalidate()
            NSApp.terminate(nil)
        default: log("unknown \(cmd)")
        }
    }

    private func info() {
        for p in island.presenterInfo { log("screen \(p.screenIndex) \(p.view.rawValue) shape \(p.shapeFrame) on \(p.onScreen)") }
        log("links \(MarkClock.shared.ticking) pace \(MarkClock.shared.pace.turning)")
        for (d, t) in ticks where t.count > 2 {
            let gaps = zip(t.dropFirst(), t).map { ($0 - $1) * 1000 }.sorted()
            let long = zip(t.dropFirst(), t).filter { $0 - $1 > 0.045 }.map { String(format: "%.2f+%.0f", $1 - t[0], ($0 - $1) * 1000) }
            log("display \(d) pauses longer than 45 ms: \(long.isEmpty ? "none" : long.joined(separator: " "))")
            log("display \(d) gaps over 90 ms: \(gaps.filter { $0 > 90 }.count)")
            log(String(format: "display %u: %d pictures in %.2f s = %.1f/s, gap median %.1f ms, 95%% %.1f, longest %.1f", d, t.count, t.last! - t[0], Double(t.count - 1) / (t.last! - t[0]), gaps[gaps.count / 2], gaps[gaps.count * 95 / 100], gaps.last!))
        }
    }

    /// The panel's chrome with five tabs, on the display the pointer is not on.
    private func showTabs(_ on: Bool, display: Int) {
        tabsPanel?.orderOut(nil)
        tabsPanel = nil
        sheet = nil
        guard on, NSScreen.screens.indices.contains(display) else { return }
        let f = NSScreen.screens[display].frame, size = CGSize(width: 760, height: 300)
        let p = NSPanel(contentRect: CGRect(x: (f.midX - 380).rounded(), y: (f.midY - 300).rounded(), width: size.width, height: size.height), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hidesOnDeactivate = false
        p.level = .floating
        let back = NSView(frame: CGRect(origin: .zero, size: size))
        back.wantsLayer = true
        back.layer?.backgroundColor = NSColor(srgbRed: 0.30, green: 0.27, blue: 0.36, alpha: 1).cgColor
        let s = SheetView(content: NSView(), theme: PanelTheme(background: 0x171717, isDark: true))
        // The chrome alone; the sheet around it is laid out by the panel controller.
        let chrome = s.chrome
        chrome.removeFromSuperview()
        chrome.frame = back.bounds
        chrome.alphaValue = 1
        back.addSubview(chrome)
        p.contentView = back
        items = [TabItem("katalog", id: "a"), TabItem("pnpm test", accessory: .progress(nil), id: "b"), TabItem("cargo build", accessory: .progress(0.4), id: "c"),
                 TabItem("claude", accessory: .progress(nil), id: "d"), TabItem("notlar", id: "e")]
        s.chrome.tabStrip.update(items, selected: 0, animated: false)
        p.orderFrontRegardless()
        tabsPanel = p
        sheet = s
        let top = NSScreen.screens[0].frame.maxY
        log("TABS \(Int(p.frame.minX)),\(Int(top - p.frame.maxY)),760,300")
    }

    /// 18, 17.1, 14, 13 pt on black, on dark glass and on a light bar.
    private func showRow(_ on: Bool, display: Int) {
        row?.orderOut(nil)
        row = nil
        marks = []
        guard on, NSScreen.screens.indices.contains(display) else { return MarkClock.shared.look() }
        let f = NSScreen.screens[display].frame, size = CGSize(width: 330, height: 36)
        let p = NSPanel(contentRect: CGRect(x: f.midX - 165, y: f.midY, width: size.width, height: size.height), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hidesOnDeactivate = false
        p.ignoresMouseEvents = true
        p.level = .statusBar
        let root = NSView(frame: CGRect(origin: .zero, size: size))
        root.wantsLayer = true
        p.contentView = root
        for (i, back) in [NSColor.black, NSColor(srgbRed: 0.27, green: 0.25, blue: 0.33, alpha: 1), NSColor(white: 0.93, alpha: 1)].enumerated() {
            let v = NSView(frame: CGRect(x: i * 110, y: 0, width: 110, height: 36))
            v.wantsLayer = true
            v.layer?.backgroundColor = back.cgColor
            root.addSubview(v)
            for (k, side) in [18, 17.1, 14, 13].enumerated() {
                let m = MarkLayer(side: side)
                m.position = CGPoint(x: 18 + k * 25, y: 18)
                v.layer?.addSublayer(m)
                m.view = v
                marks.append((m, i == 2 ? Self.black : Self.white))
            }
        }
        p.orderFrontRegardless()
        row = p
        for (m, c) in marks { m.placed(); m.show(.working, colors: c) }
        log("row \(p.frame)")
    }
}
