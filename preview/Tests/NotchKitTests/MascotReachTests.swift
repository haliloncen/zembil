import AppKit
import Testing
@testable import NotchKit

// What the independent check of 2026-12-18 found in the morning's lively mascot, fixed: the menu's rows work while the owner
// works (panel open, a busy tab), a click on the creature is the creature's, a call app alone is no presentation (StrollTests),
// a pointer at work in the panel is not near the bar, and somebody at the Mac keeps the creature awake for its strolls.
//
// Nothing here is drawn on a screen: the creatures live in windows that are never ordered in, the pointer watch has no
// monitors, nothing may go out (`mayGoOut` false), and the windows that are shown lie at x −30000.

private let kinds: [MascotKind] = [.cat, .bat, .flame, .zembil]

@MainActor
private final class Box {
    var menus: [CGPoint] = []
    var gestures: [String] = []
    var logs: [String] = []
    var opened = 0
}

/// A creature at the top of the main display in a window that is never ordered in, and its game. `nil` without a display.
@MainActor
private func playing(_ kind: MascotKind = .cat, energy: MascotEnergy = .playful) -> (MascotPlay, MascotView, NSPanel, Box)? {
    guard let screen = NSScreen.main else { return nil }
    let box = Box()
    let frame = CGRect(x: screen.frame.midX - 60, y: screen.frame.maxY - 80, width: 120, height: 80)
    let w = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    w.isReleasedWhenClosed = false
    let v = MascotView(kind: kind, energy: energy, backing: 2, seed: 3)
    v.setConditions(lowPower: false, reduceMotion: false)
    v.frame = w.contentView!.bounds
    w.contentView!.addSubview(v)
    v.move(to: MascotPlace(x: 60, y: 0), animated: false)
    v.onGesture = { box.gestures.append($0) }
    let play = MascotPlay()
    play.pointerWatch.listening = false
    play.mayGoOut = { false }
    play.onMenu = { box.menus.append($0) }
    play.onOpen = { box.opened += 1 }
    play.onLog = { box.logs.append($0) }
    play.attach(v, hangs: false, housing: true)
    play.configure(energy: energy, lowPower: false, reduceMotion: false)
    return (play, v, w, box)
}

private func event(_ type: NSEvent.EventType, at p: CGPoint, in window: NSWindow, flags: NSEvent.ModifierFlags = []) throws -> NSEvent {
    try #require(NSEvent.mouseEvent(with: type, location: p, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
                                    pressure: [.leftMouseUp, .rightMouseUp].contains(type) ? 0 : 1))
}

// MARK: the menu's rows

@MainActor @Suite(.serialized) struct MenuRowsWorkTests {
    /// The island's view of things: a question or a card keeps it from any game; the narrow ears of running work only from
    /// starting one itself. A game asked for from the menu minds neither the running work nor, in an ear, the open panel.
    @Test func whatTheIslandSays() {
        typealias B = PlayDirector.Blocks
        #expect(NotchIsland.playBlocks(panelOpen: false, told: .idle, view: .perch, seen: true) == [])
        #expect(NotchIsland.playBlocks(panelOpen: false, told: .idle, view: .nudge, seen: true) == [])
        #expect(NotchIsland.playBlocks(panelOpen: false, told: .busy, view: .mini, seen: true) == [.working])
        #expect(NotchIsland.playBlocks(panelOpen: false, told: .waiting, view: .mini, seen: true) == [.busy])
        for card in [IslandView.toast, .ask, .list, .dot] {
            #expect(NotchIsland.playBlocks(panelOpen: false, told: .busy, view: card, seen: true) == [.busy], "\(card)")
        }
        #expect(NotchIsland.playBlocks(panelOpen: true, told: .idle, view: .none, seen: true) == [.panel])
        #expect(NotchIsland.playBlocks(panelOpen: false, told: .idle, view: .none, seen: false) == [.hidden])
        #expect(NotchIsland.inviteForgives(hangs: false) == [.working, .panel])
        #expect(NotchIsland.inviteForgives(hangs: true) == [.working])
        #expect(B([.panel, .working]).names == "panel, working")
    }

