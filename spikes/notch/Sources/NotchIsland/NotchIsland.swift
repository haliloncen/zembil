import AppKit

/// Events the island sends to its host (the preview wires them to tabs and the PTY).
public enum NotchEvent: Equatable, Sendable {
    /// Click on the notch, the card or a list row. `tab` is nil when nothing was shown (idle click).
    case open(tab: String?)
    /// Evet / Hayır on the waiting card or in the status-item menu.
    case answer(tab: String, yes: Bool)

    /// The ctl / log form: `open tab 3`, `open panel`, `answer 3 yes`.
    public var line: String {
        switch self {
        case .open(let tab?): return "open tab \(tab)"
        case .open(nil): return "open panel"
        case .answer(let tab, let yes): return "answer \(tab) \(yes ? "yes" : "no")"
        }
    }
}

/// Which displays get an island.
public enum DisplayPolicy: Equatable, Sendable {
    /// Notch island on notched displays, glass capsule on every other display.
    case auto
    /// Only displays with a notch.
    case notchOnly
    /// Every display shows the capsule, even the built-in one (simulates a Mac without a notch).
    case plainEverywhere
    /// Only `NSScreen.screens[index]`, in its natural kind.
    case screen(Int)
    /// Only `NSScreen.screens[index]`, forced to the capsule.
    case screenPlain(Int)
}

/// When the NSStatusItem fallback is shown in the main menu bar.
public enum StatusItemPolicy: String, Sendable {
    /// Whenever no notch island is on screen (lid closed, notchless Mac, forced plain).
    case auto
    case always
    case off
}

/// The notch status island of design B ("Yüzen cam"), reusable by the preview.
///
/// ```swift
/// let island = NotchIsland()
/// island.onEvent = { event in ... }           // .open(tab:), .answer(tab:yes:)
/// island.show(.busy, tab: "3", name: "pnpm test", progress: 0.66)
/// island.show(.waiting, tab: "4", name: "claude", text: "pnpm db:gecis --ortam test")
/// island.clear(tab: "3")
/// let m = island.morph(for: screen)           // start the body panel's drop from the notch
/// island.isPanelOpen = true                   // hides the island while the body panel is open
/// ```
@MainActor
public final class NotchIsland {
    public private(set) var model = NotchModel()
    public var onEvent: ((NotchEvent) -> Void)?
    /// Logs geometry rebuilds and other diagnostics (the spike prints them).
    public var onLog: ((String) -> Void)?

