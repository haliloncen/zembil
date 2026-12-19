import AppKit

/// Lets the resident creature and the pointer have their game: watches the pointer near it, asks the director what that
/// means, shows bothered and away on the creature at home, and sends it out through `MascotOuting` to play.
///
/// The real pointer is only ever looked at: nothing here moves, hides, slows or clicks it, and every window it draws in is
/// click-through. Only while the pointer rests on the creature at home does a small window of ours lie over it
/// (`ClickCatcher`), so that a click there is the creature's and nothing below gets it.
/// It hears the pointer from the island's shared `PointerWatch`: while the pointer rests nothing runs here, while it moves far
/// away a slow look now and then. Clicks elsewhere are heard only while a stage is on or it is out.
@MainActor
final class MascotPlay {
    /// What the island knows that blocks it: a question waits, a card or list is open, the panel opens, it is not to be seen.
    var blocks: (() -> PlayDirector.Blocks)?
    /// A slow pointer rests on the creature (petting), or has gone.
    var onStroke: ((Bool) -> Void)?
    var onLog: ((String) -> Void)? { didSet { outing.onLog = onLog } }
    /// Asked right before it goes out.
    var mayGoOut: (() -> Bool)?
    /// The pointer as everybody at the notch sees it; the island gives it the shared one.
    var pointerWatch = PointerWatch()

    let outing = MascotOuting()
    private(set) var director: PlayDirector?
    private weak var resident: MascotView?
    private var kind: MascotKind = .cat
    /// It hangs below the edge (the bat under the notch) rather than sitting in an ear beside the housing.
    private var hangs = false
    private var housing = true
    private var level: PlayBrain.Level = .short
    private var seed = UInt64.random(in: 0 ... .max)

    private var pressMonitor: Any?
    private var localPressMonitor: Any?
    /// The pointer is on the creature right now: a click there is for it.
    private var onCreature = false
    /// Quick passes close by.
    private var passes = PassReader()
    /// A right click on the creature: its menu, at this point (AppKit global).
    var onMenu: ((CGPoint) -> Void)?
    /// A left click on the creature at home: the island does what a click on it does (opens the panel).
    var onOpen: (() -> Void)?
    /// Takes the clicks on the creature while the pointer rests on it at home.
    let catcher = ClickCatcher()
    /// The island's window level: the catcher lies on it, in front.
    var catchLevel = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
    /// False: no catcher (the demo's pictures).
    var catchesClicks = true { didSet { updateCatcher() } }
    /// The island's own windows take the clicks at this place (AppKit global) already: a creature inside the capsule.
    var islandTakes: ((CGRect) -> Bool)?
    /// It has a creature to play with.
    var isReady: Bool { director != nil }
    private var looking: Timer?
    private var peeping: Timer?
    /// Since when the pointer has been near by, and the one look after `dwell` that tells the creature somebody is around.
    private var nearSince: Double?
    private var dwelling: Timer?
    private var lastCompany = -Double.infinity
    /// The pointer stays within the gaze's reach for this long: somebody is around (`MascotView.company`), it stays awake, a
    /// sleeper wakes up and looks.
    nonisolated static let dwell = 1.0
    private var later: Task<Void, Never>?
    private var lastGaze = 0.0
    private var side: CGFloat = 1
    private var away = false
    private var stroking = false
    private var windows: (at: Double, frames: [CGRect], menus: [CGRect]) = (-1, [], [])

    init() {
        outing.pointer = { [weak self] in self?.locate() ?? NSEvent.mouseLocation }
        outing.onHome = { [weak self] caught, pose in self?.cameHome(caught, pose) }
        catcher.onPress = { [weak self] right in self?.pressed(right: right, onIt: true) }
        catcher.onClick = { [weak self] in self?.onOpen?() }
        catcher.onMoved = { [weak self] in
            guard let self else { return }
            // Our own window takes these movements: the shared watch hears of them from here.
            pointerWatch.setOff()
            if let p = local(locate()), !isOnCreature(p), onCreature { onCreature = false; updateCatcher(); hearClicks() }
        }
    }

