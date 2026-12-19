import AppKit

/// Now and then the creature leaves its place for a stroll along the menu bar: "Oyuncu" every few minutes, "Normal" now and
/// then, and whenever it is asked from its menu.
///
/// It is asked only when the creature at home wakes up for its own next gesture: between outings nothing of this runs. It
/// sets out only when nobody needs the bar (the pointer far below for a while, no button down, no menu, no question, no
/// full screen, nobody presenting; the panel only for the bat that hangs where the panel drops) and comes home at once, by
/// its own quickest way, when that changes. Every time it is due and stays home, the log says why.
@MainActor
final class MascotStroll {
    /// What the island knows: a question or an error shows, a card is open, the panel, whether the creature is home and seen.
    var blocks: (() -> (busy: Bool, panel: Bool, hidden: Bool))?
    /// Where the open panel lies (AppKit global); nil: closed or not known. A pointer at work in it is not near the bar.
    var panelArea: (() -> CGRect?)?
    /// Where the creature lives and the stretch it may walk.
    var place: (() -> (home: StrollStage.Home, track: StrollTrack, barBottom: CGFloat, display: CGDirectDisplayID)?)?
    var onLog: ((String) -> Void)? { didSet { stage.onLog = onLog } }
    /// It is home again (the island applies what it held back meanwhile).
    var onHome: (() -> Void)?
    /// A pretended pointer (demo, tests), AppKit global.
    var pointerForTesting: CGPoint? { didSet { if let p = pointerForTesting { pointerSeen(p) } } }
    private var pointer: CGPoint { pointerForTesting ?? pointerWatch.current() }
    private var pretending: Bool { pointerForTesting != nil || pointerWatch.pretended != nil }
    /// The pointer as everybody at the notch sees it; the island gives it the shared one. It only listens while strolls are on,
    /// and asks for no look of its own: it takes what the others see.
    var pointerWatch = PointerWatch()

    let stage = StrollStage()
    private(set) var planner = StrollPlanner(now: CACurrentMediaTime(), seed: UInt64.random(in: 0 ... .max))
    private weak var resident: MascotView?
    private var kind: MascotKind = .cat
    private var seed = UInt64.random(in: 0 ... .max)
    private var dice = MascotDice(seed: UInt64.random(in: 0 ... .max))
    private var lastNear = -Double.infinity
    private var menuLook = (at: -1.0, open: false)
    private var bar: (span: ClosedRange<CGFloat>, bottom: CGFloat)?
    /// The last time it was asked, and why it stayed home.
    private(set) var lastRefusal = ""
    /// Asked for from its menu: the pointer is right there and may stay, only a menu or news call it back.
    private(set) var requested = false

    init() {
        stage.onHome = { [weak self] pose, steps in self?.cameHome(pose, steps) }
        stage.shouldHurry = { [weak self] in self?.mustHurry() ?? true }
    }

    var isOut: Bool { stage.isOut }

    func attach(_ creature: MascotView?) {
        if creature !== resident, stage.isOut { stage.end(); resident?.goOut(false) }
        resident = creature
        if let creature { kind = creature.kind }
        // Where the bar is, now already: the first decision then knows whether the pointer was near it lately.
        if creature != nil, let p = place?() { bar = Self.bar(p) }
        listen()
    }

    func configure(energy: MascotEnergy, lowPower: Bool, reduceMotion: Bool) {
        let was = (planner.enabled, planner.energy)
        planner.configure(energy: energy, lowPower: lowPower, reduceMotion: reduceMotion, now: CACurrentMediaTime())
        if !planner.enabled, stage.isOut, !requested || reduceMotion { stage.callBack() }
        if was != (planner.enabled, planner.energy) {
            // l10n-scan: off (log words, not UI)
            let why = reduceMotion ? "Reduce Motion" : lowPower ? "Low Power Mode" : "energy \(energy.rawValue)"
            let g = planner.gaps
            onLog?(planner.enabled ? "stroll: on (\(why)), every \(Int(g.lowerBound / 60))-\(Int(g.upperBound / 60)) min, first in \(Int(planner.due - CACurrentMediaTime())) s"
                                   : "stroll: off (\(why))")
            // l10n-scan: on
        }
        listen()
    }