    /// Window level. Default `.mainMenu + 3` (27): above the menu bar (24) and the status level (25),
    /// below pop-up menus (101) so menus, IME candidate windows and the accent picker stay on top.
    public var level: NSWindow.Level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3) {
        didSet { presenters.forEach { $0.level = level } }
    }
    /// The key cap on the cards (the user's hot key; preview default F2).
    public var keyLabel = "F2" { didSet { render(animated: false) } }
    /// How long done / failed / waiting cards stay open before they shrink (design B: 5 s).
    public var cardSeconds: Double = 5
    public var displayPolicy: DisplayPolicy = .auto { didSet { rebuild(reason: "display policy") } }
    public var statusItemPolicy: StatusItemPolicy = .auto { didSet { updateStatusItem() } }
    /// Motion of the indeterminate ring (a new style shows with the next state change).
    public var spinner: SpinnerStyle {
        get { GlyphView.spinner }
        set { GlyphView.spinner = newValue }
    }
    /// Alpha of the idle hit rect over the camera housing.
    public var idleAlpha: CGFloat = 0.01 { didSet { presenters.forEach { $0.idleAlpha = idleAlpha; $0.applyIdleAlpha() } } }
    /// True while the body panel is open: the island draws nothing (the panel shows the same tabs).
    public var isPanelOpen = false { didSet { if oldValue != isPanelOpen { render(animated: true) } } }

    private(set) var presenters: [IslandPresenter] = []
    private var peek = false
    private var peekTask: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var statusItem: NSStatusItem?
    private let menuTarget = MenuTarget()

    public init() {
        menuTarget.island = self
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild(reason: "screen parameters") }
        })
        let wnc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            let reason = name == NSWorkspace.didWakeNotification ? "wake" : "screens wake"
            observers.append(wnc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.rebuild(reason: reason)
                    // Screens can report stale geometry right after wake; check once more, no repeating timer.
                    Task { @MainActor [weak self] in
                        try? await Task.sleep(for: .seconds(1.5))
                        self?.rebuild(reason: "wake +1.5 s")
                    }
                }
            })
        }
        rebuild(reason: "start")
    }

    /// Removes windows, the status item and observers.
    public func invalidate() {
        observers.forEach { NotificationCenter.default.removeObserver($0); NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.removeAll()
        presenters.forEach { $0.tearDown() }
        presenters.removeAll()
        peekTask?.cancel()
        if let s = statusItem { NSStatusBar.system.removeStatusItem(s) }
        statusItem = nil
    }

    // MARK: - API for the preview

    /// Sets a tab's state. `text` and `name` are untrusted program output: they are sanitised and capped here.
    /// `progress` is 0...1 (busy only); nil gives an indeterminate ring.
    public func show(_ state: NotchState, tab: String, name: String? = nil, text: String? = nil, progress: Double? = nil) {
        let key = StatusText.sanitize(tab, limit: 64)
        let before = model.items[key]
        let isNew = model.apply(state: state, tab: tab, name: name, text: text, progress: progress)
        if isNew { armPeek() }
        // Chatty progress (OSC 9;4 can arrive many times a second) redraws only when the whole percent changes.
        if !isNew, state != .idle, NotchModel.looksSame(before, model.items[key]) { return }
        render(animated: true)
    }

    public func clear(tab: String) {
        model.clear(tab: tab)
        if model.focus == nil || model.focus?.state == .busy { stopPeek() }
        render(animated: true)
    }

    public func clearAll() {
        model.clearAll()
        stopPeek()
        render(animated: true)
    }

    /// Where the body panel's drop animation should start on `screen` (default: the notched screen, else main).
    /// Returns the shape on screen now (busy ears, card) or the bare notch / capsule spot when idle.
    public func morph(for screen: NSScreen? = nil) -> NotchMorph? {
        let p: IslandPresenter?
        if let screen, let id = screen.displayID {
            p = presenters.first { $0.displayID == id }
        } else {
            p = presenters.first { $0.geometry.kind == .notch } ?? presenters.first
        }
        if let p {
            let g = p.geometry
            let l = p.layout.visible ? p.layout : IslandLayout.make(g.kind == .notch ? .none : .mini, geometry: g, focus: nil, listCount: 0)
            let frame = CGRect(x: g.centerX - l.width / 2, y: g.screenTop - l.top - l.height, width: l.width, height: l.height)
            return NotchMorph(kind: g.kind, frame: frame, bottomRadius: l.radius, topFillet: g.kind == .notch ? IslandLayout.filletRadius : 0, screenFrame: g.screenFrame, notchRect: g.notchRect)
        }
        // A screen without a presenter (policy excluded it): describe where it would be.
        guard let s = screen ?? NSScreen.main else { return nil }
        let g = Self.geometry(for: s, forcePlain: false)
        let l = IslandLayout.make(g.kind == .notch ? .none : .mini, geometry: g, focus: nil, listCount: 0)
        return NotchMorph(kind: g.kind, frame: CGRect(x: g.centerX - l.width / 2, y: g.screenTop - l.top - l.height, width: l.width, height: l.height), bottomRadius: l.radius, topFillet: g.kind == .notch ? IslandLayout.filletRadius : 0, screenFrame: g.screenFrame, notchRect: g.notchRect)
    }

    // MARK: - Geometry

    public static func geometry(for screen: NSScreen, forcePlain: Bool) -> ScreenGeometry {
        ScreenGeometry.make(frame: screen.frame, visibleFrame: screen.visibleFrame, safeTop: screen.safeAreaInsets.top, left: screen.auxiliaryTopLeftArea, right: screen.auxiliaryTopRightArea, forcePlain: forcePlain)
    }

    /// Rebuilds the windows from current NSScreen values. Called on screen changes and wake.
    /// Does nothing when every display still has the same geometry, so those notifications never flash the island.
    public func rebuild(reason: String) {
        var wanted: [(index: Int, id: CGDirectDisplayID, name: String, geometry: ScreenGeometry)] = []
        for (i, s) in NSScreen.screens.enumerated() {
            guard let id = s.displayID else { continue }
            let natural = Self.geometry(for: s, forcePlain: false)
            var forcePlain = false
            switch displayPolicy {
            case .auto: break
            case .notchOnly: if natural.kind != .notch { continue }
            case .plainEverywhere: forcePlain = true
            case .screen(let k): if k != i { continue }
            case .screenPlain(let k): if k != i { continue }; forcePlain = true
            }
            wanted.append((i, id, s.localizedName, forcePlain ? Self.geometry(for: s, forcePlain: true) : natural))
        }
        let same = wanted.count == presenters.count && zip(wanted, presenters).allSatisfy { w, p in w.id == p.displayID && w.index == p.screenIndex && w.geometry == p.geometry }
        if same {
            onLog?("rebuild(\(reason)): geometry unchanged on \(wanted.count) display(s), kept")
            return
        }
        presenters.forEach { $0.tearDown() }
        presenters.removeAll()
        for w in wanted {
            let g = w.geometry
            let p = IslandPresenter(displayID: w.id, screenIndex: w.index, geometry: g, level: level)
            p.idleAlpha = idleAlpha
            p.onHover = { [weak self] _, _ in self?.hoverChanged() }
            p.onClick = { [weak self] _ in self?.clicked() }
            p.onOpenRow = { [weak self] tab in self?.emit(.open(tab: tab)) }
            p.onAnswer = { [weak self] tab, yes in self?.answer(tab: tab, yes: yes) }
            presenters.append(p)
            onLog?("rebuild(\(reason)) screen \(w.index) id \(w.id) \(w.name): kind \(g.kind.rawValue) notch \(g.notchRect.map { "\($0)" } ?? "-") menuBar \(g.menuBarHeight) centerX \(g.centerX)")
        }
        render(animated: false)
    }

    // MARK: - Behaviour

    private func render(animated: Bool) {
        for p in presenters {
            p.update(model: model, peek: peek, suppressed: isPanelOpen, keyLabel: keyLabel, animated: animated)
        }
        updateStatusItem()
    }

    private func hoverChanged() {
        render(animated: true)
    }

    private var anyHover: Bool { presenters.contains { $0.hover } }

    private func armPeek() {
        peek = true
        peekTask?.cancel()
        let secs = cardSeconds
        peekTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(secs))
            guard !Task.isCancelled, let self else { return }
            if self.anyHover {
                self.armPeek()  // keep it open while the pointer is on it
                return
            }
            self.peek = false
            self.render(animated: true)
        }
    }

    private func stopPeek() {
        peek = false
        peekTask?.cancel()
        peekTask = nil
    }

    private func clicked() {
        let focus = isPanelOpen ? nil : model.focus
        if let f = focus, f.state == .done || f.state == .failed {
            // Opening the tab counts as seen.
            model.clear(tab: f.tab)
            stopPeek()
        }
        emit(.open(tab: focus?.tab))
        render(animated: true)
    }

    func answer(tab: String, yes: Bool) {
        if model.items[tab]?.state == .waiting {
            model.clear(tab: tab)
        }
        stopPeek()
        emit(.answer(tab: tab, yes: yes))
        render(animated: true)
    }

    private func emit(_ e: NotchEvent) {
        onEvent?(e)
    }

    // MARK: - Status item fallback

    private func updateStatusItem() {
        let notchShown = presenters.contains { $0.geometry.kind == .notch }
        let want: Bool
        switch statusItemPolicy {
        case .off: want = false
        case .always: want = true
        case .auto: want = !notchShown
        }
        if !want {
            if let s = statusItem { NSStatusBar.system.removeStatusItem(s) }
            statusItem = nil
            return
        }
        let item = statusItem ?? NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        let focus = model.focus
        if let b = item.button {
            b.image = GlyphImage.make(focus.map { GlyphKind($0) } ?? .term)
            b.imagePosition = .imageLeading
            b.title = focus?.shortValue ?? ""
            b.setAccessibilityLabel(focus.map { "\($0.title) \($0.name)" } ?? "Terminal")
        }
        item.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let active = model.active
        if active.isEmpty {
            menu.addItem(NSMenuItem(title: "Bekleyen iş yok", action: nil, keyEquivalent: ""))
        }
        for it in active {
            let title = it.text.isEmpty ? "\(it.name) — \(it.title)" : "\(it.name) — \(it.title): \(StatusText.sanitize(it.text, limit: 60))"
            let mi = NSMenuItem(title: title, action: #selector(MenuTarget.open(_:)), keyEquivalent: "")
            mi.target = menuTarget
            mi.representedObject = it.tab
            mi.image = GlyphImage.make(GlyphKind(it))
            menu.addItem(mi)
            if it.state == .waiting {
                for (label, yes) in [("Evet", true), ("Hayır", false)] {
                    let a = NSMenuItem(title: label, action: #selector(MenuTarget.answer(_:)), keyEquivalent: "")
                    a.target = menuTarget
                    a.indentationLevel = 1
                    a.representedObject = [it.tab, yes ? "yes" : "no"]
                    menu.addItem(a)
                }
            }
        }
        menu.addItem(.separator())
        let open = NSMenuItem(title: "Paneli aç", action: #selector(MenuTarget.openPanel(_:)), keyEquivalent: "")
        open.target = menuTarget
        menu.addItem(open)
        return menu
    }

    var statusItemVisible: Bool { statusItem != nil }
    var statusItemFrame: CGRect? { statusItem?.button?.window?.frame }

    fileprivate func menuOpen(tab: String?) {
        if let tab, let it = model.items[tab], it.state == .done || it.state == .failed { model.clear(tab: tab) }
        emit(.open(tab: tab))
        render(animated: true)
    }

    // MARK: - Testing hooks (ctl)

    /// Simulates the pointer entering / leaving the island on every screen.
    public func setHoverForTesting(_ h: Bool) {
        for p in presenters { p.setHoverForTesting(h) }
    }

    /// Same code path as a click on the island.
    public func clickForTesting() { clicked() }

    /// Same code path as pressing a card button.
    public func pressForTesting(yes: Bool) -> Bool {
        for p in presenters { if let b = p.buttons[yes ? "yes" : "no"] { b.performClick(); return true } }
        return false
    }

    public struct PresenterInfo: Sendable {
        public var screenIndex: Int
        public var displayID: CGDirectDisplayID
        public var geometry: ScreenGeometry
        public var view: IslandView
        public var layout: IslandLayout
        /// Frame of the drawing window (click-through unless a card is open), AppKit global.
        public var windowFrame: CGRect
        /// The areas that take clicks: the camera housing / capsule, plus the card while one is open.
        public var clickRects: [CGRect]
        public var windowNumber: Int
        public var onScreen: Bool
        public var shapeFrame: CGRect
    }

    public var presenterInfo: [PresenterInfo] {
        presenters.map {
            PresenterInfo(screenIndex: $0.screenIndex, displayID: $0.displayID, geometry: $0.geometry, view: $0.view, layout: $0.layout, windowFrame: $0.panel.frame, clickRects: $0.clickRects, windowNumber: $0.panel.windowNumber, onScreen: $0.isOnScreen, shapeFrame: $0.shapeFrameGlobal)
        }
    }

    public var statusItemInfo: (visible: Bool, frame: CGRect?) { (statusItemVisible, statusItemFrame) }
}

@MainActor
private final class MenuTarget: NSObject {
    weak var island: NotchIsland?

    @objc func open(_ sender: NSMenuItem) { island?.menuOpen(tab: sender.representedObject as? String) }
    @objc func openPanel(_ sender: NSMenuItem) { island?.menuOpen(tab: nil) }
    @objc func answer(_ sender: NSMenuItem) {
        guard let pair = sender.representedObject as? [String], pair.count == 2 else { return }
        island?.answer(tab: pair[0], yes: pair[1] == "yes")
    }
}

extension NSScreen {
    public var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}
