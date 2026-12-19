import AppKit
import Testing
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
    @Test func neverCoversMoreThan24PointsBelowTheNotch() {
        var deepest: CGFloat = 0
        for mood in MascotMood.allCases {
            for g in gestures {
                play(g, mood) { p, t in
                    let b = BatFigure(p, look(.below)).bounds
                    deepest = max(deepest, b.maxY)
                    #expect(b.maxY <= 24, "\(mood) \(g.name) at \(t): \(b.maxY)")
                    #expect(max(-b.minX, b.maxX) <= PerchWindow.width / 2, "\(mood) \(g.name) at \(t): \(b)")
                }
            }
        }
        #expect(deepest > 20)
    }

    @Test func besideItStaysInsideItsEar() {
        let s = MascotStance.beside(.bat, height: 32)
        for mood in MascotMood.allCases {
            for g in gestures {
                play(g, mood) { p, t in
                    let b = BatFigure(p, look(s)).bounds
                    #expect(max(-b.minX, b.maxX) * s.scale <= 19 && b.maxY * s.scale <= 32, "\(mood) \(g.name) at \(t): \(b)")
                }
            }
        }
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

    @Test func theLightStaysUpperLeft() {
        for pose in [MascotMoves.pose(.busy, .bat), MascotMoves.pose(.busy, .bat).with([.rot: 30, .nod: -12]), MascotMoves.pose(.busy, .bat).with([.flight: 0.5])] {
            let f = BatFigure(pose, look(.below))
            let o = CGPoint.zero.applying(f.head), q = f.light.applying(f.head)
            #expect(q.x < o.x && q.y < o.y)
        }
    }

    @Test func sleepClosesTheWingsOverTheFace() {
        let idle = BatFigure(MascotMoves.pose(.idle, .bat), look(.below)), asleep = BatFigure(MascotMoves.pose(.asleep, .bat), look(.below))
        // The eyes sit at y 12.3 of the head, 3.1 to each side.
        let eye = pt(3.1, 13.4)
        #expect(!BatFigure.outline(idle.right).contains(eye))
        #expect(BatFigure.outline(asleep.right).contains(eye))
    }
}

/// Stills at real size: a glance must be enough.
@MainActor @Suite struct BatMoodPictureTests {
    private func pixels(_ mood: MascotMood, _ perch: MascotPerch, _ wall: MascotSheet.Wall, backing: CGFloat) -> [UInt8] {
        let layer = MascotSheet.scene(.bat, MascotSheet.pose(.bat, mood), mood, perch: perch, unit: 1, backing: backing, wall: wall.colors, half: 23)
        let image = MascotSheet.image(layer, size: layer.frame.size, backing: backing)!
        return [UInt8](image.dataProvider!.data! as Data)
    }

    /// Share of the picture where two stills clearly differ.
    private func distance(_ a: [UInt8], _ b: [UInt8]) -> Double {
        var n = 0
        for i in stride(from: 0, to: min(a.count, b.count), by: 4) where max(abs(Int(a[i]) - Int(b[i])), abs(Int(a[i + 1]) - Int(b[i + 1])), abs(Int(a[i + 2]) - Int(b[i + 2]))) > 48 { n += 1 }
        return Double(n) / Double(a.count / 4)
    }

    @Test func moodsDifferAtRealSize() {
        let moods: [MascotMood] = [.idle, .asleep, .busy, .waiting, .done, .failed]
        for perch in MascotPerch.allCases {
            for wall in [MascotSheet.Wall.dusk, .light, .dark] {
                for backing in [1.0, 2.0] {
                    let pictures = moods.map { pixels($0, perch, wall, backing: backing) }
                    for i in moods.indices { for j in moods.indices where j > i {
                        let d = distance(pictures[i], pictures[j])
                        // Idle and asleep are neighbours on purpose (the closed eyes are gone: ~19 of 1680 pixels at 1x).
                        #expect(d > (i == 0 && j == 1 ? 0.01 : 0.03), "\(perch) \(wall) \(backing)x: \(moods[i]) and \(moods[j]) differ in \(d)")
                    } }
                    #expect(distance(pictures[0], pictures[2]) > 0.035)
                }
            }
        }
    }

