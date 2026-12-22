import AppKit
import EngineKit
import PanelKit

/// `ctl body <cmd> [arg]`.
///
/// Panel:   show [key] | hide | toggle | preset ust|orta|tam|free | size W H [preset [place [drop]]] (percent) | radius R | shadow on|off
/// A hand:  pull left|right|top|bottom|topleft|topright|bottomleft|bottomright|body DX DY [seconds [option]] (right and down count positive; through
///          the real mouse handlers) | hover EDGE|inside|off | dblclick
/// Look:    theme NAME (see DemoThemes) | backdrop glass|vev|opaque | opacity V | font SIZE [LINEHEIGHT] [FAMILY] | a11y rt|ic|rm 1|0|auto
/// Tabs:    tab N | newtab | closetab [N] | type TEXT
/// Tests:   screen auto|N | prime N | animscale V | freeze Q | fps default|LOW,HIGH,PREF | roomy on|off | maindraw on|off | pacer on|off |
///          backplate FILE|off (a picture behind the panel, so that nothing private gets into a capture) |
///          cycle (Üst → Orta → Tam …) | mem | state | grid | quit
@MainActor
final class DemoControl: NSObject {
    private unowned let app: DemoApp

    init(app: DemoApp) {
        self.app = app
        super.init()
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"),
            object: "body", suspensionBehavior: .deliverImmediately)
    }

    @objc private func receive(_ note: Notification) {
        let cmd = note.userInfo?["cmd"] as? String ?? "", arg = note.userInfo?["arg"] as? String ?? ""
        DemoApp.log("ctl: \(cmd) \(arg)")
        let words = arg.split(separator: " ").map(String.init)
        if !handle(cmd, arg, words) { DemoApp.log("ctl: unknown command \(cmd) \(arg)") }
    }

    private func handle(_ cmd: String, _ arg: String, _ words: [String]) -> Bool {
        let panel = app.panel!
        switch cmd {
        case "show": app.show(key: arg == "key")
        case "hide": app.watched("hide") { panel.hide() }
        case "toggle": panel.wantShown ? app.watched("hide") { panel.hide() } : app.show(key: false)
        case "tab": app.select((Int(arg) ?? 1) - 1)
        case "newtab": app.newTab()
        case "closetab": app.close(Int(arg).map { $0 - 1 } ?? app.selected)
        case "type": app.current?.sendRaw(unescape(arg))
        case "backdrop": BackdropMode(rawValue: arg).map { panel.sheet.requestedMode = $0 }
        case "opacity": Double(arg).map { panel.sheet.opacity = $0 }
        case "preset": PanelPreset(rawValue: arg).map { panel.preset = $0 }
        case "screen": panel.forcedScreenIndex = Int(arg)
        case "prime": panel.primeFrames = Int(arg) ?? 2
        case "animscale": panel.animationScale = Double(arg) ?? 1
        case "freeze": panel.freeze(Double(arg) ?? 0.5)
        case "fps":
            let n = arg.split(separator: ",").compactMap { Float($0) }
            panel.frameRateRange = n.count == 3 ? CAFrameRateRange(minimum: n[0], maximum: n[1], preferred: n[2]) : nil
        case "size":
            guard words.count >= 2, let w = Double(words[0]), let h = Double(words[1]) else { return false }
            panel.sizes[words.count > 2 ? PanelPreset(rawValue: words[2]) ?? panel.preset : panel.preset] = PanelSize(width: w, height: h, place: words.count > 3 ? Double(words[3]) ?? PanelSize.centred : PanelSize.centred, drop: words.count > 4 ? Double(words[4]) ?? 0 : 0)
        case "radius": Double(arg).map { panel.cornerRadius = $0 }
        case "shadow": panel.wantsShadow = arg != "off"
        case "theme": return app.setTheme(arg)
        case "font": app.setFont(size: Float(words.first ?? "") ?? 14, lineHeight: words.count > 1 ? Double(words[1]) ?? 1.4 : 1.4,
                                 family: words.count > 2 ? words.dropFirst(2).joined(separator: " ") : "Fira Code")
        case "pull":
            guard words.count >= 3, let grip = words[0] == "body" ? .body : Self.edges[words[0]].map(PanelGrip.edge), let dx = Double(words[1]), let dy = Double(words[2]) else { return false }
            app.pull(grip, by: CGVector(dx: dx, dy: -dy), seconds: words.count > 3 ? Double(words[3]) ?? 0.5 : 0.5, option: words.last == "option")
        case "hover": app.hover(arg == "off" ? nil : arg, edge: Self.edges[arg])
        case "dblclick":
            let p = app.point(on: .edge(.bottom))
            panel.sendPull(.leftMouseDown, at: p, clicks: 2)
            panel.sendPull(.leftMouseUp, at: p, clicks: 2)
        case "roomy": panel.resizesWindowEveryFrame = arg == "off"
        case "maindraw": app.setMainThreadDraws(arg == "on")
        case "pacer": panel.pacesDisplay = arg != "off"
        case "cycle":
            let all = PanelPreset.arrangements
            app.watched("glide") { panel.preset = all[((all.firstIndex(of: panel.preset) ?? -1) + 1) % all.count] }
        case "glide": PanelPreset(rawValue: arg).map { p in app.watched("glide") { panel.preset = p } }
        case "grid": DemoApp.log("grid " + app.tabs.map { t in t.grid.map { "\($0.columns)x\($0.rows)" } ?? "-" }.joined(separator: " ") + " cell \(app.current?.cellSize ?? .zero)")
        case "a11y":
            let value: Bool? = words.last == "1" ? true : words.last == "0" ? false : nil
            switch words.first {
            case "rt": panel.sheet.reduceTransparencyOverride = value
            case "ic": panel.sheet.increaseContrastOverride = value
            case "rm": panel.reduceMotionOverride = value
            default: return false
            }
        case "backplate": setBackplate(arg)
        case "mem":
            if let m = ProcessMemory.current() {
                DemoApp.log("mem visible=\(panel.isVisible) rss=\(m.residentBytes >> 20)MB footprint=\(m.physFootprintBytes >> 20)MB")
            }
        case "state":
            let data = (try? JSONSerialization.data(withJSONObject: panel.stateDictionary(), options: [.sortedKeys])) ?? Data()
            DemoApp.log("state " + String(decoding: data, as: UTF8.self))
        case "quit": NSApp.terminate(nil)
        default: return false
        }
        return true
    }

    private var backplate: NSPanel?

    private func setBackplate(_ path: String) {
        guard let image = NSImage(contentsOfFile: path), let screen = app.panel.targetScreen() else {
            backplate?.orderOut(nil)
            backplate = nil
            return
        }
        let plate = backplate ?? NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backplate = plate
        plate.isReleasedWhenClosed = false
        plate.ignoresMouseEvents = true
        plate.hidesOnDeactivate = false
        plate.level = .floating
        plate.animationBehavior = .none
        let view = NSView(frame: CGRect(origin: .zero, size: screen.frame.size))
        view.wantsLayer = true
        view.layer?.contents = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        view.layer?.contentsGravity = .resizeAspectFill
        plate.contentView = view
        plate.setFrame(screen.frame, display: true)
        plate.orderFrontRegardless()
        // Between everything else and the panel, whose shadow is the window below it.
        if app.panel.isVisible { plate.order(.below, relativeTo: (app.panel.panel.childWindows?.first ?? app.panel.panel).windowNumber) }
    }

    static let edges: [String: ResizeEdge] = ["left": .left, "right": .right, "top": .top, "bottom": .bottom, "topleft": .topLeft, "topright": .topRight, "bottomleft": .bottomLeft, "bottomright": .bottomRight]

    private func unescape(_ text: String) -> [UInt8] {
        Array(text.replacingOccurrences(of: "\\r", with: "\r").replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\e", with: "\u{1B}").replacingOccurrences(of: "\\t", with: "\t").utf8)
    }
}
