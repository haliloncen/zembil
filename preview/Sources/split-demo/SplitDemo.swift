import AppKit
import EngineKit
import PanelKit
import PtyKit
import SplitKit

/// The real panel with a SplitHostView in it. Points in commands count from the sheet's top left corner.
@MainActor
final class SplitDemo: NSObject, NSApplicationDelegate {
    private let zdotdir: String?
    private let isLight: Bool
    private var ptyInterval: TimeInterval
    private var gridInterval: Double?
    private var controller: EngineKitController!
    private var panel: BodyPanelController!
    private let host = SplitHostView(frame: CGRect(x: 0, y: 0, width: 800, height: 500))
    /// A second tab, for moving live terminals between tabs.
    private let other = SplitHostView(frame: CGRect(x: 0, y: 0, width: 900, height: 600))
    private var tree = SplitTree(PaneID("1"))
    private var panes: [PaneID: DemoPane] = [:]
    private var next = 1
    private var backplate: NSPanel?
    private var script: SyntheticDrag?
    private var lastDrag: PaneDrag?

    init(arguments: [String]) {
        func value(_ name: String) -> String? { arguments.firstIndex(of: name).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil } }
        zdotdir = value("--zdotdir")
        isLight = arguments.contains("--light")
        ptyInterval = (value("--pty-interval").flatMap(Double.init) ?? 0) / 1000
        super.init()
    }

    private let started = ContinuousClock.now
    private func log(_ text: String) { print(String(format: "[%8.3f] ", (ContinuousClock.now - started) / .seconds(1)) + text) }

    func applicationDidFinishLaunching(_: Notification) {
        controller = EngineAppearance.makeController(theme: isLight ? .paper : .wombat)
        panel = BodyPanelController(content: host, theme: PanelTheme(background: isLight ? 0xFAFAF8 : 0x171717, isDark: !isLight))
        if isLight {
            host.style.isDark = false
            host.style.background = NSColor(srgbRed: 0.98, green: 0.98, blue: 0.97, alpha: 1)
        }
        panel.log = { [weak self] in self?.log($0) }
        panel.preset = .orta
        panel.focusView = { [weak self] in self.flatMap { $0.panes[$0.tree.focused]?.view } }
        panel.sheet.chrome.tabStrip.update([TabItem("katalog"), TabItem("pnpm test", accessory: .text("%68")), TabItem("pnpm dev")], selected: 0, animated: false)
        // The grid starts 8 pt below the tab capsule; the sheet's other margins are its own.
        host.bleed = NSEdgeInsets(top: PanelMetrics.gridTop - PanelMetrics.chromeInset - PanelMetrics.chromeHeight, left: PanelMetrics.sidePad,
                                  bottom: PanelMetrics.gridBottom, right: PanelMetrics.sidePad)
        host.onTreeChange = { [weak self] in self?.tree = $0 }
        host.paneTitle = { ["1": "katalog", "2": "tsc --watch", "3": "pnpm test", "4": "pnpm dev"][$0.raw] ?? "zsh \($0)" }
        host.onPacing = { [weak self] in self?.log($0.line) }
        host.onVisiblePanesChange = { [weak self] visible in
            self?.panes.forEach { $1.view.setSurfaceVisible(visible.contains($0)) }
            self?.log("visible panes: \(visible.map(\.raw).sorted())")
        }
        host.onPaneDrag = { [weak self] drag in
            guard let self else { return }
            if drag.phase != .moved || drag.target != lastDrag?.target { log("pane drag \(drag.pane) \(drag.phase) target=\(drag.target.map { "\($0)" } ?? "-")") }
            lastDrag = drag
            if drag.phase == .ended, drag.target == nil, acceptsOutside { host.completePaneDrag(accepted: true) }
        }
        let first = PaneID(String(next))
        tree = SplitTree(first)
        host.show(tree, views: [first: newShell()], animated: false)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(receive(_:)), name: Notification.Name("works.halil.terminal.ctl"), object: "split", suspensionBehavior: .deliverImmediately)
        log("ready pid=\(getpid())")
    }

    func applicationWillTerminate(_: Notification) { panes.values.forEach { $0.close() } }

    private var acceptsOutside = false

    private func newShell() -> NSView {
        var environment = ProcessInfo.processInfo.environment
        if let zdotdir { environment["ZDOTDIR"] = zdotdir }
        let integration = try! ZshIntegration.install(in: ZshIntegration.defaultDirectory)
        let launch = ShellLaunch.loginZsh(workingDirectory: NSTemporaryDirectory(), baseEnvironment: environment, integrationDirectory: integration)
        let pane = try! DemoPane(controller: controller, launch: launch, ptyInterval: ptyInterval)
        pane.onCell = { [weak self, weak pane] in
            guard let self, let scale = pane?.view.window?.backingScaleFactor else { return }
            host.cellSize = CGSize(width: $0.width / scale, height: $0.height / scale)
            log("cell \(Int($0.width))x\(Int($0.height)) px")
        }
        pane.view.setResizeThrottle(milliseconds: gridInterval)
        panes[PaneID(String(next))] = pane
        next += 1
        return pane.view
    }

    // MARK: - Commands

    @objc private func receive(_ note: Notification) {
        let command = note.userInfo?["cmd"] as? String ?? "", argument = note.userInfo?["arg"] as? String ?? ""
        log("ctl: \(command) \(argument)")
        let words = argument.split(separator: " ").map(String.init)
        if !handleTree(command, words), !handlePanel(command, words, argument), !handlePointer(command, words) { log("ctl: cannot do \(command) \(argument)") }
    }

    private func target(_ words: [String]) -> DropTarget? {
        guard let first = words.first else { return nil }
        if first == "root", words.count > 1 { return PaneEdge(rawValue: words[1]).map { .root($0) } }
        if words.count > 1, words[1] == "swap" { return .swap(PaneID(first)) }
        if words.count > 1 { return PaneEdge(rawValue: words[1]).map { .pane(PaneID(first), $0) } }
        return PaneEdge(rawValue: first).map { .pane(tree.focused, $0) }
    }

    /// split EDGE | split PANE EDGE | split root EDGE | splittab TARGET (two panes at once) | close [PANE] | closefirst [PANE]
    /// move PANE TARGET | swap A B | focus PANE | neighbour EDGE | zoom [PANE] | equalize | ratio N | tree | detach PANE | attach PANE TARGET
    private func handleTree(_ command: String, _ words: [String]) -> Bool {
        switch command {
        case "split":
            guard let target = target(words) else { return false }
            let pane = PaneID(String(next))
            let view = newShell()
            guard tree.insert(pane, at: target) else { return false }
            host.show(tree, views: [pane: view], animated: true)
        case "splittab":
            guard let target = target(words) else { return false }
            let a = PaneID(String(next)), first = newShell()
            let b = PaneID(String(next)), second = newShell()
            var other = SplitTree(a)
            other.insert(b, at: .pane(a, .bottom))
            guard tree.insert(other, at: target) else { return false }
            host.show(tree, views: [a: first, b: second], animated: true)
        case "close", "closefirst":
            let pane = words.first.map { PaneID($0) } ?? tree.focused
            guard tree.remove(pane) else { return false }
            let closing = panes.removeValue(forKey: pane)
            // Both orders must look the same: the shell may die before or after the tree changes.
            if command == "closefirst" { closing?.close() }
            host.show(tree, views: [:], animated: true)
            if command == "close" { closing?.close() }
        case "move":
            guard words.count > 1, let target = target(Array(words.dropFirst())), tree.move(PaneID(words[0]), to: target) else { return false }
            host.show(tree, views: [:], animated: true)
        case "swap":
            guard words.count == 2, tree.swap(PaneID(words[0]), PaneID(words[1])) else { return false }
            host.show(tree, views: [:], animated: true)
        case "focus":
            guard let pane = words.first, tree.focus(PaneID(pane)) else { return false }
            host.show(tree, views: [:], animated: true)
            host.focusCurrentPane()
        case "neighbour":
            guard let edge = words.first.flatMap(PaneEdge.init(rawValue:)), let pane = tree.neighbour(of: tree.focused, toward: edge) else { return false }
            tree.focus(pane)
            host.show(tree, views: [:], animated: true)
            host.focusCurrentPane()
        case "zoom":
            tree.zoom(tree.zoomed == nil ? words.first.map { PaneID($0) } ?? tree.focused : nil)
            host.show(tree, views: [:], animated: true)
        // detach PANE: into another tab's host (not shown) | attach PANE TARGET: back, as a tab dragged into this one
        case "detach":
            guard let pane = words.first.map({ PaneID($0) }), let shell = panes[pane], tree.remove(pane) else { return false }
            other.show(SplitTree(pane), views: [pane: shell.view], animated: false)
            host.show(tree, views: [:], animated: true)
        case "attach":
            guard words.count > 1, let target = target(Array(words.dropFirst())), let shell = panes[PaneID(words[0])], tree.insert(PaneID(words[0]), at: target) else { return false }
            host.show(tree, views: [PaneID(words[0]): shell.view], animated: true)
        case "equalize":
            tree.equalize()
            host.show(tree, views: [:], animated: true)
        case "ratio":
            guard let ratio = words.first.flatMap(Double.init), tree.setRatio(ratio, at: .root) else { return false }
            host.show(tree, views: [:], animated: true)
        case "tree":
            let data = (try? JSONEncoder().encode(tree)) ?? Data()
            log("tree \(String(decoding: data, as: UTF8.self))")
        default: return false
        }
        return true
    }

    /// show [key] | hide | quit | screen N | preset ust|orta|tam | backdrop glass|vev|opaque | slow N
    /// type PANE TEXT | all TEXT | text PANE | sizes | winch | gridms N|off | ptyms N | size (tiles and capture rectangle)
    /// plate IMAGE|off | motion 0|1|auto | contrast 0|1 | cursor | mem | outside 0|1 (somebody else takes a pane dropped outside)
    private func handlePanel(_ command: String, _ words: [String], _ argument: String) -> Bool {
        switch command {
        case "show":
            let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            if words.first == "key", idle < 120 { log("not taking the keyboard: the owner was active \(Int(idle)) s ago") }
            if panel.forcedScreenIndex == nil {
                let pointer = NSEvent.mouseLocation
                panel.forcedScreenIndex = NSScreen.screens.firstIndex { !NSMouseInRect(pointer, $0.frame, false) } ?? 0
            }
            panel.show(makeKey: words.first == "key" && idle >= 120)
            showBackplate(true)
        case "hide":
            panel.hide()
            showBackplate(false)
        case "quit": NSApp.terminate(nil)
        case "screen": panel.forcedScreenIndex = words.first.flatMap(Int.init)
        case "preset": guard let preset = words.first.flatMap(PanelPreset.init(rawValue:)) else { return false }; panel.preset = preset
        case "backdrop": guard let mode = words.first.flatMap(BackdropMode.init(rawValue:)) else { return false }; panel.sheet.requestedMode = mode
        case "slow": host.animationScale = words.first.flatMap(Double.init) ?? 1
        case "motion": host.reduceMotionOverride = words.first == "auto" ? nil : words.first == "0"
        case "contrast": host.style.increaseContrast = words.first == "1"
        case "cursor":
            let known: [(String, NSCursor)] = [("column resize", .columnResize), ("row resize", .rowResize), ("open hand", .openHand), ("closed hand", .closedHand), ("pointing hand", .pointingHand), ("arrow", .arrow)]
            log("cursor: \(known.first { $0.1 == NSCursor.current }?.0 ?? "another")")
        case "type":
            guard let pane = words.first.flatMap({ panes[PaneID($0)] }) else { return false }
            pane.type(unescape(String(argument.dropFirst(words[0].count + 1))))
        case "all": panes.values.forEach { $0.type(unescape(argument)) }
        case "text": log("text \(words.first ?? "")\n\(words.first.flatMap { panes[PaneID($0)] }?.screenText ?? "-")")
        case "winch": for (pane, shell) in panes.sorted(by: { $0.key.raw < $1.key.raw }) { log("pane \(pane): grid changes \(shell.gate.asked), sizes sent to the shell \(shell.gate.sent)"); shell.gate.reset() }
        case "gridms": gridInterval = words.first.flatMap(Double.init); panes.values.forEach { $0.view.setResizeThrottle(milliseconds: gridInterval) }
        case "ptyms": ptyInterval = (words.first.flatMap(Double.init) ?? 0) / 1000; panes.values.forEach { $0.gate.interval = ptyInterval }
        case "plate": backplateImage = words.first == "off" ? nil : argument
        case "outside": acceptsOutside = words.first == "1"
        case "mem": if let memory = ProcessMemory.current() { log("mem rss=\(memory.residentBytes >> 20)MB footprint=\(memory.physFootprintBytes >> 20)MB panes=\(panes.count)") }
        case "size":
            let sheet = panel.sheetRectInWindow, window = panel.panel.frame
            let area = GlobalCoords.topLeft(sheet.offsetBy(dx: window.minX, dy: window.minY))
            log("capture=\(Int(area.minX)),\(Int(area.minY)),\(Int(area.width)),\(Int(area.height)) maxFPS=\(panel.panel.screen?.maximumFramesPerSecond ?? 0)")
            for (pane, frame) in host.paneFramesInWindow.sorted(by: { $0.key.raw < $1.key.raw }) { log("pane \(pane) \(fromSheet(frame)) text=\(panes[pane]?.view.frame ?? .zero) surface=\(panes[pane]?.view.layer?.contents == nil ? "none" : "ok")") }
            for divider in host.dividerCentresInWindow { log("divider \(divider.path.steps.map(\.rawValue)) \(divider.axis) at \(divider.centre.x - sheet.minX),\(sheet.maxY - divider.centre.y)") }
        default: return false
        }
        return true
    }

    private func fromSheet(_ rect: CGRect) -> String {
        let sheet = panel.sheetRectInWindow
        return "\(rect.minX - sheet.minX),\(sheet.maxY - rect.maxY) \(rect.width)x\(rect.height)"
    }

    /// hover X Y|off | down X Y [clicks] | to X Y MS | up | cancel | drag X Y X2 Y2 MS | click X Y [clicks]
    /// osc X Y DX DY SECONDS (there and back on a sine, for measuring) | drop TARGET|off (preview as for a tab)
    private func handlePointer(_ command: String, _ words: [String]) -> Bool {
        let numbers = words.compactMap(Double.init)
        switch command {
        case "hover":
            host.hover(atWindowPoint: numbers.count == 2 ? point(numbers[0], numbers[1]) : nil)
        // The same on divider N, at a share of its length: hoverdiv N SHARE | downdiv N SHARE | dragdiv N SHARE DX DY MS
        case "hoverdiv" where numbers.count == 2, "downdiv" where numbers.count == 2, "dragdiv" where numbers.count == 5, "oscdiv" where numbers.count == 5:
            guard let spot = onDivider(Int(numbers[0]), numbers[1]) else { return false }
            let rest = numbers.dropFirst(2).map { String($0) }
            switch command {
            case "hoverdiv": return handlePointer("hover", ["\(spot.x)", "\(spot.y)"])
            case "downdiv": return handlePointer("down", ["\(spot.x)", "\(spot.y)"])
            case "dragdiv": return handlePointer("drag", ["\(spot.x)", "\(spot.y)", "\(spot.x + numbers[2])", "\(spot.y + numbers[3])", rest[2]])
            default: return handlePointer("osc", ["\(spot.x)", "\(spot.y)"] + rest)
            }
        // handle PANE hover|down|click [N]
        case "handle" where words.count >= 2:
            guard let frame = host.paneFramesInWindow[PaneID(words[0])] else { return false }
            let sheet = panel.sheetRectInWindow
            return handlePointer(words[1], ["\(frame.midX - sheet.minX)", "\(sheet.maxY - frame.maxY + 8)"] + words.dropFirst(2))
        // clickdiv N SHARE CLICKS | clickpane PANE DX DY [CLICKS]
        case "clickdiv" where numbers.count == 3:
            guard let spot = onDivider(Int(numbers[0]), numbers[1]) else { return false }
            return handlePointer("click", ["\(spot.x)", "\(spot.y)", words[2]])
        case "clickpane" where numbers.count >= 3:
            guard let frame = host.paneFramesInWindow[PaneID(words[0])] else { return false }
            let sheet = panel.sheetRectInWindow
            return handlePointer("click", ["\(frame.minX - sheet.minX + frame.width * numbers[1])", "\(sheet.maxY - frame.maxY + frame.height * numbers[2])"] + words.dropFirst(3))
        // by PANE DX DY MS: moves the pressed pointer to a point of that pane, in shares of its size
        case "over" where numbers.count == 4:
            guard let frame = host.paneFramesInWindow[PaneID(words[0])] else { return false }
            let sheet = panel.sheetRectInWindow
            return handlePointer("to", ["\(frame.minX - sheet.minX + frame.width * numbers[1])", "\(sheet.maxY - frame.maxY + frame.height * numbers[2])", words[3]])
        case "down" where numbers.count >= 2:
            pointer = CGPoint(x: numbers[0], y: numbers[1])
            send(.leftMouseDown, clicks: numbers.count > 2 ? Int(numbers[2]) : 1)
        case "to" where numbers.count >= 2:
            script = SyntheticDrag(view: host, from: pointer, to: CGPoint(x: numbers[0], y: numbers[1]), duration: (numbers.count > 2 ? numbers[2] : 200) / 1000) { [weak self] in
                self?.pointer = $0
                self?.send(.leftMouseDragged)
            }
        case "up": send(.leftMouseUp)
        case "cancel": host.cancelDrag()
        case "click" where numbers.count >= 2:
            pointer = CGPoint(x: numbers[0], y: numbers[1])
            for click in 1 ... max(1, numbers.count > 2 ? Int(numbers[2]) : 1) {
                send(.leftMouseDown, clicks: click)
                send(.leftMouseUp, clicks: click)
            }
        case "drag" where numbers.count == 5:
            pointer = CGPoint(x: numbers[0], y: numbers[1])
            send(.leftMouseDown)
            script = SyntheticDrag(view: host, from: pointer, to: CGPoint(x: numbers[2], y: numbers[3]), duration: numbers[4] / 1000) { [weak self] in
                self?.pointer = $0
                self?.send(.leftMouseDragged)
            } done: { [weak self] in self?.send(.leftMouseUp) }
        case "osc" where numbers.count == 5:
            pointer = CGPoint(x: numbers[0], y: numbers[1])
            send(.leftMouseDown)
            script = SyntheticDrag(view: host, from: pointer, to: CGPoint(x: numbers[0] + numbers[2], y: numbers[1] + numbers[3]), duration: numbers[4], isWave: true) { [weak self] in
                self?.pointer = $0
                self?.send(.leftMouseDragged)
            } done: { [weak self] in self?.send(.leftMouseUp) }
        case "drop":
            let target = target(words)
            host.showDrop(target, label: target?.label())
        case "droptarget" where numbers.count == 2:
            let target = host.dropTarget(atWindowPoint: point(numbers[0], numbers[1]))
            host.showDrop(target, label: target?.label())
            log("drop target \(target.map { "\($0)" } ?? "-")")
        default: return false
        }
        return true
    }

    private var pointer = CGPoint.zero

    private func onDivider(_ index: Int, _ share: Double) -> CGPoint? {
        let dividers = host.dividerCentresInWindow, sheet = panel.sheetRectInWindow
        guard dividers.indices.contains(index) else { return nil }
        let divider = dividers[index]
        let x = divider.axis == .sideBySide ? divider.centre.x : divider.centre.x + (share - 0.5) * divider.length
        let y = divider.axis == .sideBySide ? divider.centre.y - (share - 0.5) * divider.length : divider.centre.y
        return CGPoint(x: x - sheet.minX, y: sheet.maxY - y)
    }

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        let sheet = panel.sheetRectInWindow
        return CGPoint(x: sheet.minX + x, y: sheet.maxY - y)
    }

    /// Goes to our window object only; the real pointer stays where it is.
    private func send(_ type: NSEvent.EventType, clicks: Int = 1) {
        guard let event = NSEvent.mouseEvent(
            with: type, location: point(pointer.x, pointer.y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: panel.panel.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: type == .leftMouseUp ? 0 : 1)
        else { return }
        panel.panel.sendEvent(event)
    }

    private func unescape(_ text: String) -> String {
        text.replacingOccurrences(of: "\\r", with: "\r").replacingOccurrences(of: "\\e", with: "\u{1b}").replacingOccurrences(of: "\\x03", with: "\u{3}")
    }

    // MARK: - Something to see through the glass

    private var backplateImage: String?

    private func showBackplate(_ shown: Bool) {
        guard shown, let path = backplateImage, let image = NSImage(contentsOfFile: path), let screen = panel.panel.screen ?? panel.targetScreen() else {
            backplate?.orderOut(nil)
            return
        }
        let plate = backplate ?? NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backplate = plate
        plate.isReleasedWhenClosed = false
        plate.ignoresMouseEvents = true
        plate.hidesOnDeactivate = false
        plate.level = .floating
        let view = NSImageView(image: image)
        view.imageScaling = .scaleAxesIndependently
        plate.contentView = view
        plate.setFrame(panel.panel.frame.insetBy(dx: -24, dy: -24).intersection(screen.frame), display: true)
        plate.order(.below, relativeTo: panel.panel.windowNumber)
    }
}

