import AppKit
import Testing
import TestWaits
@testable import NotchKit

private let gestures: [MascotGesture] = [.blink, .doubleBlink, .glance(x: 1, y: -0.6), .glance(x: -1, y: 0.8), .lookAround, .fidget, .stretch, .yawn, .trick(0), .trick(1), .trick(2), .trick(3),
                                         .dozeOff, .breathe, .dream, .wake, .pet, .petMore, .work, .alert, .nudge, .joy, .dismay, .hello]

/// Every step of a gesture at 60 steps per second, started in its mood.
private func play(_ g: MascotGesture, _ mood: MascotMood, _ see: (MascotPose, Double) -> Void) {
    var rig = MascotRig(base: MascotMoves.pose(mood, .bat)), t = 0.0
    rig.play(MascotMoves.script(g, .bat, mood: mood))
    see(rig.pose, 0)
    while rig.step(1.0 / 60), t < 10 { t += 1.0 / 60; see(rig.pose, t) }
    see(rig.pose, t)
}

private func look(_ s: MascotStance) -> MascotLook {
    var l = MascotLook()
    l.room = s.room; l.depth = s.depth; l.onBlack = s.onBlack
    return l
}

@Suite struct BatFigureTests {
    /// Under the notch it covers at most 24 pt and is not cut by its window; beside it, it stays inside its ear.
    @Test func itStaysInItsPlace() {
        var deepest: CGFloat = 0
        let ear = MascotStance.beside(.bat, height: 32)
        for mood in MascotMood.allCases {
            for g in gestures {
                play(g, mood) { p, t in
                    let b = BatFigure(p, look(.below)).bounds
                    deepest = max(deepest, b.maxY)
                    #expect(b.maxY <= 24, "\(mood) \(g.name) at \(t): \(b.maxY)")
                    #expect(max(-b.minX, b.maxX) <= PerchWindow.width / 2, "\(mood) \(g.name) at \(t): \(b)")
                    let e = BatFigure(p, look(ear)).bounds
                    #expect(max(-e.minX, e.maxX) * ear.scale <= 19 && e.maxY * ear.scale <= 32, "beside, \(mood) \(g.name) at \(t): \(e)")
                }
            }
        }
        #expect(deepest > 20)
    }

    @Test func theLoopStartsAndEndsOnItsFeet() {
        let hanging = MascotMoves.pose(.idle, .bat)
        let a = BatFigure(hanging.with([.flight: 0.001]), look(.below)), b = BatFigure(hanging.with([.flight: 0.999]), look(.below)), c = BatFigure(hanging, look(.below))
        for f in [a, b] {
            #expect(f.flight != nil)
            #expect(abs(f.bounds.midX - c.bounds.midX) < 0.6 && abs(f.bounds.maxY - c.bounds.maxY) < 1)
        }
        #expect(c.flight == nil)
        // Upright in the middle: the ears point up.
        let top = BatFigure(hanging.with([.flight: 0.5]), look(.below))
        #expect(top.ears[0].concatenating(top.head).ty < pt(0, 5).applying(top.body).y)
    }

    @Test func aSecondResultDoesNotTearItOutOfTheAir() {
        var rig = MascotRig(base: MascotMoves.pose(.done, .bat))
        rig.play(MascotMoves.script(.joy, .bat, mood: .done))
        for _ in 0..<40 { rig.step(1.0 / 60) }
        let before = rig.pose[.flight]
        #expect(before > 0.2 && before < 0.8)
        rig.play(MascotMoves.script(.joy, .bat, mood: .done))
        var last = before
        for _ in 0..<60 where last < 1 { rig.step(1.0 / 60); #expect(rig.pose[.flight] >= last); last = rig.pose[.flight] }
        #expect(last == 1)
        // The next one flies again.
        while rig.step(1.0 / 60) {}
        rig.play(MascotMoves.script(.joy, .bat, mood: .done))
        for _ in 0..<40 { rig.step(1.0 / 60) }
        #expect(rig.pose[.flight] > 0.2 && rig.pose[.flight] < 0.8)
    }
}

@MainActor @Suite struct HangingWindowTests {
    @Test func theHangingWindowLetsEveryClickThrough() {
        let mascot = MascotView(kind: .bat, energy: .normal, backing: 2, seed: 1)
        let w = PerchWindow(mascot, level: .floating)
        #expect(w.panel.ignoresMouseEvents && !w.panel.canBecomeKey && !w.panel.isVisible)
        #expect(mascot.window === w.panel)
        w.close()
    }
}

@Suite struct PerchZoneTests {
    // The built-in display of this Mac; its main screen ends at y 1117.
    let zone = PerchZone(edge: CGPoint(x: 864, y: 1085))