    @Test func besideItIsReadableOnBlack() {
        // On its black ear the silhouette has to stand out: count pixels that are clearly not black.
        let layer = MascotSheet.scene(.bat, MascotSheet.pose(.bat, .idle), .idle, perch: .beside, unit: 1, backing: 2, wall: MascotSheet.Wall.black.colors)
        let image = MascotSheet.image(layer, size: layer.frame.size, backing: 2)!
        let data = [UInt8](image.dataProvider!.data! as Data)
        let lit = stride(from: 0, to: data.count, by: 4).filter { max(data[$0], data[$0 + 1], data[$0 + 2]) > 60 }.count
        #expect(lit > 300)
    }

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

    @Test func itLeavesWhenThePointerComesNear() {
        #expect(zone.isNear(CGPoint(x: 864, y: 1070), spot: 0, away: false))
        #expect(zone.isNear(CGPoint(x: 900, y: 1040), spot: 0, away: false))
        #expect(!zone.isNear(CGPoint(x: 864, y: 1000), spot: 0, away: false))
        #expect(!zone.isNear(CGPoint(x: 940, y: 1070), spot: 0, away: false))
        // Hung up at the side, the side counts.
        #expect(zone.isNear(CGPoint(x: 800, y: 1070), spot: -58, away: false))
        #expect(!zone.isNear(CGPoint(x: 864, y: 1070), spot: -58, away: false))
    }

    @Test func aPointerOnTheNotchIsWelcome() {
        #expect(!zone.isNear(CGPoint(x: 864, y: 1090), spot: 0, away: false))
        #expect(!zone.isNear(CGPoint(x: 864, y: 1090), spot: 0, away: true))
    }

    @Test func comingBackNeedsMoreDistance() {
        let p = CGPoint(x: 864 + PerchZone.half + PerchZone.shy + 5, y: 1070)
        #expect(!zone.isNear(p, spot: 0, away: false))
        #expect(zone.isNear(p, spot: 0, away: true))
    }

