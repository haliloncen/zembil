import AppKit
import EngineKit
import PanelKit
import PtyKit

/// Every tab's surface at the full grid size; hidden tabs stay mounted.
final class SurfaceHost: NSView {
    override func layout() {
        super.layout()
        subviews.forEach { $0.frame = bounds }
    }
}

@MainActor
final class DemoApp: NSObject, NSApplicationDelegate {
    private(set) var tabs: [EngineTab] = []
    private(set) var selected = 0
    private(set) var panel: BodyPanelController!
    private(set) var engine: EngineKitController!
    let host = SurfaceHost()
    let watch = FrameWatch()
    private let tabCount: Int
    private var control: DemoControl?
    private var guardTimer: Timer?
    private static let started = CACurrentMediaTime()

    init(tabCount: Int) {
        self.tabCount = tabCount
        super.init()
    }

    static func log(_ text: String) { print(String(format: "[%9.3f] ", CACurrentMediaTime() - started) + text) }

    func applicationDidFinishLaunching(_: Notification) {
        let theme = EngineTheme.wombat
        engine = EngineAppearance.makeController(theme: theme)
        panel = BodyPanelController(content: host, theme: PanelTheme(background: UInt32(theme.background, radix: 16) ?? 0, isDark: true))
        panel.log = { Self.log($0) }
        panel.gridSize = { [weak self] in self?.current?.grid }
        panel.onSizeChange = { preset, size, finished in
            if finished, let size { Self.log(String(format: "size %@ %.1f %.1f at %.1f %.1f", preset.rawValue, size.width, size.height, size.place, size.drop)) }
        }
        watch.log = { Self.log($0) }
        panel.focusView = { [weak self] in self?.current?.view }
        panel.onWillShow = { [weak self] in
            self?.applyVisibility(onScreen: true)
            self?.armGuard()
        }
        panel.onSettled = { [weak self] shown in
            guard !shown else { return }
            self?.applyVisibility(onScreen: false)
            self?.guardTimer?.invalidate()
        }
        panel.sheet.chrome.onNewTab = { [weak self] in self?.newTab() }
        panel.sheet.chrome.tabStrip.onSelect = { [weak self] in self?.select($0) }
        panel.sheet.chrome.tabStrip.onClose = { [weak self] in self?.close($0) }
        control = DemoControl(app: self)
        for _ in 0 ..< tabCount { newTab() }
        select(0)
        Self.log("ready pid=\(getpid())")
    }

    func applicationWillTerminate(_: Notification) { tabs.forEach { $0.close() } }

    var current: EngineTab? { tabs.indices.contains(selected) ? tabs[selected] : nil }