    @Test func itStepsAsideForTheButtonsOfATiledWindow() {
        // Right half of the screen: close, minimise and zoom lie just right of the middle.
        let right = CGRect(x: 864, y: 33, width: 864, height: 1084), left = CGRect(x: 0, y: 33, width: 864, height: 1084)
        #expect(zone.freeSpot(windows: [right, left], mainTop: 1117) == -58)
        // Behind a window that covers everything they do not count.
        #expect(zone.freeSpot(windows: [CGRect(x: 0, y: 33, width: 1728, height: 1084), right], mainTop: 1117) == 0)
        // Nowhere to go: it stays up.
        let three = [905.0, 850, 790].map { CGRect(x: $0, y: 33, width: 400, height: 500) }
        #expect(zone.freeSpot(windows: three, mainTop: 1117) == nil)
        // Lower windows are out of reach.
        #expect(zone.freeSpot(windows: [CGRect(x: 850, y: 120, width: 600, height: 500)], mainTop: 1117) == 0)
    }
}

/// The watch without its event monitors: pointer, windows and the main display are pretended.
@MainActor @Suite struct PerchWatchTests {
    private final class Log { var up: [Bool] = [], spots: [CGFloat] = [], noticed = 0 }

    /// The edge (864, 1085) and the windows below are on a 16-inch MacBook Pro at its default size, 1728 × 1117 pt with a
    /// 32 pt notch, as the main display. The watch is told so: the machine running the tests may have any other main
    /// display (a hosted CI runner's is a virtual one without a notch, and there no button lay under the bat).
    private static let mainTop: CGFloat = 1117

    /// Where the MacBook's display stands among the others. Window frames, as the window server gives them, count y down
    /// from the top of the main display.
    struct Desk: Sendable, CustomTestStringConvertible {
        var name: String, main: CGRect, macBook: CGRect
        /// The MacBook's display is the main one.
        static let alone = Desk(name: "the main display", main: CGRect(x: 0, y: 0, width: 1728, height: 1117),
                                macBook: CGRect(x: 0, y: 0, width: 1728, height: 1117))
        /// Beside a main display without a notch, 1024 × 768 like a hosted CI runner's virtual one.
        static let beside = Desk(name: "beside a small main display", main: CGRect(x: 0, y: 0, width: 1024, height: 768),
                                 macBook: CGRect(x: 1024, y: 0, width: 1728, height: 1117))
        /// Under a big external main display.
        static let below = Desk(name: "below a big main display", main: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                                macBook: CGRect(x: 416, y: -1117, width: 1728, height: 1117))
        var testDescription: String { name }
        /// The middle of the notch's lower edge, AppKit global.
        var edge: CGPoint { CGPoint(x: macBook.minX + 864, y: macBook.maxY - 32) }
        /// A window placed from the top left of the MacBook's display.
        func window(_ r: CGRect) -> CGRect { r.offsetBy(dx: macBook.minX, dy: main.maxY - macBook.maxY) }
    }

    private func watch(_ log: Log, edge: CGPoint = CGPoint(x: 864, y: 1085), mainTop: CGFloat = Self.mainTop, pointer: CGPoint = CGPoint(x: 200, y: 200),
                       windows: [CGRect] = []) -> PerchWatch {
        let w = PerchWatch()
        w.edge = { edge }
        w.mainTopForTesting = mainTop
        w.pointerForTesting = pointer
        w.windowsForTesting = windows
        w.onChange = { log.up.append($0); log.spots.append($1) }
        w.onPointer = { _ in log.noticed += 1 }
        w.start(listening: false)
        return w
    }

    /// The pointer never sends it up: it hangs on to be seen and teased into a game (owner, 2026-12-18: before, it pulled
    /// itself up as soon as the pointer came near, the only creature that fled). It keeps hearing the pointer.
    @Test func thePointerNeverSendsItUp() async throws {
        let log = Log(), w = watch(log)
        #expect(log.up == [false])
        w.pointerForTesting = CGPoint(x: 864, y: 900)
        #expect(log.up == [false] && log.noticed == 1) // near enough to look at
        for p in [CGPoint(x: 870, y: 1060), CGPoint(x: 870, y: 1050), CGPoint(x: 864, y: 1070)] {
            w.pointerForTesting = p
            #expect(!w.away && log.up == [false], "\(p)")
        }
        #expect(log.noticed == 4)
        // Nor later: moving to another spot takes half a second.
        try await Task.sleep(for: .milliseconds(700))
        #expect(log.up == [false])
        w.stop()
        // Nor when a card comes down onto a pointer that rests below the notch and takes the bat along.
        var edge = CGPoint(x: 864, y: 1085)
        let carried = watch(Log(), pointer: CGPoint(x: 870, y: 935))
        carried.edge = { edge }
        edge.y = 963
        carried.edgeMoved()
        #expect(!carried.away && carried.reason == "")
        carried.stop()
    }