    // MARK: setup

    /// The creature it plays with now; nil: none. `hangs`: below the island's edge. `housing`: a camera housing beside it.
    func attach(_ creature: MascotView?, hangs: Bool, housing: Bool) {
        if creature !== resident || hangs != self.hangs { stopAll() }
        resident = creature
        self.hangs = hangs
        self.housing = housing
        guard let creature else { director = nil; stopListening(); return }
        kind = creature.kind
        rebuild()
    }

    func configure(energy: MascotEnergy, lowPower: Bool, reduceMotion: Bool) {
        let l = PlayBrain.level(energy, lowPower: lowPower, reduceMotion: reduceMotion)
        guard l != level else { return }
        level = l
        director?.level = l
        // Under Reduce Motion it only looks: the eyes still follow, nothing else.
        if l == .glances { interrupt() }
        if director != nil { listen() }
    }

    /// How far it goes with the pointer now (`PlayBrain.level`).
    var currentLevel: PlayBrain.Level { level }

    private func rebuild() {
        guard let zone = zone() else { return }
        if director == nil {
            director = PlayDirector(zone: zone, moves: PlayCast.moves(kind), level: level, seed: seed)
        } else {
            director?.move(zone: zone)
        }
        listen()
    }

    /// The island moved or grew: home is somewhere else now.
    func homeMoved() {
        guard resident != nil else { return }
        if let h = home() { outing.moveHome(h) }
        rebuild()
        updateCatcher()
    }

    /// Something more important happened: whatever goes on ends now, and that wins. `now`: nobody sees it any more (a
    /// full-screen app took the menu bar, the displays sleep), so it is simply home, without the way back.
    func interrupt(now: Bool = false) {
        guard let d = director else { return }
        var copy = d
        let acts = copy.interrupt(now: CACurrentMediaTime())
        director = copy
        if outing.isOut {
            if now {
                outing.end()
                resident?.goOut(false)
                director?.finished(caught: false, now: CACurrentMediaTime())
                onHome?()
            } else {
                outing.callBack()
            }
        }
        settle()
        hearClicks()
        updateCatcher()
        for a in acts where a == .callBack { onLog?("play: interrupted\(now ? " at once" : "")") }
    }

    var isOut: Bool { outing.isOut }
    var stage: String { "\(director?.stage.rawValue ?? "-")\(outing.isOut ? " out: \(outing.doing)" : "")" }

    /// Stands in for the pointer (demo, AppKit global); nil: the real one again. Nothing here ever moves the real one.
    var pointerForTesting: CGPoint? { didSet { if let p = pointerForTesting { moved(p) } } }

    private func locate() -> CGPoint { pointerForTesting ?? pointerWatch.current() }

    // MARK: where

    /// The body's origin on the screen and the size of a unit.
    /// Where the creature's home is on the screen (AppKit global), for the demo.
    var homePoint: CGPoint? { home()?.point }

    private func home() -> MascotOuting.Home? {
        guard let r = resident, let p = r.onScreen(CGPoint(x: 0, y: PlayCast.edge(kind))), let screen = r.window?.screen?.frame else { return nil }
        return .init(point: p, scale: r.currentPlace.scale, screen: screen)
    }

    private func zone() -> CGRect? {
        guard let h = home() else { return nil }
        let z = PlayCast.zone(kind)
        return CGRect(x: z.minX * h.scale, y: z.minY * h.scale, width: z.width * h.scale, height: z.height * h.scale)
    }

    /// The pointer around home, points, y down.
    private func local(_ g: CGPoint) -> CGPoint? {
        home().map { CGPoint(x: g.x - $0.point.x, y: $0.point.y - g.y) }
    }

    // MARK: listening

    private func listen() {
        guard !pointerWatch.has("play") else { return }
        pointerWatch.add("play", pause: { [weak self] g in self?.pause(at: g) ?? PointerWatch.slowest }, moved: { [weak self] g in self?.moved(g) })
    }