    /// docs/v2.md: visible windows at most 60 s at a time.
    private func armGuard() {
        guardTimer?.invalidate()
        guardTimer = Timer.scheduledTimer(withTimeInterval: 55, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                Self.log("guard: hiding after 55 s")
                self?.panel.hide()
            }
        }
    }

    private func applyVisibility(onScreen: Bool) {
        for (i, tab) in tabs.enumerated() {
            tab.view.isHidden = i != selected
            tab.isSurfaceVisible = i == selected && onScreen
        }
    }

    func newTab() {
        do {
            let integration = try ZshIntegration.install(in: ZshIntegration.defaultDirectory)
            let tab = try EngineTab(controller: engine, launch: .loginZsh(integrationDirectory: integration))
            tabs.append(tab)
            tab.view.frame = host.bounds
            host.addSubview(tab.view)
            tab.onCellSizeChange = { [weak self] in self?.takeCellSize() }
            select(tabs.count - 1)
        } catch { Self.log("new tab failed: \(error)") }
    }

    func select(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        selected = index
        applyVisibility(onScreen: panel.isVisible)
        takeCellSize()
        let titles = ["katalog", "pnpm test", "pnpm dev", "ajan · para-birimi", "isci.log"]
        let items = tabs.indices.map { i in
            TabItem(titles[i % titles.count], accessory: i == 1 ? .text("%68") : i == 2 ? .unread : i == 3 ? .waiting("bekliyor") : .none)
        }
        panel.sheet.chrome.tabStrip.update(items, selected: index)
    }

    func close(_ index: Int) {
        guard tabs.count > 1, tabs.indices.contains(index) else { return }
        tabs.remove(at: index).close()
        select(min(index, tabs.count - 1))
    }

    private func takeCellSize() {
        if let cell = current?.cellSize { panel.cellSize = cell }
    }

    func setTheme(_ name: String) -> Bool {
        guard let theme = DemoThemes.all[name] else { return false }
        EngineAppearance.apply(theme: theme.engine, to: engine)
        panel.setTheme(theme.panel)
        return true
    }

    func setFont(size: Float, lineHeight: Double, family: String) {
        EngineAppearance.apply(font: EngineFont(family: family, size: size, lineHeight: lineHeight), to: engine)
        DispatchQueue.main.async { Self.log("font \(family) \(size) × \(lineHeight): cell \(self.current?.cellSize ?? .zero)") }
    }

    func setMainThreadDraws(_ on: Bool) { EngineAppearance.drawsOnMainThread = on }

    // MARK: edges, through the real mouse handlers

    func point(on grip: PanelGrip) -> CGPoint {
        let r = panel.restingRect
        // The empty part of the top bar lies left of the tools.
        guard case let .edge(edge) = grip else { return CGPoint(x: r.maxX - 190, y: r.maxY - 26) }
        let x = !edge.movesWidth ? r.midX + 120 : edge.isLeft ? r.minX + 5 : r.maxX - 5
        let y = !edge.movesHeight ? r.midY : edge.isTop ? r.maxY - 5 : r.minY + 5
        // A corner is held a little inside, where the sheet is not yet round.
        let round: CGFloat = edge.movesWidth && edge.movesHeight ? 22 : 0
        return CGPoint(x: x, y: y + (edge.isTop ? -round : round))
    }

    func hover(_ name: String?, edge: ResizeEdge?) {
        let r = panel.restingRect
        let p = name == nil ? CGPoint(x: r.midX, y: r.minY - 60) : edge.map { point(on: .edge($0)) } ?? CGPoint(x: r.midX, y: r.midY)
        panel.sendPull(.mouseMoved, at: p)
    }

    private var pullTimer: Timer?

    /// Takes an edge or the panel, moves in an ease-in-out, lets go. Events come at 120 Hz like from a real pointer.
    func pull(_ grip: PanelGrip, by d: CGVector, seconds: Double, option: Bool = false) {
        let from = point(on: grip), begun = CACurrentMediaTime()
        panel.sendPull(.mouseMoved, at: from)
        watched("pull") {}
        panel.sendPull(.leftMouseDown, at: from)
        pullTimer?.invalidate()
        let timer = Timer(timeInterval: 1 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let t = min(1, (CACurrentMediaTime() - begun) / max(0.01, seconds)), s = t * t * (3 - 2 * t)
                self.panel.sendPull(.leftMouseDragged, at: CGPoint(x: from.x + d.dx * s, y: from.y + d.dy * s), modifiers: option ? .option : [])
                if t >= 1 {
                    self.pullTimer?.invalidate()
                    self.panel.sendPull(.leftMouseUp, at: CGPoint(x: from.x + d.dx, y: from.y + d.dy))
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        pullTimer = timer
    }

    /// Opens or closes under the eyes of the frame watch.
    func watched(_ label: String, _ action: () -> Void) {
        let screen = panel.targetScreen() ?? NSScreen.screens[0]
        watch.arm(label, screen: screen, progress: { [unowned self] in panel.progress }, isDone: { [unowned self] in
            panel.wantShown ? panel.progress == 1 && !panel.isMoving : !panel.isVisible
        }, extra: { [unowned self] in
            let m = ProcessMemory.current()
            return "primed=\(panel.primedMs) footprint=\((m?.physFootprintBytes ?? 0) >> 20)"
        })
        action()
    }

    func show(key: Bool) {
        if key {
            let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            guard idle >= 120 else { return Self.log("refused: the owner was active \(Int(idle)) s ago, no keyboard") }
        }
        watched(key ? "show-key" : "show") { panel.show(makeKey: key) }
    }
}