    /// The director: a game it was asked for goes on through what it forgives, to its end; then those count again. A game
    /// it was teased into does not start with running work in the ears (as before).
    @Test func anInvitedGameGoesOnThroughWhatItForgives() {
        let zone = CGRect(x: -18, y: -24, width: 36, height: 30)
        var d = PlayDirector(zone: zone, moves: PlayCast.moves(.cat), level: .full, seed: 9)
        d.invite(at: 0, pointer: CGPoint(x: 10, y: 30), forgiving: [.working, .panel])
        var moves = 0
        for k in 1...25 {
            let t = Double(k) * 0.1
            let acts = d.tick(at: t, blocks: [.working, .panel])
            #expect(!acts.contains(.callBack), "at \(t)")
            if acts.contains(where: { if case .move = $0 { return true } else { return false } }) { moves += 1; d.finished(caught: false, now: t + 0.05) }
        }
        #expect(moves >= 1)
        #expect(d.stage == .play)
        // A question still calls it home.
        #expect(d.tick(at: 2.6, blocks: [.busy, .working]) == [.callBack])
        #expect(d.forgiving.isEmpty)
        // Not invited: running work keeps it from any stage.
        var e = PlayDirector(zone: zone, moves: PlayCast.moves(.cat), level: .full, seed: 9)
        #expect(e.see(CGPoint(x: 0, y: 0), at: 0, blocks: [.working]).isEmpty)
        #expect(e.stage == .calm)
    }

    /// The probe the checker wrote, as a test: "Play" from the menu while the panel is open or a tab is busy starts a game that
    /// makes a move and is not called back. The bat under the notch keeps out of the panel's way.
    @Test(arguments: [PlayDirector.Blocks.working, .panel, [.working, .panel]]) func playFromTheMenuWhileTheOwnerWorks(_ blocks: PlayDirector.Blocks) async throws {
        let (play, _, w, box) = try #require(playing())
        _ = w
        let home = try #require(play.homePoint)
        play.blocks = { blocks }
        play.pointerForTesting = CGPoint(x: home.x + 6, y: home.y - 30)
        let forgives = NotchIsland.inviteForgives(hangs: false)
        #expect(play.inviteRefusal(forgiving: forgives) == nil)
        #expect(play.invite(forgiving: forgives))
        for _ in 0..<12 where !box.logs.contains(where: { $0.hasPrefix("play: move") }) { try await Task.sleep(for: .milliseconds(100)) }
        #expect(box.logs.contains { $0.hasPrefix("play: move") }, "\(box.logs)")
        #expect(!box.logs.contains("play: callBack"), "\(box.logs)")
        play.interrupt(now: true)
    }

    @Test func whatStillKeepsAGameAway() throws {
        let (play, _, w, _) = try #require(playing())
        _ = w
        let home = try #require(play.homePoint)
        play.pointerForTesting = CGPoint(x: home.x + 6, y: home.y - 30)
        // The bat under the notch: the panel drops where it would play.
        play.blocks = { [.panel] }
        #expect(play.inviteRefusal(forgiving: NotchIsland.inviteForgives(hangs: true)) == "panel")
        #expect(!play.invite(forgiving: NotchIsland.inviteForgives(hangs: true)))
        // A question.
        play.blocks = { [.busy, .working] }
        #expect(play.inviteRefusal(forgiving: NotchIsland.inviteForgives(hangs: false)) == "busy")
        #expect(play.stage.hasPrefix("calm"))
    }
}

@MainActor @Suite(.serialized) struct StrollRequestTests {
    private func strolling(_ kind: MascotKind) -> (MascotStroll, MascotView, NSPanel)? {
        guard let (_, v, w, _) = playing(kind) else { return nil }
        let s = MascotStroll()
        s.pointerWatch.listening = false
        s.blocks = { (busy: false, panel: false, hidden: false) }
        s.attach(v)
        s.configure(energy: .normal, lowPower: false, reduceMotion: false)
        return (s, v, w)
    }