    /// Hears the pointer only while it may stroll at all.
    private func listen() {
        if planner.enabled, resident != nil, StrollCast.canStroll(kind) {
            pointerWatch.add("stroll", pause: { _ in PointerWatch.slowest }, moved: { [weak self] g in self?.pointerSeen(g) })
        } else {
            pointerWatch.remove("stroll")
        }
    }

    private static func bar(_ p: (home: StrollStage.Home, track: StrollTrack, barBottom: CGFloat, display: CGDirectDisplayID)) -> (span: ClosedRange<CGFloat>, bottom: CGFloat) {
        (p.home.point.x + p.track.left * p.home.scale...p.home.point.x + p.track.right * p.home.scale, p.barBottom)
    }

    /// Something more important happened (news, the panel, full screen): home now, by its own quickest way. `now`: nobody
    /// sees it any more (displays asleep, session away), so it is simply home.
    func interrupt(now: Bool = false) {
        guard stage.isOut else { return }
        guard now else { return stage.callBack() }
        stage.end()
        stage.speed = 1
        requested = false
        resident?.goOut(false)
        planner.finished(now: CACurrentMediaTime())
        onHome?()
    }

    /// The pointer as the island's watchers see it, AppKit global: remembers when it was near the bar.
    func pointerSeen(_ g: CGPoint) {
        guard let bar, g.y > bar.bottom - StrollPlanner.Limits.far, !StrollGuard.inPanel(g, panel: panelArea?(), barBottom: bar.bottom) else { return }
        lastNear = CACurrentMediaTime()
    }

    // MARK: deciding

    /// The creature at home is awake for its next gesture. True: it went out instead.
    func wake() -> Bool {
        guard planner.enabled, let r = resident, !stage.isOut, StrollCast.canStroll(kind) else { return false }
        let now = CACurrentMediaTime()
        // Cheap first: is it time at all?
        guard now >= planner.due else { return false }
        let c = conditions(r)
        switch planner.consider(kind, now: now, c) {
        case .failure(let why):
            guard why != .notDue else { return false }
            lastRefusal = why == .presenting ? (presence?.line ?? why.rawValue) : why.rawValue
            // Somebody works at the Mac while it sleeps: it wakes up now and goes at the next look.
            let woke = why == .sleepy && r.company()
            // l10n-scan: off (log words, not UI)
            onLog?("stroll: not now (\(lastRefusal)\(woke ? ", wakes it" : "")), again in \(Int(planner.due - now)) s or later")
            // l10n-scan: on
            return woke
        case .success(let name):
            if go(name) { return true }
            // l10n-scan: off (log words, not UI)
            lastRefusal = "no place"
            onLog?("stroll: not now (no place for \(name))")
            // l10n-scan: on
            planner.finished(now: now)
            return false
        }
    }

    /// What `StrollPresence` said at the last look.
    private var presence: StrollPresence.Sign?
    /// The signs of a presentation; the demo and the tests put their own in.
    var presenceForTesting: StrollPresence.Sign??

    /// Why an outing asked for from its menu could not set out now; nil: it can. Whatever the planner and the pointer think
    /// (the pointer that asked stays near), but not while it is paused or pulled up into the notch, out already, under Reduce
    /// Motion, while a question, an error or a card shows, or for the bat while the panel is open (it would walk where the
    /// panel drops).
    func requestRefusal() -> String? {
        // l10n-scan: off (log words, not UI)
        guard let r = resident, StrollCast.canStroll(kind) else { return "knows none" }
        if stage.isOut { return "out" }
        if r.brain.reduceMotion { return "Reduce Motion" }
        if let pause = r.brain.pauses.first { return "paused: \(pause.rawValue)" }
        if r.isTucked { return "tucked" }
        let b = blocks?() ?? (busy: true, panel: false, hidden: true)
        if b.hidden { return "hidden" }
        if b.panel { return "panel" }
        if b.busy { return "busy" }
        return nil
        // l10n-scan: on
    }

    /// Asked for from its menu: an outing now, whatever the planner thinks, unless `requestRefusal` says why not. The pointer
    /// may stay where it is; a menu, news or the panel call it back as always. False: it cannot go now.
    @discardableResult
    func request() -> Bool {
        if let why = requestRefusal() { lastRefusal = why; return false }
        // l10n-scan: off (log words, not UI)
        guard let name = planner.pick(kind, now: CACurrentMediaTime()) else { lastRefusal = "knows none"; return false }
        requested = true
        guard go(name) else {
            requested = false
            lastRefusal = "no place"
            planner.finished(now: CACurrentMediaTime())
            return false
        }
        onLog?("stroll: asked for, \(name)")
        // l10n-scan: on
        return true
    }