    private func stopListening() {
        pointerWatch.remove("play")
        hearClicks(false)
    }

    /// As often as the distance asks for: while something goes on, and right at it, every frame; calm in the neighbourhood
    /// 30 a second (a poke is read from the whole way between two looks, so a quick one is not missed); far away now and then.
    private func pause(at g: CGPoint) -> Double {
        guard let p = local(g) else { return PointerWatch.slowest }
        return Self.pause(distance: hypot(p.x, p.y), calm: director?.stage == .calm && !outing.isOut)
    }

    /// Seconds between two looks at a moving pointer `distance` points from home. The tests replay paths at this pace.
    nonisolated static func pause(distance d: CGFloat, calm: Bool) -> Double {
        guard calm else { return 1.0 / 60 }
        return d < 120 ? 1.0 / 60 : d < 240 ? 1.0 / 30 : d < 520 ? 1.0 / 20 : PointerWatch.slowest
    }

    /// Farther than this from home, a calm creature does not care where the pointer is.
    nonisolated static let notices: CGFloat = 320

    /// A click is heard only while a stage is on or it is out: a button that goes down calls it home. A monitor that is only
    /// there then costs nothing the rest of the day.
    /// The pointer resting on the creature counts too: a click there is for it. Our own windows (the capsule) do not reach a
    /// global monitor, hence a local one beside it; both only look and pass every click on.
    private func hearClicks(_ wanted: Bool? = nil) {
        let on = wanted ?? (director.map { $0.stage != .calm } ?? false || outing.isOut || onCreature)
        if on, pressMonitor == nil, pointerWatch.listening {
            pressMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] e in
                let right = e.type == .rightMouseDown || e.modifierFlags.contains(.control)
                MainActor.assumeIsolated { self?.pressed(right: right) }
            }
            localPressMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] e in
                let right = e.type == .rightMouseDown || e.modifierFlags.contains(.control)
                MainActor.assumeIsolated {
                    // The catcher tells its own clicks, and the island's resting hit area its right clicks. A window of ours
                    // above the island's level (the accounts' panel, the creature's own menu) lies over the creature: a click
                    // there is that window's, wherever the creature is under it (pack7 integration).
                    guard let self, e.window !== self.catcher.panel, !(right && e.window?.contentView is HitView),
                          !Self.liesAbove(e.window?.level, island: self.catchLevel) else { return }
                    self.pressed(right: right, own: true)
                }
                return e
            }
        } else if !on, let m = pressMonitor {
            NSEvent.removeMonitor(m)
            pressMonitor = nil
            if let l = localPressMonitor { NSEvent.removeMonitor(l) }
            localPressMonitor = nil
        }
    }

    var hearsClicks: Bool { pressMonitor != nil }

    /// A window on `level` lies over the creature, which lives on the island's level: its clicks are not the creature's.
    nonisolated static func liesAbove(_ level: NSWindow.Level?, island: NSWindow.Level) -> Bool {
        guard let level else { return false }
        return level > island
    }

    /// A button went down somewhere: whatever goes on ends, and what was seen so far does not count. On the creature itself
    /// it is for the creature: a click gets a small answer at once, a right click its menu. `own`: in one of our windows
    /// (the capsule takes its clicks itself; its own action goes on as before). `onIt`: it was on the creature, whatever the
    /// pointer last seen says (the catcher over it, a right click on the island it lives in).
    func pressed(right: Bool = false, own: Bool = false, onIt: Bool? = nil) {
        guard var d = director else { return }
        let g = locate()
        guard let p = local(g) else { return }
        let now = CACurrentMediaTime()
        let mine = onIt ?? isOnCreature(p)
        // A click into its menu or any other window of ours that is not where it lives is not for the game.
        if own, !mine { return }
        let acts = d.see(p, at: now, blocks: .pressed)
        director = d
        handle(acts, p, now)
        if mine, !outing.isOut, let r = resident {
            if right {
                r.react(.perk)
                onMenu?(g)
            } else {
                r.react(.boop)
            }
        }
        hearClicks()
    }

    /// On its body, with a little to spare (a click on its edge is meant for it).
    private func isOnCreature(_ p: CGPoint) -> Bool {
        guard let z = director?.zone else { return false }
        return z.insetBy(dx: -4, dy: -4).contains(p)
    }

    /// For the demo and the tests: the same as a click on the creature (`right`: its menu), as the catcher over it tells it.
    func clickForTesting(right: Bool) {
        guard let h = home() else { return }
        let g = CGPoint(x: h.point.x, y: h.point.y + 10 * h.scale)
        // A pointer the demo put somewhere else first would win over the pretended one.
        if pointerForTesting != nil { pointerForTesting = g }
        pointerWatch.pretend(g)
        onCreature = true
        pressed(right: right, onIt: true)
        if !right { onOpen?() }
    }

    /// The catcher lies over the creature while the pointer rests on it at home, in an ear or a capsule (the bat under the
    /// notch pulls itself up from a pointer that comes near; a right click on the notch is its way), and nothing hides it.
    private func updateCatcher() {
        let want = onCreature && catchesClicks && !hangs && !outing.isOut && pointerWatch.listening && resident?.window != nil
            && !standingBlocks().contains(.hidden) && resident?.isTucked != true
        guard want, let h = home(), let z = director?.zone else { return catcher.hide() }
        let rect = ClickCatcher.rect(home: h.point, zone: z)
        guard islandTakes?(rect) != true else { return catcher.hide() }
        catcher.show(rect, level: catchLevel)
    }

    /// Why a game asked for from its menu could not start now; nil: it can. `forgiving`: what the game would not mind (the
    /// island's running work; the open panel for a creature in an ear). A button that is down does not count: the menu is
    /// opened by one.
    func inviteRefusal(forgiving: PlayDirector.Blocks) -> String? {
        // l10n-scan: off (log words, not UI)
        guard director != nil, !PlayCast.moves(kind).isEmpty else { return "knows no game" }
        guard level > .glances else { return "Reduce Motion" }
        if outing.isOut { return "out" }
        let left = standingBlocks().subtracting(forgiving)
        return left.isEmpty ? nil : left.names
        // l10n-scan: on
    }

    /// Asked from its menu: play now, whatever the energy says (at least a short game), if it knows a game at all and nothing
    /// stands in the way but what `forgiving` names. Until the game is over those do not call it home.
    @discardableResult
    func invite(forgiving: PlayDirector.Blocks = []) -> Bool {
        guard var d = director, inviteRefusal(forgiving: forgiving) == nil, let p = local(locate()) else { return false }
        let now = CACurrentMediaTime()
        settle()
        d.invite(at: now, pointer: p, forgiving: forgiving)
        director = d
        onLog?("play: invited\(forgiving.isEmpty ? "" : " (minds no \(forgiving.names))")")
        planLook()
        hearClicks()
        return true
    }

    private func moved(_ g: CGPoint) {
        guard var d = director, let p = local(g) else { return }
        let now = CACurrentMediaTime()
        let distance = hypot(p.x, p.y)
        let near = distance < Self.notices
        let wasOn = onCreature
        onCreature = isOnCreature(p)
        if wasOn != onCreature { updateCatcher() }
        reflexes(d, p, distance, now)
        // Far away nothing can happen, unless something is going on.
        guard near || d.stage != .calm || d.reader.isStroking else {
            if wasOn != onCreature { hearClicks() }
            return
        }
        // Reduce Motion: it only looks.
        guard level > .glances else { hearClicks(); return }
        let acts = d.see(p, at: now, blocks: currentBlocks(g, p), mayLeave: mayLeave(g))
        director = d
        handle(acts, p, now)
        if d.stage == .bothered || d.stage == .away, now - lastGaze > 0.1 { lastGaze = now; showAttitude(p) }
        planLook()
        hearClicks()
    }

    /// What needs no teasing: the eyes follow a pointer near by, and a quick one close by gets a start.
    private func reflexes(_ d: PlayDirector, _ p: CGPoint, _ distance: CGFloat, _ now: Double) {
        guard let r = resident else { return }
        let calm = d.stage == .calm && !outing.isOut && !d.reader.isStroking
        guard calm else { passes.forget(); return }
        let s = r.currentPlace.scale, e = PlayCast.eyes(kind)
        let reach = r.isWatching ? MascotGaze.letGo : MascotGaze.reach
        r.watch(distance < reach ? CGPoint(x: p.x / s - e.x, y: p.y / s - e.y) : nil)
        stayed(p, near: distance < reach, now)
        if level > .glances || r.brain.reduceMotion, let side = passes.see(p, at: now, zone: d.zone, energy: r.energy) {
            r.react(.flinch(side: Double(side)))
        }
    }

    /// The pointer near by for a moment counts as company; one look `dwell` after it came, and at most every two seconds.
    private func stayed(_ p: CGPoint, near: Bool, _ now: Double) {
        guard near else {
            nearSince = nil
            dwelling?.invalidate()
            dwelling = nil
            return
        }
        guard let since = nearSince else {
            nearSince = now
            let t = Timer(timeInterval: Self.dwell, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.dwelling = nil
                    guard let p = self.local(self.locate()), hypot(p.x, p.y) < MascotGaze.letGo, self.director?.stage == .calm, !self.outing.isOut else { return }
                    self.keepCompany(p, CACurrentMediaTime())
                }
            }
            t.tolerance = 0.1
            RunLoop.main.add(t, forMode: .common)
            dwelling = t
            return
        }
        if now - since >= Self.dwell { keepCompany(p, now) }
    }

    private func keepCompany(_ p: CGPoint, _ now: Double) {
        guard let r = resident, now - lastCompany >= 2 else { return }
        lastCompany = now
        if r.company() { onLog?("play: the pointer stayed near by, it wakes up") }
        // A pointer at rest gives no more looks: the eyes go to it now.
        let s = r.currentPlace.scale, e = PlayCast.eyes(kind)
        r.watch(CGPoint(x: p.x / s - e.x, y: p.y / s - e.y))
    }

    private func planLook() {
        looking?.invalidate()
        looking = nil
        guard let d = director, let at = d.nextLook(CACurrentMediaTime()) else { return }
        let t = Timer(timeInterval: max(0.02, at - CACurrentMediaTime()), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.look() }
        }
        t.tolerance = 0.03
        RunLoop.main.add(t, forMode: .common)
        looking = t
    }

    private func look() {
        looking = nil
        guard var d = director else { return }
        let g = locate(), now = CACurrentMediaTime()
        guard let p = local(g) else { return }
        let acts = d.tick(at: now, blocks: currentBlocks(g, p), mayLeave: mayLeave(g))
        director = d
        handle(acts, p, now)
        planLook()
        hearClicks()
    }

    // MARK: what stops it

    private func currentBlocks(_ g: CGPoint, _ p: CGPoint) -> PlayDirector.Blocks {
        var b = standingBlocks()
        if NSEvent.pressedMouseButtons != 0, pointerForTesting == nil, pointerWatch.pretended == nil { b.insert(.pressed) }
        if b.subtracting(director?.forgiving ?? []).isEmpty, director?.stage != .calm || (director?.reader.level(at: CACurrentMediaTime()) ?? 0) > 1, overMenu(g) { b.insert(.menu) }
        return b
    }

    /// What the island says and whether it is to be seen; no button, no menu.
    private func standingBlocks() -> PlayDirector.Blocks {
        var b = blocks?() ?? []
        if let r = resident, !r.brain.pauses.subtracting([.tucked, .out]).isEmpty { b.insert(.hidden) }
        return b
    }

    /// Windows of other apps (y down, as the window list has them) and our own menus, refreshed at most twice a second and only
    /// while it matters.
    private func lookAtWindows() {
        let now = CACurrentMediaTime()
        guard now - windows.at > 0.5 else { return }
        let me = getpid()
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var frames: [CGRect] = [], menus: [CGRect] = []
        let menuLayer = Int(CGWindowLevelForKey(.popUpMenuWindow))
        for w in list {
            guard let layer = w[kCGWindowLayer as String] as? Int,
                  let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b as CFDictionary) else { continue }
            guard w[kCGWindowOwnerPID as String] as? Int32 != me else {
                // Our own panel at the menus' level (the accounts' panel) is a menu too: who works in it is not playing. The
                // island's windows (the creature's menu, the catcher) are not (pack7 integration).
                if layer == menuLayer, let number = w[kCGWindowNumber as String] as? Int, let window = NSApp.window(withWindowNumber: number),
                   !(window is IslandPanel) { menus.append(r) }
                continue
            }
            if layer == menuLayer { menus.append(r) } else if (0..<20).contains(layer), r.width > 120, r.height > 60 { frames.append(r) }
        }
        windows = (now, frames, menus)
    }

    private func flipped(_ g: CGPoint) -> CGPoint {
        CGPoint(x: g.x, y: (NSScreen.screens.first?.frame.maxY ?? 0) - g.y)
    }

    private func overMenu(_ g: CGPoint) -> Bool {
        lookAtWindows()
        let q = flipped(g)
        return windows.menus.contains { $0.insetBy(dx: -8, dy: -8).contains(q) }
    }

    /// It may go out only where it covers no window buttons on its way to the pointer and back.
    private func mayLeave(_ g: CGPoint) -> Bool {
        guard director?.stage == .away || director?.stage == .play, let h = home() else { return true }
        lookAtWindows()
        let a = flipped(h.point), b = flipped(g)
        let way = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y)).insetBy(dx: -30 * h.scale, dy: -30 * h.scale)
        return !windows.frames.contains { CGRect(origin: $0.origin, size: PerchZone.buttons).intersects(way) }
    }

    // MARK: acting

    private func handle(_ acts: [PlayDirector.Act], _ p: CGPoint, _ now: Double) {
        for a in acts {
            onLog?("play: \(a)")
            switch a {
            case .stroke(let on):
                stroking = on
                onStroke?(on)
            case .bother(let s):
                side = s
                away = false
                showAttitude(p)
                resident?.startle(side: Double(s), strong: false)
            case .dodge(let s):
                side = s
                away = true
                showAttitude(p)
                resident?.startle(side: Double(s), strong: true)
                peepNowAndThen()
            case .move(let m):
                goOut(m, p)
            case .end(let e):
                settle()
                if let r = resident {
                    if let s = PlayEndings.script(kind, e, side: Double(side), rope: MascotMoves.pose(r.brain.mood, kind)[.reach]) { r.act(s, name: "enough \(e.rawValue)") } else {
                        r.perform(e == .content ? .joy : e == .worn ? .yawn : .dismay)
                    }
                }
                later?.cancel()
                later = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .seconds(2.5))
                    guard !Task.isCancelled, let self else { return }
                    self.director?.finished(caught: false, now: CACurrentMediaTime())
                }
            case .relax, .callBack:
                if outing.isOut { outing.callBack() }
                settle()
            }
        }
    }

    private var isPeeping = false

    private func showAttitude(_ p: CGPoint) {
        guard let r = resident, !outing.isOut else { return }
        let s = r.currentPlace.scale, e = PlayCast.eyes(kind), look = CGPoint(x: p.x / s - e.x, y: p.y / s - e.y)
        let a = away ? MascotAttitude.away(kind, side: side, look: look, peeping: isPeeping, housing: housing, tucked: r.isTucked)
                     : MascotAttitude.bothered(kind, side: side, look: look, tucked: r.isTucked)
        r.setAttitude(a)
    }

    /// Away, it looks out now and then to see whether the pointer is still there.
    private func peepNowAndThen() {
        peeping?.invalidate()
        isPeeping = false
        let t = Timer(timeInterval: 1.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.away, self.director?.stage == .away else { self?.peeping?.invalidate(); self?.peeping = nil; return }
                self.isPeeping.toggle()
                if let p = self.local(self.locate()) { self.showAttitude(p) }
            }
        }
        t.tolerance = 0.2
        RunLoop.main.add(t, forMode: .common)
        peeping = t
    }

    /// Back to its own life at home.
    private func settle() {
        peeping?.invalidate()
        peeping = nil
        isPeeping = false
        away = false
        resident?.setAttitude(nil)
        director?.also(nil)
    }

    private func goOut(_ m: PlayMove, _ p: CGPoint) {
        guard let r = resident, let window = r.window else { director?.finished(caught: false, now: CACurrentMediaTime()); return }
        let shifted = r.attitude?.shift != nil && r.attitude?.shift != .zero || r.attitude?.peep != nil
        let lifted: CGFloat = r.isTucked ? 29 : 0
        settle()
        // From where it hides it first comes back into its place, then it sets out.
        later?.cancel()
        later = Task { @MainActor [weak self] in
            if shifted { try? await Task.sleep(for: .milliseconds(320)) }
            guard !Task.isCancelled, let self, let r = self.resident, self.director?.stage == .play, self.mayGoOut?() ?? true, let h = self.home() else {
                self?.director?.finished(caught: false, now: CACurrentMediaTime())
                return
            }
            self.seed &+= 1
            guard self.outing.leave(self.kind, move: m, pose: r.pose, look: r.lookForPlay, home: h, lifted: lifted, island: window, above: true, seed: self.seed) else {
                self.director?.finished(caught: false, now: CACurrentMediaTime())
                return
            }
            self.updateCatcher()
            // The drawing outside is on screen now; the one at home goes a moment later, so that there is no gap.
            try? await Task.sleep(for: .milliseconds(30))
            if self.outing.isOut { r.goOut(true) }
        }
    }

    private func cameHome(_ caught: Bool, _ pose: MascotPose) {
        resident?.goOut(false, from: pose)
        director?.finished(caught: caught, now: CACurrentMediaTime())
        onLog?("play: home, \(caught ? "caught" : "missed")")
        onHome?()
        planLook()
        hearClicks()
        updateCatcher()
    }

    /// The creature is home again (the island applies what it held back meanwhile).
    var onHome: (() -> Void)?

    private func stopAll() {
        later?.cancel()
        looking?.invalidate()
        looking = nil
        dwelling?.invalidate()
        dwelling = nil
        nearSince = nil
        resident?.watch(nil)
        onCreature = false
        if outing.isOut { outing.end(); resident?.goOut(false) }
        if stroking { stroking = false; onStroke?(false) }
        settle()
        director = nil
        hearClicks(false)
        catcher.hide()
    }

    // MARK: demo

    /// Pretends the pointer goes this way: points around the creature's home (y down) at seconds from now.
    func replay(_ keys: [(t: Double, p: CGPoint)]) {
        guard let h = home(), !keys.isEmpty else { return }
        replaying?.cancel()
        replaying = Task { @MainActor [weak self] in
            let start = CACurrentMediaTime(), path = PlaySheet.Path(keys)
            while CACurrentMediaTime() - start <= path.length {
                guard !Task.isCancelled, let self else { return }
                let p = path.at(CACurrentMediaTime() - start)
                // Through the shared watch, the way a real pointer is seen: at its pace, by everybody who listens.
                self.pointerWatch.pretend(CGPoint(x: h.point.x + p.x, y: h.point.y - p.y))
                try? await Task.sleep(for: .milliseconds(16))
            }
            // Wait until it is home before the real pointer counts again.
            while self?.outing.isOut == true { try? await Task.sleep(for: .milliseconds(100)) }
            self?.pointerWatch.pretend(nil)
        }
    }

    private var replaying: Task<Void, Never>?
}