    /// "Take a Stroll" is offered and taken only when the creature could set out at once.
    @Test(arguments: kinds) func itGoesOnlyWhenItCan(_ kind: MascotKind) throws {
        let (s, v, w) = try #require(strolling(kind))
        _ = w
        #expect(s.requestRefusal() == nil)
        // The bat under the notch with the panel open (the island says "panel" only for it), news, not to be seen.
        let cases: [((busy: Bool, panel: Bool, hidden: Bool), String)] = [((false, true, false), "panel"), ((true, false, false), "busy"), ((false, false, true), "hidden")]
        for (b, why) in cases {
            s.blocks = { b }
            #expect(s.requestRefusal() == why)
            #expect(!s.request())
            #expect(s.lastRefusal == why)
            #expect(!s.isOut)
        }
        s.blocks = { (busy: false, panel: false, hidden: false) }
        v.tuck(true, animated: false)
        #expect(s.requestRefusal() == "tucked")
        v.tuck(false, animated: false)
        v.pause(.sessionAway)
        #expect(s.requestRefusal() == "paused: sessionAway")
        v.resume(.sessionAway)
        v.setConditions(lowPower: false, reduceMotion: true)
        #expect(s.requestRefusal() == "Reduce Motion")
    }
}

// MARK: clicks on the creature

@MainActor @Suite(.serialized) struct CreatureClickTests {
    @Test func theCatcherLiesOverTheZone() {
        let r = ClickCatcher.rect(home: CGPoint(x: 700, y: 950), zone: CGRect(x: -18, y: -24, width: 36, height: 30))
        #expect(r == CGRect(x: 678, y: 940, width: 44, height: 38))
    }

    /// The real catcher, far off every screen, with events sent to its own window: a right click (or a Control-click) is the
    /// creature's and is taken, a left click too, and its end is the island's own click. It never takes the keyboard.
    @Test func itTakesTheClicks() throws {
        let c = ClickCatcher()
        var presses: [Bool] = [], clicks = 0
        c.onPress = { presses.append($0) }
        c.onClick = { clicks += 1 }
        c.show(CGRect(x: -30000, y: -30000, width: 44, height: 38), level: .statusBar)
        defer { c.hide() }
        #expect(c.isShown && !c.panel.canBecomeKey && !c.panel.isKeyWindow && !c.panel.ignoresMouseEvents)
        let mid = CGPoint(x: 22, y: 19)
        c.panel.sendEvent(try event(.rightMouseDown, at: mid, in: c.panel))
        c.panel.sendEvent(try event(.rightMouseUp, at: mid, in: c.panel))
        #expect(presses == [true] && clicks == 0)
        c.panel.sendEvent(try event(.leftMouseDown, at: mid, in: c.panel, flags: .control))
        c.panel.sendEvent(try event(.leftMouseUp, at: mid, in: c.panel, flags: .control))
        #expect(presses == [true, true] && clicks == 0)
        c.panel.sendEvent(try event(.leftMouseDown, at: mid, in: c.panel))
        c.panel.sendEvent(try event(.leftMouseUp, at: mid, in: c.panel))
        #expect(presses == [true, true, false] && clicks == 1)
        c.hide()
        #expect(!c.isShown)
    }

    /// Through the game: a right click on the catcher gives a perk and the menu, a left one a boop and the island's click,
    /// whatever pointer was seen last (the demo's far pretended pointer once got in the way).
    @Test func throughTheGame() throws {
        let (play, _, w, box) = try #require(playing())
        _ = w
        let home = try #require(play.homePoint)
        play.pointerForTesting = CGPoint(x: home.x, y: home.y - 400)
        play.catcher.show(CGRect(x: -30000, y: -30000, width: 44, height: 38), level: .statusBar)
        defer { play.catcher.hide() }
        let mid = CGPoint(x: 22, y: 19)
        play.catcher.panel.sendEvent(try event(.rightMouseDown, at: mid, in: play.catcher.panel))
        #expect(box.menus.count == 1)
        #expect(box.gestures.contains("perk"))
        play.catcher.panel.sendEvent(try event(.rightMouseUp, at: mid, in: play.catcher.panel))
        play.catcher.panel.sendEvent(try event(.leftMouseDown, at: mid, in: play.catcher.panel))
        play.catcher.panel.sendEvent(try event(.leftMouseUp, at: mid, in: play.catcher.panel))
        #expect(box.opened == 1)
        #expect(box.menus.count == 1)
    }

