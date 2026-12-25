import AppKit
import ToolKit

/// Events the island sends to its host (the preview wires them to tabs and the PTY).
public enum NotchEvent: Equatable, Sendable {
    /// Click on the notch, the card or a list row. `tab` is nil when nothing was shown (idle click).
    case open(tab: String?)
    /// Evet / Hayır on the waiting card or in the status-item menu.
    case answer(tab: String, yes: Bool)
    /// A pill of a notice's card (`NotchItem.actions`): which notice, which pill.
    case action(tab: String, id: String)

    /// The ctl / log form: `open tab 3`, `open panel`, `answer 3 yes`.
    public var line: String {
        // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
        switch self {
        case .open(let tab?): return "open tab \(tab)"
        case .open(nil): return "open panel"
        case .answer(let tab, let yes): return "answer \(tab) \(yes ? "yes" : "no")"
        case .action(let tab, let id): return "action \(tab) \(id)"
        // l10n-scan: on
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
    /// The items changed (the host draws its own status item from `model`).
    public var onChange: (() -> Void)?
    /// Logs geometry rebuilds and other diagnostics (the spike prints them).
    public var onLog: ((String) -> Void)?

    /// Window level. Default `.mainMenu + 3` (27): above the menu bar (24) and the status level (25),
    /// below pop-up menus (101) so menus, IME candidate windows and the accent picker stay on top.
    public var level: NSWindow.Level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3) {
        didSet { presenters.forEach { $0.level = level }; play.catchLevel = level }
    }
    /// The key cap on the cards (the user's hot key, default F1); empty leaves the cap out (a key that is not ours).
    public var keyLabel = "F1" { didSet { render(animated: false) } }
    /// Offers Evet / Hayır on the waiting card. Off until the accept and reject keys of Claude Code's permission
    /// prompt have been seen live; the card then shows one "Sekmeyi aç" button.
    public var answersEnabled = false { didSet { render(animated: false) } }
    /// How long done / failed / waiting cards stay open before they shrink (design B: 5 s). 0: they never open by themselves.
    public var cardSeconds: Double = 5
    /// Work shorter than this never shows: `busy` waits that long before it appears, and a result that comes earlier is
    /// dropped with it. Results of tabs that never reported `busy` and questions always show. 0: everything shows at once.
    public var minimumSeconds: Double = 0
    /// Hovering opens the cards and the list of running work.
    public var hoverDetails = true { didSet { if hoverDetails != oldValue { render(animated: true) } } }
    /// A line under the hover list that is about no tab, such as the active Claude account (AccountViewKit draws it);
    /// nil: none. The island lays it out `listFootHeight` high at the list's width and calls `onListFoot` when it is clicked.
    public var listFoot: NSView? { didSet { if listFoot !== oldValue { render(animated: true) } } }
    public nonisolated static let listFootHeight: CGFloat = 30
    /// The foot line was clicked; where it is on screen (AppKit global), for a menu to hang from.
    public var onListFoot: ((CGRect) -> Void)?
    /// Show tab states at all. Off: the island keeps only the mascot.
    public var showsStatus = true { didSet { if showsStatus != oldValue { stopPeek(); render(animated: true) } } }
    /// Displays without a notch get a capsule in the menu bar.
    // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
    public var capsuleWithoutNotch = true { didSet { if capsuleWithoutNotch != oldValue { rebuild(reason: "capsule setting") } } }
    // l10n-scan: on

    /// The creature at the notch, the bat unless told otherwise; nil: none. With several displays it lives on the one with the
    /// notch; in the capsules of the others a quieter one is at work while there is something to report.
    public var mascot: MascotKind? = .standard { didSet { if mascot != oldValue { placeMascot() } } }
    /// Where a mascot that can hang (`MascotKind.canHangBelow`: the bat) stays: under the notch or in an ear beside it.
    /// The others have their ear either way, and so has the bat on a display without a notch.
    public var mascotPlace: MascotPerch = .below {
        didSet {
            guard mascotPlace != oldValue, let home, mascot?.canHangBelow == true else { return }
            watch.stop()
            home.setMascot(nil)
            self.home = nil
            placeMascot()
        }
    }
    public var mascotEnergy: MascotEnergy = .normal { didSet { resident?.energy = mascotEnergy; guests.values.forEach { $0.energy = mascotEnergy.quieter }; configurePlay() } }
    // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
    public var displayPolicy: DisplayPolicy = .auto { didSet { rebuild(reason: "display policy") } }
    // l10n-scan: on
    public var statusItemPolicy: StatusItemPolicy = .auto { didSet { updateStatusItem() } }
    /// Motion of the indeterminate ring (a new style shows with the next state change).
    public var spinner: SpinnerStyle {
        get { GlyphView.spinner }
        set { GlyphView.spinner = newValue }
    }
    /// Alpha of the idle hit rect over the camera housing.
    public var idleAlpha: CGFloat = 0.01 { didSet { presenters.forEach { $0.idleAlpha = idleAlpha; $0.applyIdleAlpha() } } }
    /// True while the body panel is open: the island draws nothing (the panel shows the same tabs).
    public var isPanelOpen = false {
        didSet {
            guard oldValue != isPanelOpen else { return }
            // What hangs below the notch makes way for the panel first.
            watch.panelOpen = isPanelOpen
            if isPanelOpen { play.interrupt(); stroll.interrupt(); mascotMenu.close() }
            render(animated: true)
            if !(isPanelOpen && watch.isRunning) { resident?.handle(.panel(open: isPanelOpen)) }
        }
    }

    /// Where the body panel lies on screen while it is open (AppKit global); nil: not known. A pointer at work in it does
    /// not count as one about to use the menu bar, so the creature in an ear may stroll above it.
    public var panelFrame: (() -> CGRect?)?

    private(set) var presenters: [IslandPresenter] = []
    private var peek = false
    /// A result nobody opens a card for is put into words in the capsule for a moment.
    private var telling = false
    private static let tellingSeconds = 5.0
    private var peekTask: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var statusItem: NSStatusItem?
    private let menuTarget = MenuTarget()
    /// Busy tabs that have not lasted `minimumSeconds` yet.
    private var short = ShortWork()
    private var heldShow: [String: (Double?) -> Void] = [:]
    private var earlyTask: Task<Void, Never>?
    /// The living mascot and the presenter it lives with.
    var resident: MascotView?
    weak var home: IslandPresenter?
    private let environment = MascotEnvironment()
    var toldStatus: NotchState = .idle
    private var mascotHover = false
    /// Mascots in the capsules of the other displays.
    private var guests: [CGDirectDisplayID: MascotView] = [:]
    /// The one pending step of the running times on show.
    private var clock: Timer?
    /// Menu bar heights seen so far: a full-screen app takes the bar away, and the island should not jump for that.
    private var bars: [CGDirectDisplayID: CGFloat] = [:]
    /// Keeps the hanging mascot out of the way of the pointer, the panel and window buttons.
    let watch = PerchWatch()
    /// The mascot's game with the pointer.
    let play = MascotPlay()
    private var stroked = false
    /// What the watch wanted while the creature was out playing.
    var heldTuck: (up: Bool, spot: CGFloat)?
    /// Its strolls along the menu bar (Oyuncu often, Normal now and then, and when asked).
    let stroll = MascotStroll()
    /// Its small menu, on a right click.
    let mascotMenu = MascotMenu()
    /// The creature goes out to play only from a home display whose menu bar shows right now (one fresh look).
    static func playMayGoOut(home: CGDirectDisplayID?, menuBarHidden: (CGDirectDisplayID) -> Bool) -> Bool {
        guard let home else { return false }
        return !menuBarHidden(home)
    }
    /// The pointer as the perch watch, the game and the strolls hear it, shared.
    let pointer = PointerWatch()

    public init() {
        watch.edge = { [weak self] in self?.home?.perchEdge }
        watch.onChange = { [weak self] up, spot in
            guard let self else { return }
            // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
            onLog?("mascot \(up ? "up (\(watch.reason))" : "down at \(Int(spot))")")
            // l10n-scan: on
            if play.isOut || stroll.isOut { heldTuck = (up, spot); return }
            home?.tuckMascot(up, spot: spot)
        }
        // The eyes follow the pointer through the game's listener (`MascotPlay`), for every creature in every place.
        menuTarget.island = self
        environment.onPause = { [weak self] reason, on in
            self?.mascotPause(reason, on)
            self?.updateSeen()
        }
        environment.onMenuBar = { [weak self] id, hidden in self?.menuBarChanged(id, hidden) }
        environment.onDisplayOptions = { [weak self] in
            self?.presenters.forEach { ($0 as? CapsulePresenter)?.matchSettings() }
            self?.render(animated: false)
        }
        play.onLog = { [weak self] in self?.onLog?($0) }
        play.onStroke = { [weak self] on in self?.stroked = on; self?.hoverChanged() }
        play.onHome = { [weak self] in
            guard let self, let held = heldTuck else { return }
            heldTuck = nil
            home?.tuckMascot(held.up, spot: held.spot)
        }
        play.blocks = { [weak self] in self?.playBlocks() ?? [.hidden] }
        play.onMenu = { [weak self] point in self?.openMascotMenu(at: point) }
        play.onOpen = { [weak self] in self?.clicked() }
        // Where the island takes clicks itself (the capsule around its creature), no catcher is needed.
        play.islandTakes = { [weak self] r in self?.home?.clickRects.contains { $0.contains(CGPoint(x: r.midX, y: r.midY)) } ?? false }
        play.catchLevel = level
        mascotMenu.onChoose = { [weak self] item in self?.chose(item) }
        mascotMenu.onShowing = { [weak self] open in self?.watch.menuOpen = open }
        // A full-screen app may hide the menu bar without a word: one look before it goes out.
        play.mayGoOut = { [weak self] in
            guard let self else { return false }
            return Self.playMayGoOut(home: home?.displayID, menuBarHidden: environment.isMenuBarHidden)
        }
        sharePointer()
        wireStroll()
        environment.onConditions = { [weak self] in
            guard let self else { return }
            resident?.setConditions(lowPower: environment.lowPower, reduceMotion: environment.reduceMotion)
            configurePlay()
        }
        observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: nil, queue: .main) { [weak self] note in
            let window = note.object as? NSWindow
            MainActor.assumeIsolated { self?.occlusionChanged(window) }
        })
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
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
            // l10n-scan: on
    }

    /// Removes windows, the status item and observers.
    public func invalidate() {
        observers.forEach { NotificationCenter.default.removeObserver($0); NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.removeAll()
        presenters.forEach { $0.tearDown() }
        presenters.removeAll()
        resident = nil
        guests.removeAll()
        clock?.invalidate()
        clock = nil
        watch.stop()
        play.attach(nil, hangs: false, housing: false)
        stroll.attach(nil)
        environment.invalidate()
        earlyTask?.cancel()
        heldShow.removeAll()
        peekTask?.cancel()
        if let s = statusItem { NSStatusBar.system.removeStatusItem(s) }
        statusItem = nil
    }

    // MARK: - API for the preview

    /// Sets a tab's state. `text` and `name` are untrusted program output: they are sanitised and capped here.
    /// `progress` is 0...1 (busy only); nil gives an indeterminate ring.
    /// - Parameters:
    ///   - what: what runs or ran, in as few words as there are ("pnpm test", "Claude Code"), for the capsule
    ///   - elapsed: seconds since the work began, if the caller knows better than "since it was first reported"; for a result, how long it took
    ///   - mark: the tool at work (`ToolKit`); `status`: its state in a few words, for the capsule
    ///   - actions: pills of a done or failed notice (`NotchItem.actions`); a press comes back as `NotchEvent.action`
    public func show(_ state: NotchState, tab: String, name: String? = nil, text: String? = nil, progress: Double? = nil, headline: String? = nil,
                     what: String? = nil, elapsed: Double? = nil, mark: ToolMark? = nil, status: String? = nil, actions: [NotchAction] = []) {
        let key = StatusText.sanitize(tab, limit: 64)
        let began = elapsed.map { RunClock.now - max(0, $0) } ?? short.start(key)
        if holdBack(state, key, { [weak self] held in
            self?.apply(state, tab: tab, name: name, text: text, progress: progress, headline: headline, what: what, started: elapsed == nil ? held : began, mark: mark,
                        status: status, actions: actions)
        }) { return }
        apply(state, tab: tab, name: name, text: text, progress: progress, headline: headline, what: what, started: began, mark: mark, status: status, actions: actions)
    }

    private func apply(_ state: NotchState, tab: String, name: String?, text: String?, progress: Double?, headline: String?, what: String?, started: Double?,
                       mark: ToolMark?, status: String?, actions: [NotchAction]) {
        let key = StatusText.sanitize(tab, limit: 64)
        let before = model.items[key]
        let isNew = model.apply(state: state, tab: tab, name: name, text: text, progress: progress, headline: headline, what: what, started: started,
                                mark: mark, status: status, actions: actions)
        // A full-screen app can take the menu bar away without a word.
        if before?.state != state { environment.checkMenuBars() }
        if isNew { armPeek() }
        // Chatty progress (OSC 9;4 can arrive many times a second) redraws only when the whole percent changes.
        if !isNew, state != .idle, NotchModel.looksSame(before, model.items[key]) { return }
        render(animated: true, fresh: isNew)
    }

    /// `minimumSeconds`: keeps short work away from the island. Returns true when this report must not show now.
    private func holdBack(_ state: NotchState, _ key: String, _ show: @escaping (Double?) -> Void) -> Bool {
        short.minimum = minimumSeconds
        guard short.holds(state, key, now: RunClock.now, shown: model.items[key]?.state) else {
            heldShow[key] = nil
            return false
        }
        if state == .busy {
            heldShow[key] = show
            armEarly()
            // A result that is still on the island has been seen by now or is old news: new work replaces it.
            if model.items[key] != nil { model.clear(tab: key); render(animated: true) }
        } else {
            heldShow[key] = nil
        }
        return true
    }

    private func armEarly() {
        earlyTask?.cancel()
        guard let due = short.nextDue else { return }
        earlyTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(max(0, due - RunClock.now)), tolerance: .milliseconds(100))
            guard !Task.isCancelled, let self else { return }
            let since = heldShow.keys.reduce(into: [String: Double]()) { $0[$1] = self.short.start($1) }
            for key in self.short.due(now: RunClock.now) { self.heldShow.removeValue(forKey: key)?(since[key]) }
            self.armEarly()
        }
    }

    public func clear(tab: String) {
        let key = StatusText.sanitize(tab, limit: 64)
        short.forget(key)
        heldShow[key] = nil
        model.clear(tab: tab)
        if model.focus == nil || model.focus?.state == .busy { stopPeek() }
        render(animated: true)
    }

    public func clearAll() {
        short = ShortWork()
        heldShow.removeAll()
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
            // The mascot's ear stays where it is while the panel drops, so it is not part of the start shape.
            let shown = p.layout.visible && ![.perch, .nudge].contains(p.mascotAtHome ? p.view : .none)
            let l = shown ? p.layout : IslandLayout.make(g.kind == .notch ? .none : .mini, geometry: g, focus: nil, listCount: 0)
            let frame = l.shapeFrame(in: g)
            return NotchMorph(kind: g.kind, frame: frame, bottomRadius: l.radius, topFillet: g.kind == .notch ? IslandLayout.filletRadius : 0, screenFrame: g.screenFrame, notchRect: g.notchRect)
        }
        // A screen without a presenter (policy excluded it): describe where it would be.
        guard let s = screen ?? NSScreen.main else { return nil }
        let g = Self.geometry(for: s, forcePlain: false)
        let l = IslandLayout.make(g.kind == .notch ? .none : .mini, geometry: g, focus: nil, listCount: 0)
        return NotchMorph(kind: g.kind, frame: CGRect(x: g.centerX - l.width / 2, y: g.screenTop - l.top - l.height, width: l.width, height: l.height), bottomRadius: l.radius, topFillet: g.kind == .notch ? IslandLayout.filletRadius : 0, screenFrame: g.screenFrame, notchRect: g.notchRect)
    }

    // MARK: - Geometry

    /// An app has this display for itself, in full screen or with the menu bar hidden. For the terminal panel, which leaves no
    /// edge there; asked while it is out.
    public static func isFullScreen(on display: CGRect) -> Bool { MascotEnvironment.isTakenByAnApp(display) }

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
            case .auto: if natural.kind == .plain, !capsuleWithoutNotch { continue }
            case .notchOnly: if natural.kind != .notch { continue }
            case .plainEverywhere: forcePlain = true
            case .screen(let k): if k != i { continue }
            case .screenPlain(let k): if k != i { continue }; forcePlain = true
            }
            var g = forcePlain ? Self.geometry(for: s, forcePlain: true) : natural
            if g.kind == .plain, let bar = menuBarForTesting { g.menuBarHeight = bar }
            if g.menuBarHeight > 0 { bars[id] = g.menuBarHeight } else if let bar = bars[id], MascotEnvironment.isFullScreen(on: g.screenFrame) { g.menuBarHeight = bar }
            wanted.append((i, id, s.localizedName, g))
        }
        let same = wanted.count == presenters.count && zip(wanted, presenters).allSatisfy { w, p in w.id == p.displayID && w.index == p.screenIndex && w.geometry == p.geometry }
        if same {
            // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
            onLog?("rebuild(\(reason)): geometry unchanged on \(wanted.count) display(s), kept")
            // l10n-scan: on
            return
        }
        watch.stop()
        home?.setMascot(nil)
        home = nil
        guests.removeAll()
        presenters.forEach { $0.tearDown() }
        presenters.removeAll()
        for w in wanted {
            let g = w.geometry
            let p = g.kind == .notch ? IslandPresenter(displayID: w.id, screenIndex: w.index, geometry: g, level: level)
                : CapsulePresenter(displayID: w.id, screenIndex: w.index, geometry: g, level: level)
            p.idleAlpha = idleAlpha
            p.onHover = { [weak self] _, _ in self?.hoverChanged() }
            p.onClick = { [weak self] _ in self?.clicked() }
            p.onRightClick = { [weak self] p in self?.rightClicked(p) ?? false }
            p.onOpenRow = { [weak self] tab in self?.emit(.open(tab: tab)) }
            p.onAnswer = { [weak self] tab, yes in self?.answer(tab: tab, yes: yes) }
            p.onAction = { [weak self] tab, id in self?.act(tab: tab, id: id) }
            p.onFoot = { [weak self] rect in self?.onListFoot?(rect) }
            presenters.append(p)
            // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
            onLog?("rebuild(\(reason)) screen \(w.index) id \(w.id) \(w.name): kind \(g.kind.rawValue) notch \(g.notchRect.map { "\($0)" } ?? "-") menuBar \(g.menuBarHeight) centerX \(g.centerX)")
            // l10n-scan: on
        }
        environment.displays = presenters.map { .init(id: $0.displayID, frame: $0.geometry.screenFrame, menuBarHeight: $0.geometry.menuBarHeight, hasNotch: $0.geometry.kind == .notch) }
        for p in presenters { (p as? CapsulePresenter)?.isBarHidden = environment.isMenuBarHidden(p.displayID) }
        updateSeen()
        placeMascot(animated: false)
    }

    // MARK: - Behaviour

    private func render(animated: Bool, fresh: Bool = false) {
        let scene = IslandScene(model: showsStatus ? model : NotchModel(), peek: peek, telling: telling, suppressed: isPanelOpen, keyLabel: keyLabel, answers: answersEnabled, details: hoverDetails, foot: listFoot)
        for p in presenters { p.update(scene, animated: animated) }
        armClock()
        watch.edgeMoved()
        play.homeMoved()
        updateStatusItem()
        tellMascot(fresh: fresh)
        onChange?()
    }

    private func hoverChanged() {
        render(animated: true)
        for p in presenters { if let guest = guests[p.displayID] { guest.handle(.pointer(over: p.hover)) } }
        let over = home?.hover ?? false || stroked
        if over != mascotHover {
            mascotHover = over
            resident?.handle(.pointer(over: over))
        }
    }

    // MARK: - Mascot

    /// A live character for the settings picker. Transparent: put it on something dark. With a `state` it acts that state.
    public static func mascotPreview(_ kind: MascotKind, size: CGSize) -> NSView {
        mascotPreview(kind, size: size, state: .idle)
    }

    public static func mascotPreview(_ kind: MascotKind, size: CGSize, state: NotchState, energy: MascotEnergy = .playful) -> NSView {
        MascotPreviewView(kind: kind, size: size, state: state, energy: energy)
    }

    /// Puts the mascot on the display with the notch, else on the first capsule; creates or removes it as needed.
    private func placeMascot(animated: Bool = true) {
        let place = presenters.first { $0.geometry.kind == .notch } ?? presenters.first
        placeGuests(besides: place)
        guard let kind = mascot, let place else {
            watch.stop()
            play.attach(nil, hangs: false, housing: false)
            stroll.attach(nil)
            home?.setMascotAtHome(false)
            render(animated: animated)
            home?.setMascot(nil)
            home = nil
            resident = nil
            return
        }
        if resident?.kind != kind {
            let creature = make(kind, for: place, energy: mascotEnergy)
            creature.onGesture = { [weak self] in self?.onLog?("mascot \(kind.rawValue): \($0)") }
            creature.onWake = { [weak self] in self?.stroll.wake() ?? false }
            creature.mayMove = { [weak self] in
                guard let self, let home else { return true }
                if environment.isMenuBarHidden(home.displayID) { return false }
                guard watch.isRunning else { return true }
                watch.look()
                watch.apply()
                return !watch.away
            }
            resident = creature
            toldStatus = .idle
            mascotHover = false
        }
        if home !== place { home?.setMascot(nil); home = place }
        place.perch = mascotPlace
        (place as? CapsulePresenter)?.isHome = true
        home?.setMascot(resident)
        home?.setMascotAtHome(!environment.isMenuBarHidden(place.displayID))
        render(animated: animated)
        watchPerch()
        play.attach(playEnabledForTesting ? resident : nil, hangs: home?.mascotHangs ?? false, housing: home?.geometry.kind == .notch)
        stroll.attach(resident)
        configurePlay()
    }

    private func configurePlay() {
        play.configure(energy: mascotEnergy, lowPower: environment.lowPower, reduceMotion: environment.reduceMotion)
        stroll.configure(energy: mascotEnergy, lowPower: environment.lowPower, reduceMotion: environment.reduceMotion)
    }

    /// What the island knows that keeps the creature from playing.
    private func playBlocks() -> PlayDirector.Blocks {
        Self.playBlocks(panelOpen: isPanelOpen, told: toldStatus, view: home?.view ?? .none, seen: home?.mascotAtHome == true && !stroll.isOut)
    }

    /// A question, a card or a list keeps it from playing (`busy`); the narrow ears of running work only from starting a game
    /// itself (`working`): one asked for from its menu goes on. `seen`: at home and to be seen. Pure.
    nonisolated static func playBlocks(panelOpen: Bool, told: NotchState, view: IslandView, seen: Bool) -> PlayDirector.Blocks {
        var b: PlayDirector.Blocks = []
        if panelOpen { b.insert(.panel) }
        if told == .waiting || ![IslandView.none, .perch, .nudge, .mini].contains(view) { b.insert(.busy) } else if view == .mini { b.insert(.working) }
        if !seen { b.insert(.hidden) }
        return b
    }

    /// What a game asked for from the menu does not mind: running work, and the open panel unless the creature hangs where the
    /// panel drops (the bat under the notch). Ear creatures play above the panel, as they stroll there.
    nonisolated static func inviteForgives(hangs: Bool) -> PlayDirector.Blocks {
        hangs ? [.working] : [.working, .panel]
    }

    private func make(_ kind: MascotKind, for place: IslandPresenter, energy: MascotEnergy) -> MascotView {
        let backing = NSScreen.screens.first { $0.displayID == place.displayID }?.backingScaleFactor ?? 2
        let creature = MascotView(kind: kind, energy: energy, backing: backing, sharpness: 2)
        creature.pointerOffset = { [weak self, weak creature] in
            guard let c = self?.presenters.first(where: { $0.mascot === creature })?.mascotCenter else { return nil }
            let m = NSEvent.mouseLocation
            return (m.x - c.x, c.y - m.y)
        }
        return creature
    }

    /// Every other capsule gets a mascot of its own: the same character, in a quieter mood.
    private func placeGuests(besides home: IslandPresenter?) {
        for p in presenters where p !== home {
            guard let p = p as? CapsulePresenter else { continue }
            p.isHome = false
            guard guests[p.displayID]?.kind != mascot || mascot == nil else { continue }
            guests[p.displayID] = nil
            p.setMascot(nil)
            guard let kind = mascot else { continue }
            let guest = make(kind, for: p, energy: mascotEnergy.quieter)
            let id = p.displayID
            guest.mayMove = { [weak self] in !(self?.environment.isMenuBarHidden(id) ?? false) }
            guests[id] = guest
            p.setMascot(guest)
            p.setMascotAtHome(true)
            let state = showsStatus ? model.focus?.state ?? .idle : .idle
            if state != .idle { guest.handle(.status(state, fresh: false)) }
        }
    }

    /// The watch runs only while something hangs there to be seen.
    private func watchPerch() {
        if home?.perchEdge != nil { watch.start() } else { watch.stop() }
    }

    /// Passes on what the island is about. `fresh`: an event, not a redraw.
    private func tellMascot(fresh: Bool) {
        let state = showsStatus ? model.focus?.state ?? .idle : .idle
        guard state != toldStatus || (fresh && state != .busy && state != .idle) else { return }
        toldStatus = state
        // Whatever it plays, news wins: a question, a result, an error. Work that starts or stops is no news; a game or a
        // stroll goes on (the owner's strolls were called back by tabs going busy).
        if Self.isNews(state) {
            play.interrupt()
            stroll.interrupt()
            mascotMenu.close()
        }
        resident?.handle(.status(state, fresh: fresh))
        guests.values.forEach { $0.handle(.status(state, fresh: fresh)) }
    }

    private func mascotPause(_ reason: MascotBrain.Pause, _ on: Bool) {
        guard let resident else { return }
        onLog?("mascot \(on ? "pauses" : "resumes"): \(reason.rawValue)")
        // Nobody sees it any more (full screen, displays asleep, locked): home at once, not by the way back.
        if on { play.interrupt(now: true); stroll.interrupt(now: true); mascotMenu.close(animated: false); resident.pause(reason) } else { resident.resume(reason) }
    }

    /// What calls a game or a stroll home: news, not work that starts or ends quietly.
    nonisolated static func isNews(_ state: NotchState) -> Bool { state == .waiting || state == .failed || state == .done }

    // MARK: - The creature's menu

    /// What its menu offers now, and why the rest is not offered: a stroll when it could set out at once, a game when one could
    /// start and go on. Reduce Motion: nothing (a right click gets only its eyes).
    var mascotMenuOffer: (items: [MascotMenuItem], hidden: [String]) {
        // l10n-scan: off (log words, not UI)
        guard let kind = mascot, resident != nil else { return ([], ["no creature"]) }
        guard !environment.reduceMotion else { return ([], ["Reduce Motion"]) }
        var items: [MascotMenuItem] = [], hidden: [String] = []
        if !StrollCast.canStroll(kind) { hidden.append("stroll: knows none") } else if let why = stroll.requestRefusal() { hidden.append("stroll: \(why)") } else { items.append(.stroll) }
        if let why = play.inviteRefusal(forgiving: Self.inviteForgives(hangs: home?.mascotHangs ?? false)) { hidden.append("play: \(why)") } else { items.append(.play) }
        return (items, hidden)
        // l10n-scan: on
    }

    /// A right click on the island the creature lives in is a right click on the creature: the bat under the notch pulls
    /// itself up from a pointer that comes near it, so the housing it hangs from is where one reaches it.
    private func rightClicked(_ p: IslandPresenter) -> Bool {
        guard p === home, resident != nil, play.isReady, !play.isOut, !stroll.isOut else { return false }
        play.pressed(right: true, onIt: true)
        return true
    }

    private func openMascotMenu(at point: CGPoint) {
        guard let home, toldStatus != .waiting else { return }
        let offer = mascotMenuOffer
        // l10n-scan: off (log words, not UI)
        let why = offer.hidden.isEmpty ? "" : ", not offered: \(offer.hidden.joined(separator: "; "))"
        guard !offer.items.isEmpty else { onLog?("mascot menu: nothing to offer\(why)"); return }
        let g = home.geometry
        let bar = g.screenTop - max(g.menuBarHeight, g.notchHeight, 22)
        mascotMenu.show(offer.items, at: point, barBottom: bar, screen: g.screenFrame)
        onLog?("mascot menu: \(offer.items.map(\.rawValue))\(why)")
        // l10n-scan: on
    }

    private func chose(_ item: MascotMenuItem) {
        // l10n-scan: off (log words, not UI)
        onLog?("mascot menu: chose \(item.rawValue)")
        // l10n-scan: on
        switch item {
        case .stroll:
            if !stroll.request() { onLog?("stroll: asked for, but cannot go now (\(stroll.lastRefusal))") }
        case .play:
            let forgives = Self.inviteForgives(hangs: home?.mascotHangs ?? false)
            if !play.invite(forgiving: forgives) { onLog?("play: asked for, but cannot play now (\(play.inviteRefusal(forgiving: forgives) ?? "pointer"))") }
        }
    }

    private func menuBarChanged(_ id: CGDirectDisplayID, _ hidden: Bool) {
        guard let p = presenters.first(where: { $0.displayID == id }) else { return }
        (p as? CapsulePresenter)?.isBarHidden = hidden
        if p === home {
            mascotPause(.menuBarHidden, hidden)
            p.setMascotAtHome(!hidden)
        }
        render(animated: true)
        watchPerch()
    }

    private func occlusionChanged(_ window: NSWindow?) {
        guard let window, window.isVisible else { return }
        let covered = !window.occlusionState.contains(.visible)
        if let home, window === home.mascotWindow, home.isOnScreen { mascotPause(.windowHidden, covered) }
        if let p = presenters.first(where: { $0.panel === window }) {
            p.isCovered = covered
            updateSeen()
        }
    }

    // MARK: - What can be seen

    private func updateSeen() {
        for p in presenters { p.isSeen = !(environment.isAsleep || environment.isAway || p.isCovered) }
        armClock()
    }

    /// Steps the running times when the first of them changes: once a second, from an hour on once a minute, and not at all
    /// while none is on show.
    private func armClock() {
        clock?.invalidate()
        clock = nil
        let now = RunClock.now
        guard let next = presenters.compactMap({ $0.nextTimeChange(now: now) }).min() else { return }
        let t = Timer(timeInterval: next + 0.005, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.clockSteps += 1
                self.presenters.forEach { $0.refreshTime(now: RunClock.now) }
                self.armClock()
            }
        }
        t.tolerance = next > 2 ? 1 : 0.04
        RunLoop.main.add(t, forMode: .common)
        clock = t
    }
    private var clockSteps = 0

    private var anyHover: Bool { presenters.contains { $0.hover } }

    private func armPeek() {
        peek = cardSeconds > 0
        telling = !peek
        peekTask?.cancel()
        let secs = peek ? cardSeconds : Self.tellingSeconds
        peekTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(secs))
            guard !Task.isCancelled, let self else { return }
            if self.anyHover {
                self.armPeek()  // keep it open while the pointer is on it
                return
            }
            self.stopPeek()
            self.render(animated: true)
        }
    }

    private func stopPeek() {
        peek = false
        telling = false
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

    /// A notice's pill: the card closes, the notice stays until its owner clears it.
    func act(tab: String, id: String) {
        stopPeek()
        emit(.action(tab: tab, id: id))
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
            b.setAccessibilityLabel(focus.map { "\($0.title) \($0.name)" } ?? NotchKitStrings.terminal)
        }
        item.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        let active = model.active
        if active.isEmpty {
            menu.addItem(NSMenuItem(title: NotchKitStrings.nothingPending, action: nil, keyEquivalent: ""))
        }
        for it in active {
            let title = it.text.isEmpty ? "\(it.name) — \(it.title)" : "\(it.name) — \(it.title): \(StatusText.sanitize(it.text, limit: 60))"
            let mi = NSMenuItem(title: title, action: #selector(MenuTarget.open(_:)), keyEquivalent: "")
            mi.target = menuTarget
            mi.representedObject = it.tab
            mi.image = GlyphImage.make(GlyphKind(it))
            menu.addItem(mi)
            if it.state == .waiting, answersEnabled {
                for (label, yes) in [(NotchKitStrings.yes, true), (NotchKitStrings.no, false)] {
                    let a = NSMenuItem(title: label, action: #selector(MenuTarget.answer(_:)), keyEquivalent: "")
                    a.target = menuTarget
                    a.indentationLevel = 1
                    a.representedObject = [it.tab, yes ? "yes" : "no"]
                    menu.addItem(a)
                }
            }
        }
        menu.addItem(.separator())
        let open = NSMenuItem(title: NotchKitStrings.openPanel, action: #selector(MenuTarget.openPanel(_:)), keyEquivalent: "")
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

    /// The menu bar height a display without a notch is laid out for (24, 30, 37; 0: none), instead of its own.
    public var menuBarForTesting: CGFloat? {
        // l10n-scan: off (ctl and log words and rebuild reasons for the log, not UI)
        didSet { rebuild(reason: "menu bar for testing") }
        // l10n-scan: on
    }

    /// Draws the capsule as if Increase Contrast, Reduce Transparency or Reduce Motion were on, without touching the settings.
    public func displayOptionsForTesting(contrast: Bool?, transparency: Bool?, motion: Bool?) {
        CapsuleView.options = .init(contrast: contrast, transparency: transparency, motion: motion)
        presenters.forEach { ($0 as? CapsulePresenter)?.matchSettings() }
    }

    /// Makes the capsule's movements this many times slower, to take pictures of them.
    public static var slowMotionForTesting: Double {
        get { CapsuleView.slowness }
        set { CapsuleView.slowness = max(1, newValue) }
    }

    /// Same code path as a click on the island.
    public func clickForTesting() { clicked() }

    /// Same code path as pressing a card button ("open", "yes", "no", or a notice's action id).
    public func pressForTesting(_ name: String) -> Bool {
        for p in presenters { if let b = p.buttons[name] { b.performClick(); return true } }
        return false
    }

    /// Whether a time on show has its next step pending, how many there were, and what VoiceOver would read.
    public var clockInfo: (pending: Bool, steps: Int, spoken: [String]) { (clock != nil, clockSteps, presenters.compactMap { ($0 as? CapsulePresenter)?.spoken }) }

    /// What the mark of each capsule shows ("-" while it is out of the window), for `info`.
    public var capsuleMarkInfo: [String] { presenters.compactMap { ($0 as? CapsulePresenter)?.markInfo } }

    /// The mascots in the other displays' capsules: moving, with a pending appointment, steps drawn.
    public var guestInfo: [(display: CGDirectDisplayID, moving: Bool, pending: Bool, steps: Int, pauses: [String])] {
        guests.map { ($0.key, !$0.value.isResting, $0.value.hasPendingWake, $0.value.stats.steps, $0.value.brain.pauses.map(\.rawValue).sorted()) }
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

    /// What the mascot is doing and what it has cost, for measurements.
    public struct MascotInfo: Sendable {
        public var kind: MascotKind
        public var mood: String
        public var isMoving: Bool
        public var hasPendingWake: Bool
        public var pauses: [String]
        /// Frames drawn, gestures played and timer wake-ups since it appeared.
        public var steps: Int
        public var gestures: Int
        public var wakes: Int
        /// Hanging below the notch: pulled up right now and why, where along the edge, and how many pointer events it has heard.
        public var isTucked: Bool
        public var tuckReason: String
        public var spot: CGFloat
        public var pointerEvents: Int
        /// The window it is drawn in and whether that window lets every click through.
        public var window: CGRect
        public var clickThrough: Bool
    }

    public var mascotInfo: MascotInfo? {
        resident.map {
            MascotInfo(kind: $0.kind, mood: $0.brain.mood.rawValue, isMoving: !$0.isResting, hasPendingWake: $0.hasPendingWake,
                       pauses: $0.brain.pauses.map(\.rawValue).sorted(), steps: $0.stats.steps, gestures: $0.stats.bursts, wakes: $0.stats.wakes,
                       isTucked: $0.isTucked, tuckReason: watch.reason, spot: watch.spot, pointerEvents: watch.pointerEvents,
                       window: $0.window?.frame ?? .zero, clickThrough: $0.window?.ignoresMouseEvents ?? true)
        }
    }

    /// Plays a gesture by name ("stretch", "trick2", "alert", …) without an event.
    public func performForTesting(_ name: String) -> Bool {
        guard let resident, let gesture = MascotGesture.named(name) else { return false }
        resident.perform(gesture)
        return true
    }

    /// Simulates what `MascotEnvironment` reports (displays asleep, locked, full screen).
    public func pauseForTesting(_ reason: String, _ on: Bool) -> Bool {
        guard let r = MascotBrain.Pause(rawValue: reason) else { return false }
        if r == .menuBarHidden { presenters.forEach { menuBarChanged($0.displayID, on) } } else { mascotPause(r, on) }
        return true
    }

    /// The same as a click on the creature where it lives (`right`: its menu opens).
    public func clickMascotForTesting(right: Bool) { play.clickForTesting(right: right) }

    /// The same as a click on a row of the creature's menu; false when the menu is not open or has no such row.
    @discardableResult
    public func chooseMascotMenuForTesting(_ item: MascotMenuItem) -> Bool { mascotMenu.chooseForTesting(item) }

    /// Whether its menu is open, with what and where, for the demo's log.
    public var mascotMenuInfo: String { mascotMenu.info }

    /// Closes the creature's menu without a choice (ctl in agent runs).
    public func closeMascotMenuForTesting() { mascotMenu.close(animated: false) }

    /// The creature's menu drawn without the window server (glass replaced by a plate of its tint), for pictures.
    public static func mascotMenuPicture(_ items: [MascotMenuItem] = MascotMenuItem.allCases, dark: Bool, hover: MascotMenuItem? = nil, scale: CGFloat = 2) -> CGImage? {
        MascotMenu.picture(items, dark: dark, hover: hover, scale: scale)
    }

    /// Stands in for the pointer near the hanging mascot (AppKit global); nil goes back to the real one.
    public func pointerForTesting(_ p: CGPoint?) { watch.pointerForTesting = p; play.pointerForTesting = p; stroll.pointerForTesting = p }

    /// Pretends the pointer goes this way, points around the creature's home (y down) at seconds from now; for the demo.
    public func playPathForTesting(_ keys: [(t: Double, p: CGPoint)]) { play.replay(keys) }

    /// Where the game with the pointer is, for the demo's log.
    public var playStage: String { play.stage }
    public var playSteps: Int { play.outing.steps }
    /// The outing's window: where, shown, click-through.
    public var playWindowForTesting: String { play.outing.windowInfo }
    /// Off: no game with the pointer at all, to measure what it costs.
    public var playEnabledForTesting = true { didSet { placeMascot(animated: false) } }

    /// Microseconds one pointer movement costs here, far away and in the neighbourhood, and milliseconds for a look at the windows.
    public func perchCostForTesting() -> (far: Double, close: Double, look: Double) {
        func time(_ n: Int, _ work: () -> Void) -> Double {
            let t = CACurrentMediaTime()
            for _ in 0..<n { work() }
            return (CACurrentMediaTime() - t) / Double(n)
        }
        let e = watch.edge?() ?? .zero
        return (time(2000) { watch.pointerMoved(CGPoint(x: e.x - 600, y: e.y - 600)) } * 1e6,
                time(2000) { watch.pointerMoved(CGPoint(x: e.x - 200, y: e.y - 200)) } * 1e6, time(50) { watch.look() } * 1e3)
    }

    /// Stands in for the windows below the notch (front to back, y down from the top of the main display); nil: the real ones.
    public func windowsForTesting(_ w: [CGRect]?) {
        watch.windowsForTesting = w
        watch.look()
        watch.apply()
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