/// Moves a made-up pointer on the display's own clock.
@MainActor
final class SyntheticDrag: NSObject {
    private var link: CADisplayLink?
    private let from: CGPoint, to: CGPoint, duration: Double, isWave: Bool
    private let move: (CGPoint) -> Void, done: (() -> Void)?
    private let start = CACurrentMediaTime()

    init(view: NSView, from: CGPoint, to: CGPoint, duration: Double, isWave: Bool = false, move: @escaping (CGPoint) -> Void, done: (() -> Void)? = nil) {
        self.from = from
        self.to = to
        self.duration = duration
        self.isWave = isWave
        self.move = move
        self.done = done
        super.init()
        let link = view.displayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick() {
        let time = min(1, (CACurrentMediaTime() - start) / max(0.001, duration))
        let share = isWave ? 0.5 - 0.5 * cos(time * 2 * .pi) : time * time * (3 - 2 * time)
        move(CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share))
        guard time >= 1 else { return }
        link?.invalidate()
        link = nil
        done?()
    }
}


extension EngineTheme {
    /// A light theme for checking the controls on a bright sheet.
    static let paper = EngineTheme(name: "Paper", background: "FAFAF8", foreground: "383A42", cursor: "526FFF",
                                   palette: ["#383A42", "#CA1243", "#40803A", "#986801", "#2F6BD8", "#A626A4", "#0184BC", "#A0A1A7",
                                             "#696C77", "#E45649", "#50A14F", "#C18401", "#4078F2", "#B546B3", "#0997B3", "#202227"])
}