    @Test func theOpenPanelSendsItUp() {
        let w = watch(Log())
        w.panelOpen = true
        #expect(w.away && w.reason == "panel")
        w.panelOpen = false
        #expect(!w.away)
        w.stop()
    }

    /// Window buttons under it send it to another spot of the edge, out of sight, or up when they are everywhere. The notch
    /// need not be on the main display: the window server counts the windows' y from the main display's top, and
    /// the bat still finds the buttons of the windows on its own display, and only those.
    @Test(arguments: [Desk.alone, .beside, .below]) func itMakesRoomForWindowButtons(_ desk: Desk) async {
        let buttons = [905.0, 850, 790].map { desk.window(CGRect(x: $0, y: 33, width: 400, height: 500)) }
        let crowded = Log(), c = watch(crowded, edge: desk.edge, mainTop: desk.main.maxY, windows: buttons)
        #expect(crowded.up == [true] && c.reason == "window buttons")
        c.stop()
        if desk.macBook != desk.main {
            // A window as far below the main display's top as the MacBook's menu bar is tall is somewhere else.
            let elsewhere = Log(), e = watch(elsewhere, edge: desk.edge, mainTop: desk.main.maxY,
                                             windows: [CGRect(x: desk.edge.x - 40, y: 33, width: 400, height: 500)])
            #expect(elsewhere.up == [false] && e.spot == 0)
            e.stop()
        }
        let log = Log(), w = watch(log, edge: desk.edge, mainTop: desk.main.maxY)
        w.windowsForTesting = [desk.window(CGRect(x: 864, y: 33, width: 864, height: 1084))]
        w.look()
        w.apply()
        #expect(log.up == [false, true] && w.spot == 0)
        await until { !w.away }
        #expect(log.up == [false, true, false] && log.spots.last == -58)
        // The middle is free again: no reason to move.
        w.windowsForTesting = []
        w.look()
        w.apply()
        #expect(log.up.count == 3 && w.spot == -58)
        w.stop()
    }
}

@Suite struct PerchBrainTests {
    @Test func tuckedMeansPausedAndComingBackMeansALook() {
        var brain = MascotBrain(now: 0, seed: 1)
        brain.pause(.tucked, now: 5)
        #expect(brain.nextWake == nil)
        #expect(brain.resume(.tucked, now: 9) == .hello)
        var asking = MascotBrain(now: 0, seed: 1)
        asking.pause(.tucked, now: 1)
        #expect(asking.handle(.status(.waiting, fresh: true), now: 2) == nil)
        #expect(asking.resume(.tucked, now: 60) == .nudge)
        // It does not wake up for a pointer that was near.
        var asleep = MascotBrain(now: 0, seed: 1)
        while asleep.mood != .asleep { let t = asleep.nextWake!; if asleep.wake(now: t) != nil { asleep.finished(steps: 4, now: t + 0.5) } }
        asleep.pause(.tucked, now: 5000)
        #expect(asleep.resume(.tucked, now: 5001) == nil && asleep.mood == .asleep)
    }

    @Test func theEyesFollowThePointerWithinTheBudget() {
        var brain = MascotBrain(now: 0, seed: 1)
        guard case .glance(let x, let y) = brain.follow(dx: 100, dy: 0, now: 1) else { Issue.record("no glance"); return }
        #expect(x == 1 && y == 0)
        #expect(brain.follow(dx: -100, dy: 0, now: 1.1) == nil)
        brain.finished(steps: 8, now: 1.3)
        // The same direction again is no news, another one is.
        #expect(brain.follow(dx: 110, dy: 4, now: 2) == nil)
        #expect(brain.follow(dx: -100, dy: 20, now: 2.1) != nil)
        brain.finished(steps: 8, now: 2.4)
        // A pointer that never rests: the purse sets the pace.
        var steps = 0, t = 3.0
        for i in 0..<600 {
            t += 0.5
            if brain.follow(dx: i % 2 == 0 ? 100 : -100, dy: 10, now: t) != nil { steps += 8; brain.finished(steps: 8, now: t + 0.3) }
        }
        #expect(Double(steps) / 300 <= brain.income * 1.5)
        // A question is asked straight at the user.
        brain = MascotBrain(now: 0, seed: 1)
        _ = brain.handle(.status(.waiting, fresh: true), now: 1)
        brain.finished(steps: 1, now: 3)
        #expect(brain.follow(dx: 100, dy: 0, now: 4) == nil)
    }
}