    /// The island's resting hit area (the camera housing the bat hangs from): a right click or a Control-click is for the
    /// creature, a left click opens the panel as always.
    @Test func aRightClickOnTheIslandIsForTheCreature() throws {
        let window = IslandPanel()
        window.setFrame(CGRect(x: -30000, y: -30000, width: 185, height: 32), display: false)
        let hit = HitView(frame: CGRect(x: 0, y: 0, width: 185, height: 32))
        window.contentView = hit
        var right = 0, left = 0
        hit.onRightClick = { right += 1; return true }
        hit.onClick = { left += 1 }
        let mid = CGPoint(x: 90, y: 16)
        hit.rightMouseDown(with: try event(.rightMouseDown, at: mid, in: window))
        hit.mouseDown(with: try event(.leftMouseDown, at: mid, in: window, flags: .control))
        hit.mouseUp(with: try event(.leftMouseUp, at: mid, in: window, flags: .control))
        #expect(right == 2 && left == 0)
        hit.mouseDown(with: try event(.leftMouseDown, at: mid, in: window))
        hit.mouseUp(with: try event(.leftMouseUp, at: mid, in: window))
        #expect(right == 2 && left == 1)
        // No creature to answer: a Control-click is a click, as before.
        hit.onRightClick = { false }
        hit.mouseDown(with: try event(.leftMouseDown, at: mid, in: window, flags: .control))
        hit.mouseUp(with: try event(.leftMouseUp, at: mid, in: window, flags: .control))
        #expect(left == 2)
        window.close()
    }

    /// A click in one of our windows above the island (the accounts' panel and the creature's own menu hang at the menus'
    /// level) lies over the creature and is that window's, also where the creature is under it (pack7 integration). The
    /// body panel, the menu bar's items and the island's own windows lie below or beside it: there a click on the creature
    /// is still the creature's.
    @Test func aWindowAboveTheIslandKeepsItsClicks() {
        let island = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        #expect(MascotPlay.liesAbove(.popUpMenu, island: island))
        #expect(MascotPlay.liesAbove(.screenSaver, island: island))
        for below in [NSWindow.Level.floating, .statusBar, .mainMenu, island, .normal] { #expect(!MascotPlay.liesAbove(below, island: island), "\(below.rawValue)") }
        #expect(!MascotPlay.liesAbove(nil, island: island))
    }

    /// VoiceOver can choose a row: each one presses like a click.
    @Test func theRowsPress() throws {
        let v = MascotMenuView(items: MascotMenuItem.allCases, standIn: true)
        var chosen: [MascotMenuItem] = []
        v.run = { chosen.append($0) }
        let rows = try #require(v.accessibilityChildren() as? [NSAccessibilityElement])
        #expect(rows.count == 2)
        #expect(rows[1].accessibilityPerformPress())
        #expect(chosen == [.play])
    }
}

// MARK: the pointer at work in the panel

@Suite struct PointerInThePanelTests {
    let bar: CGFloat = 945, span: ClosedRange<CGFloat> = 620...890
    /// The panel drops right below the bar, as the owner's does.
    let panel = CGRect(x: 280, y: 345, width: 950, height: 600)