    @Test func aWindowThatOnlyFillsTheScreenIsFine() {
        #expect(zone.freeSpot(windows: [CGRect(x: 0, y: 33, width: 1728, height: 1084)], mainTop: 1117) == 0)
        #expect(zone.freeSpot(windows: [], mainTop: 1117) == 0)
    }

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
        try await Task.sleep(for: .milliseconds(900))
        #expect(log.up == [false])
        w.stop()
    }

    @Test func theNearerThePointerTheOftenerItLooks() {
        let zone = PerchZone(edge: CGPoint(x: 864, y: 1085))
        #expect(zone.pause(CGPoint(x: 864, y: 1060), spot: 0) == PerchZone.quick)
        #expect(zone.pause(CGPoint(x: -100, y: 1900), spot: 0) == PerchZone.slow)
        var last = 0.0
        for y in stride(from: 1060.0, through: 0, by: -20) {
            let p = CGPoint(x: 864, y: y), t = zone.pause(p, spot: 0)
            #expect(t >= last)
            last = t
            // Between two looks not even a fast pointer gets from out of reach to where the bat hangs.
            let way = 1085 - PerchZone.reach - y
            #expect(t <= PerchZone.quick || 4000 * t <= way - PerchZone.shy + 0.001)
        }
    }

    @Test func itFollowsAMovingPointerAndRestsWithIt() async throws {
        let log = Log(), w = PerchWatch()
        var way = (0...6).map { CGPoint(x: 864, y: 700 + 60 * Double($0)) }
        w.edge = { CGPoint(x: 864, y: 1085) }
        w.mainTopForTesting = Self.mainTop
        w.windowsForTesting = []
        w.onChange = { up, _ in log.up.append(up) }
        w.locate = { way.count > 1 ? way.removeFirst() : way[0] }
        w.start(listening: false)
        w.follow()
        #expect(w.isFollowing)
        for _ in 0..<100 where w.isFollowing { try await Task.sleep(for: .milliseconds(30)) }
        #expect(!w.isFollowing && log.up == [false]) // it came near, the bat hangs on; nobody looks any more
        let looks = w.pointerEvents
        try await Task.sleep(for: .milliseconds(400))
        #expect(w.pointerEvents == looks)
        w.stop()
    }

    @Test func aPointerThatIsAlreadyThereLetsItHang() {
        let log = Log(), w = watch(log, pointer: CGPoint(x: 864, y: 1070))
        #expect(log.up == [false])
        w.stop()
    }

    @Test func aCardThatOpensOntoThePointerTakesItAlong() {
        // The pointer rests 150 pt below the notch; a card 122 pt high comes down and the bat with it.
        var edge = CGPoint(x: 864, y: 1085)
        let w = PerchWatch()
        w.edge = { edge }
        w.mainTopForTesting = Self.mainTop
        w.windowsForTesting = []
        w.pointerForTesting = CGPoint(x: 870, y: 935)
        w.start(listening: false)
        #expect(!w.away)
        edge.y = 963
        w.edgeMoved()
        #expect(!w.away && w.reason == "")
        w.stop()
    }

    @Test func thePanelAndWindowButtonsSendItUp() {
        let log = Log(), w = watch(log)
        w.panelOpen = true
        #expect(w.away && w.reason == "panel")
        w.panelOpen = false
        #expect(!w.away)
        w.stop()
        // Buttons everywhere along the edge, the rightmost window in front.
        let crowded = Log(), c = watch(crowded, windows: [905.0, 850, 790].map { CGRect(x: $0, y: 33, width: 400, height: 500) })
        #expect(crowded.up == [true] && c.reason == "window buttons")
        c.stop()
    }

    @Test func itMovesOverOutOfSightAndStaysThere() async throws {
        let log = Log(), w = watch(log)
        w.windowsForTesting = [CGRect(x: 864, y: 33, width: 864, height: 1084)]
        w.look()
        w.apply()
        #expect(log.up == [false, true] && w.spot == 0)
        for _ in 0..<40 where w.away { try await Task.sleep(for: .milliseconds(50)) }
        #expect(log.up == [false, true, false] && log.spots.last == -58)
        // The middle is free again: no reason to move.
        w.windowsForTesting = []
        w.look()
        w.apply()
        #expect(log.up.count == 3 && w.spot == -58)
        w.stop()
    }

    /// The notch need not be on the main display: the window server counts the windows' y from the main display's top, and
    /// the bat still finds the buttons of the windows on its own display, and only those.
    @Test(arguments: [Desk.beside, Desk.below]) func theNotchNeedNotBeOnTheMainDisplay(_ desk: Desk) async throws {
        let buttons = [905.0, 850, 790].map { desk.window(CGRect(x: $0, y: 33, width: 400, height: 500)) }
        let crowded = Log(), c = watch(crowded, edge: desk.edge, mainTop: desk.main.maxY, windows: buttons)
        #expect(crowded.up == [true] && c.reason == "window buttons")
        c.stop()
        // A window as far below the main display's top as the MacBook's menu bar is tall is somewhere else.
        let elsewhere = Log(), e = watch(elsewhere, edge: desk.edge, mainTop: desk.main.maxY,
                                         windows: [CGRect(x: desk.edge.x - 40, y: 33, width: 400, height: 500)])
        #expect(elsewhere.up == [false] && e.spot == 0)
        e.stop()
        let log = Log(), w = watch(log, edge: desk.edge, mainTop: desk.main.maxY)
        w.windowsForTesting = [desk.window(CGRect(x: 864, y: 33, width: 864, height: 1084))]
        w.look()
        w.apply()
        #expect(log.up == [false, true] && w.spot == 0)
        for _ in 0..<40 where w.away { try await Task.sleep(for: .milliseconds(50)) }
        #expect(log.up == [false, true, false] && log.spots.last == -58)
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