    /// Starts an outing by name now, whatever the planner thinks (demo). `speed` 1 is real time.
    @discardableResult
    func start(_ name: String, speed: Double = 1) -> Bool {
        guard !stage.isOut else { return false }
        stage.speed = speed
        return go(name)
    }

    private func go(_ name: String) -> Bool {
        guard let r = resident, let window = r.window, let p = place?(),
              let outing = StrollBook.make(name, kind, p.track, &dice) else { return false }
        bar = Self.bar(p)
        seed &+= 1
        guard stage.leave(kind, outing: outing, pose: r.pose, look: r.lookForPlay, home: p.home, track: p.track, island: window, seed: seed) else { return false }
        // The drawing outside is on screen now; the one at home goes a moment later, so that there is no gap.
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(30))
            if self?.stage.isOut == true { r.goOut(true) } else { self?.stage.speed = 1 }
        }
        return true
    }

    private func cameHome(_ pose: MascotPose, _ steps: Int) {
        stage.speed = 1
        requested = false
        resident?.spend(steps)
        resident?.goOut(false, from: pose)
        planner.finished(now: CACurrentMediaTime())
        onHome?()
    }

    // MARK: the world

    private func conditions(_ r: MascotView) -> StrollPlanner.Conditions {
        var c = StrollPlanner.Conditions()
        let b = blocks?() ?? (busy: true, panel: false, hidden: true)
        c.busy = b.busy
        c.panel = b.panel
        c.hidden = b.hidden || r.brain.isPaused || r.isTucked || r.attitude != nil
        c.asleep = r.brain.mood == .asleep || r.brain.mood == .drowsy
        c.tired = r.brain.purse < 0
        c.pressed = NSEvent.pressedMouseButtons != 0 && !pretending
        c.idle = Self.idleSeconds()
        guard let p = place?() else { c.hidden = true; return c }
        bar = Self.bar(p)
        let g = pointer
        c.pointerBelowBar = p.home.screen.contains(g) ? p.barBottom - g.y : 1000
        // At work in the open panel: as far as the bar is concerned, it is far below.
        if StrollGuard.inPanel(g, panel: panelArea?(), barBottom: p.barBottom) { c.pointerBelowBar = max(c.pointerBelowBar, StrollPlanner.Limits.far) }
        if c.pointerBelowBar < StrollPlanner.Limits.far { lastNear = CACurrentMediaTime() }
        // Nobody watched the pointer: it has been where it is since it last moved.
        let still = pretending ? 60 : CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved)
        c.sinceNear = max(CACurrentMediaTime() - lastNear, min(still, 60))
        if c.sinceNear >= StrollPlanner.Limits.quiet || c.pointerBelowBar < StrollPlanner.Limits.far {
            c.menu = Self.menuOpen()
            presence = presenceForTesting ?? StrollPresence.now(display: p.display)
            c.presenting = presence != nil
        }
        return c
    }

    private func mustHurry() -> Bool {
        guard let b = stage.body, let home = stage.home, let bar else { return false }
        let g = pointer, s = home.scale
        let c = CGPoint(x: home.point.x + b.position.x * s, y: home.point.y - b.position.y * s)
        // Asked for, it is watched: the pointer that asked stays near the bar.
        if !requested, StrollGuard.hurry(pointer: g, creature: c, barBottom: bar.bottom, span: bar.span, panel: panelArea?()) { return true }
        // A menu may open from the keyboard; a look twice a second is enough.
        let now = CACurrentMediaTime()
        if now - menuLook.at > 0.5 { menuLook = (now, Self.menuOpen()) }
        return menuLook.open
    }

    /// Seconds since the last keyboard or pointer input.
    static func idleSeconds() -> Double {
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }

    /// A menu is open somewhere: its window lies at the pop-up menu level.
    static func menuOpen() -> Bool {
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let level = Int(CGWindowLevelForKey(.popUpMenuWindow)), me = getpid()
        return list.contains { $0[kCGWindowLayer as String] as? Int == level && $0[kCGWindowOwnerPID as String] as? Int32 != me }
    }

}