    @Test func atWorkInThePanelItIsNotNearTheBar() {
        let working = CGPoint(x: 700, y: bar - 60), creature = CGPoint(x: 760, y: bar + 12)
        #expect(StrollGuard.inPanel(working, panel: panel, barBottom: bar))
        #expect(!StrollGuard.hurry(pointer: working, creature: creature, barBottom: bar, span: span, panel: panel))
        // Without the panel, the same pointer sends it home (as before).
        #expect(StrollGuard.hurry(pointer: working, creature: creature, barBottom: bar, span: span))
        // On its way up: the top strip of the panel counts as the bar.
        let leaving = CGPoint(x: 700, y: bar - 20)
        #expect(!StrollGuard.inPanel(leaving, panel: panel, barBottom: bar))
        #expect(StrollGuard.hurry(pointer: leaving, creature: creature, barBottom: bar, span: span, panel: panel))
        // Right under the creature walking above it.
        #expect(StrollGuard.hurry(pointer: CGPoint(x: 760, y: bar - 40), creature: creature, barBottom: bar, span: span, panel: panel))
        // Outside the panel nothing changes.
        #expect(!StrollGuard.inPanel(CGPoint(x: 100, y: bar - 60), panel: panel, barBottom: bar))
        #expect(!StrollGuard.inPanel(working, panel: nil, barBottom: bar))
    }
}

// MARK: somebody at the Mac

@Suite struct CompanyTests {
    /// A sleeper wakes up for company, and company keeps it awake.
    @Test func companyWakesItAndKeepsItAwake() {
        var b = MascotBrain(now: 0, seed: 4, energy: .normal)
        var t = 0.0
        while b.mood != .asleep, t < 3000 {
            t = max(t + 0.5, b.nextWake ?? t + 1)
            if b.wake(now: t) != nil { _ = b.finished(steps: 5, now: t + 0.5) }
        }
        #expect(b.mood == .asleep)
        #expect(b.company(now: t + 1) == .wake)
        #expect(b.mood == .idle)
        _ = b.finished(steps: 10, now: t + 2)
        // Company every minute for half an hour: never drowsy.
        let start = t + 2
        var next = start + 60
        t = start
        while t < start + 1800 {
            t = max(t + 0.5, b.nextWake ?? t + 1)
            while next <= t { _ = b.company(now: next); next += 60 }
            if b.wake(now: t) != nil { _ = b.finished(steps: 5, now: t + 0.5) }
            #expect(b.mood != .drowsy && b.mood != .asleep, "at \(t - start) s")
        }
        // Paused: nothing.
        var p = MascotBrain(now: 0, seed: 5)
        p.pause(.tucked, now: 1)
        #expect(p.company(now: 2) == nil)
    }

    /// An hour at the Mac on Normal, in other apps: no terminal activity, the pointer never near the creature, but somebody
    /// types and clicks all the time. The real brain falls asleep after a few minutes; a due stroll wakes it and goes at the
    /// next look. Before (2026-12-18 morning) asleep refused every stroll, and only the first one came.
    @Test(arguments: 1...8 as ClosedRange<UInt64>) func anHourInOtherApps(_ seed: UInt64) {
        let (woke, went) = hour(seed: seed, rouse: true)
        let (_, before) = hour(seed: seed, rouse: false)
        print("an hour in other apps, seed \(seed): woken \(woke), strolls \(went) (before \(before))")
        #expect(woke >= 1, "seed \(seed): it never slept, the test proves nothing")
        #expect(went >= 2 && went <= 3, "seed \(seed): \(went) strolls (before: \(before))")
        #expect(before < went, "seed \(seed): \(went) vs \(before)")
    }

    private func hour(seed: UInt64, rouse: Bool) -> (woke: Int, went: Int) {
        var b = MascotBrain(now: 0, seed: seed, energy: .normal)
        var p = StrollPlanner(now: 0, seed: seed)
        p.configure(energy: .normal, lowPower: false, reduceMotion: false, now: 0)
        var t = 0.0, woke = 0, went = 0
        while t < 3600 {
            t = max(t + 0.5, b.nextWake ?? t + 1)
            if t >= p.due {
                var c = StrollPlanner.Conditions(sinceNear: 60, idle: 3)
                c.asleep = b.mood == .asleep || b.mood == .drowsy
                switch p.consider(.cat, now: t, c) {
                case .success:
                    went += 1
                    // Out for 15 s, then home: the brain did nothing meanwhile.
                    t += 15
                    p.finished(now: t)
                    continue
                case .failure(.sleepy) where rouse:
                    woke += 1
                    if b.company(now: t) != nil { _ = b.finished(steps: 20, now: t + 1.2); t += 1.2 }
                    continue
                case .failure:
                    break
                }
            }
            if b.wake(now: t) != nil { _ = b.finished(steps: 5, now: t + 0.6) }
        }
        return (woke, went)
    }
}
