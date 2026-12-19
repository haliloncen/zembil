import CoreGraphics
import Testing
@testable import NotchKit

/// Plays the scheduler and the rig together on a fake clock, the way `MascotView` does, and keeps a diary.
private struct Life {
    var now = 1000.0
    var brain: MascotBrain
    var rig: MascotRig
    var kind: MascotKind
    var diary: [(at: Double, gesture: MascotGesture)] = []
    var steps = 0
    var pointer: (dx: Double, dy: Double)?

    init(_ kind: MascotKind = .cat, energy: MascotEnergy = .normal, seed: UInt64 = 7) {
        self.kind = kind
        brain = MascotBrain(now: 1000, seed: seed, energy: energy)
        rig = MascotRig(base: MascotMoves.pose(.idle, kind))
    }

    mutating func act(_ g: MascotGesture?) {
        if rig.base != MascotMoves.pose(brain.mood, kind) { rig.setBase(MascotMoves.pose(brain.mood, kind)) }
        if let g { diary.append((now, g)); rig.play(MascotMoves.script(g, kind, mood: brain.mood)) }
        guard rig.isMoving else { return }
        var drawn = rig.pose, burst = 0
        while rig.step(1 / rig.rate) {
            now += 1 / rig.rate
            if let h = rig.hold, h > 0.15 { rig.skip(h); now += h }
            if MascotRig.differs(drawn, rig.pose) { burst += 1; drawn = rig.pose }
        }
        steps += burst + 1
        if brain.finished(steps: burst + 1, now: now) { act(nil) }
    }

    mutating func tell(_ e: MascotBrain.Event) { act(brain.handle(e, now: now)) }

    mutating func live(_ seconds: Double) {
        let end = now + seconds
        while now < end {
            guard let at = brain.nextWake, at <= end else { now = end; return }
            now = max(now, at)
            act(brain.wake(now: now, pointer: pointer))
        }
    }

    func count(_ match: (MascotGesture) -> Bool) -> Int { diary.filter { match($0.gesture) }.count }
}

@Suite struct MascotBrainTests {
    @Test func idleLifeStaysInsideTheBudget() {
        // Drawn steps per second are the cost; docs/v2/mascot.md has the price of one.
        for energy in MascotEnergy.allCases {
            for seed in 1...12 as ClosedRange<UInt64> {
                var life = Life(MascotKind.allCases[Int(seed) % MascotKind.allCases.count], energy: energy, seed: seed)
                life.live(180)
                let perSecond = Double(life.steps) / 180
                #expect(perSecond <= life.brain.income * 1.3, "\(energy) \(seed): \(perSecond)")
                #expect(life.diary.count >= (energy == .calm ? 6 : 20), "\(energy) \(seed) is dull: \(life.diary.count)")
            }
        }
    }

    /// The averages quoted in docs/v2/mascot.md; printed so that the document can be checked.
    @Test func averagePace() {
        for energy in MascotEnergy.allCases {
            var row: [String] = []
            for kind in MascotKind.allCases {
                var steps = 0, gestures = 0
                for seed in 1...20 as ClosedRange<UInt64> {
                    var life = Life(kind, energy: energy, seed: seed)
                    life.live(180)
                    steps += life.steps; gestures += life.diary.count
                }
                let pace = Double(steps) / 3600
                row.append("\(kind.rawValue) \((pace * 100).rounded() / 100) steps/s, \(gestures / 60) gestures/min")
                #expect(pace < life(energy) * 1.1)
            }
            print("pace \(energy.rawValue): \(row.joined(separator: "; "))")
        }
        func life(_ e: MascotEnergy) -> Double { MascotBrain(now: 0, seed: 1, energy: e).income }
    }

    @Test func calmAndLowPowerAreRarer() {
        func steps(_ energy: MascotEnergy, low: Bool = false) -> Int {
            (1...10 as ClosedRange<UInt64>).reduce(0) { sum, seed in
                var life = Life(.bat, energy: energy, seed: seed)
                life.brain.lowPower = low
                life.live(120)
                return sum + life.steps
            }
        }
        let normal = steps(.normal)
        #expect(steps(.calm) < normal)
        #expect(steps(.normal, low: true) < normal * 3 / 4)
        #expect(steps(.playful) > normal)
    }

    @Test func timingIsIrregular() {
        var life = Life(.cursor, seed: 3)
        life.live(180)
        let gaps = zip(life.diary, life.diary.dropFirst()).map { $1.at - $0.at }
        let mean = gaps.reduce(0, +) / Double(gaps.count)
        let spread = (gaps.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(gaps.count)).squareRoot()
        #expect(spread > mean * 0.3)
        // And no gesture but a blink follows itself.
        for (a, b) in zip(life.diary, life.diary.dropFirst()) where a.gesture != .blink && a.gesture != .doubleBlink { #expect(a.gesture != b.gesture) }
    }

    @Test func fallsAsleepAndWakesOnTheNextEvent() {
        var life = Life(.bat)
        life.live(life.brain.sleepAfter * 0.7)
        #expect(life.brain.mood == .idle)
        life.live(life.brain.sleepAfter)
        #expect(life.brain.mood == .asleep)
        #expect(life.count { $0 == .dozeOff } == 1)
        let before = life.steps, t = life.now
        life.live(600)
        #expect(life.brain.mood == .asleep)
        #expect(Double(life.steps - before) / (life.now - t) < 3)
        life.tell(.status(.busy, fresh: false))
        #expect(life.diary.last?.gesture == .wake)
        #expect(life.brain.mood == .busy)
        // Work keeps it awake.
        life.live(1200)
        #expect(life.brain.mood == .busy)
        life.tell(.status(.idle, fresh: false))
        #expect(life.brain.mood == .idle)
    }

    @Test func deepSleepGetsQuieter() {
        var life = Life(.drop, seed: 5)
        life.live(600)
        #expect(life.brain.mood == .asleep)
        let a = life.diary.count
        life.live(600)
        let b = life.diary.count
        life.live(3600)
        let c = life.diary.count
        life.live(600)
        #expect(life.diary.count - c < b - a)
    }

    @Test func statusDecidesAndEndsByItself() {
        var life = Life(.cat)
        life.tell(.status(.done, fresh: true))
        #expect(life.diary.last?.gesture == .joy && life.brain.mood == .done)
        life.live(5)
        #expect(life.brain.mood == .idle)
        life.tell(.status(.failed, fresh: true))
        #expect(life.diary.last?.gesture == .dismay && life.brain.mood == .failed)
        life.live(9)
        #expect(life.brain.mood == .idle)
        // The same result drawn again is no event.
        let n = life.diary.count
        life.tell(.status(.failed, fresh: false))
        #expect(life.diary.count == n)
    }

    @Test func waitingAsksLessAndLessOften() {
        var life = Life(.cursor)
        life.tell(.status(.waiting, fresh: true))
        #expect(life.diary.last?.gesture == .alert)
        let start = life.now
        life.live(900)
        let nudges = life.diary.filter { $0.gesture == .nudge }.map { $0.at - start }
        #expect(nudges.first! > 12)
        #expect(nudges.count >= 4 && nudges.count <= 12)
        #expect(nudges[3] - nudges[2] > nudges[0])
        #expect(life.brain.mood == .waiting)
    }

    @Test func strongerGesturesAreNotInterrupted() {
        var brain = MascotBrain(now: 0, seed: 1)
        #expect(brain.handle(.status(.waiting, fresh: true), now: 1) == .alert)
        // Petting and the panel do not cut the alert short, another alert may.
        #expect(brain.handle(.panel(open: true), now: 1.1) == nil)
        #expect(brain.handle(.pointer(over: true), now: 1.2) == nil)
        #expect(brain.running == .alert)
        #expect(brain.handle(.status(.waiting, fresh: true), now: 1.3) == .alert)
        // A quieter idle event changes the mood but not the running gesture.
        #expect(brain.handle(.status(.idle, fresh: false), now: 1.4) == nil)
        #expect(brain.mood == .idle && brain.running == .alert)
    }

    @Test func aPointerThatOnlyCrossesIsNotACaress() {
        var brain = MascotBrain(now: 0, seed: 1)
        #expect(brain.handle(.pointer(over: true), now: 1) == nil)
        #expect(brain.nextWake! < 1.2)
        #expect(brain.handle(.pointer(over: false), now: 1.05) == nil)
        #expect(brain.wake(now: brain.nextWake!) != .pet)

        var life = Life(.cat)
        life.tell(.pointer(over: true))
        life.live(12)
        #expect(life.count { $0 == .pet } == 1)
        #expect(life.count { $0 == .petMore } == 3)
    }

    @Test func pauseMeansNothingAtAll() {
        for reason in MascotBrain.Pause.allCases {
            var brain = MascotBrain(now: 0, seed: 1)
            #expect(brain.nextWake != nil)
            brain.pause(reason, now: 5)
            #expect(brain.nextWake == nil && brain.running == nil)
            #expect(brain.handle(.status(.waiting, fresh: true), now: 6) == nil)
            #expect(brain.wake(now: 7) == nil)
            #expect(brain.finished(steps: 3, now: 8) == false)
            #expect(brain.nextWake == nil)
            // The mood was remembered, the life comes back.
            #expect(brain.mood == .waiting)
            _ = brain.resume(reason, now: 9)
            #expect(brain.nextWake != nil || brain.running != nil)
        }
        // Two reasons: both must go.
        var brain = MascotBrain(now: 0, seed: 1)
        brain.pause(.displaysAsleep, now: 1)
        brain.pause(.sessionAway, now: 2)
        #expect(brain.resume(.displaysAsleep, now: 3) == nil)
        #expect(brain.nextWake == nil)
        #expect(brain.resume(.sessionAway, now: 4) == .wake)
    }

    @Test func reduceMotionOnlyBlinks() {
        var life = Life(.drop)
        life.brain.reduceMotion = true
        life.tell(.status(.waiting, fresh: true))
        life.live(60)
        life.tell(.status(.done, fresh: true))
        life.live(300)
        #expect(!life.diary.isEmpty)
        #expect(life.diary.allSatisfy { $0.gesture == .blink || $0.gesture == .doubleBlink })
    }

    @Test func looksAtANearPointer() {
        var near = 0
        for seed in 1...20 as ClosedRange<UInt64> {
            var life = Life(.cursor, seed: seed)
            life.pointer = (120, 160)
            life.live(90)
            near += life.count { if case .glance(let x, let y) = $0 { return abs(x - 0.69) < 0.02 && abs(y - 0.92) < 0.02 } else { return false } }
        }
        #expect(near >= 20)
    }

    @Test func reactionsGoIntoDebtAndIdleLifePaysItBack() {
        var life = Life(.bat)
        for i in 0..<12 { life.tell(.status(i % 2 == 0 ? .done : .failed, fresh: true)) }
        #expect(life.brain.purse < 0)
        let n = life.diary.count
        life.live(12)
        #expect(life.diary.count - n <= 2)
        life.live(300)
        #expect(life.brain.purse > -10)
    }
}

@Suite struct MascotRigTests {
    @Test func everyGestureEndsAtRestInItsMood() {
        let gestures: [MascotGesture] = [.blink, .doubleBlink, .glance(x: 1, y: -1), .lookAround, .fidget, .stretch, .yawn, .trick(0), .trick(1), .trick(2), .trick(3),
                                         .dozeOff, .breathe, .dream, .wake, .pet, .petMore, .work, .alert, .nudge, .joy, .dismay, .hello, .arrive]
        for kind in MascotKind.allCases {
            for mood in MascotMood.allCases {
                for g in gestures {
                    let base = MascotMoves.pose(mood, kind)
                    var rig = MascotRig(base: base)
                    rig.play(MascotMoves.script(g, kind, mood: mood))
                    var t = 0.0
                    while rig.step(1.0 / 60), t < 12 { t += 1.0 / 60 }
                    #expect(t < 6, "\(kind) \(g.name) lasts \(t)")
                    for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
                        // A glance and the end of dozing are held on purpose.
                        if case .glance = g, [.lookX, .lookY, .open, .rot, .nod, .lean, .x, .earL, .earR, .lagX, .side, .reach, .heave].contains(c) { continue }
                        if g == .dozeOff, c == .open || c == .rise || c == .sleep { continue }
                        #expect(abs(rig.pose[c] - base[c]) < 0.001, "\(kind) \(mood) \(g.name) leaves \(c) at \(rig.pose[c])")
                    }
                }
            }
        }
    }

    @Test func interruptionNeverJumps() {
        for kind in MascotKind.allCases {
            var rig = MascotRig(base: MascotMoves.pose(.idle, kind))
            let order: [MascotGesture] = [.stretch, .alert, .pet, .joy, .dismay, .trick(0), .wake]
            for (i, g) in order.enumerated() {
                let before = rig.pose
                rig.setBase(MascotMoves.pose(MascotMood.allCases[i % 7], kind))
                rig.play(MascotMoves.script(g, kind))
                #expect(!MascotChannel.allCases.contains { !MascotChannel.effects.contains($0) && before[$0] != rig.pose[$0] })
                var last = rig.pose
                for _ in 0..<Int.random(in: 5...40) {
                    rig.step(1.0 / 60)
                    // No channel moves faster than the eye can follow: the body stays under 3 pt in a frame.
                    #expect(abs(rig.pose[.x] - last[.x]) < 3 && abs(rig.pose[.y] - last[.y]) < 3, "\(kind) \(g.name)")
                    last = rig.pose
                }
            }
        }
    }

    @Test func effectsEndWithTheirGesture() {
        var rig = MascotRig(base: MascotMoves.pose(.busy, .cursor))
        rig.play(MascotMoves.script(.work, .cursor, mood: .busy))
        for _ in 0..<50 { rig.step(1.0 / 60) }
        #expect(rig.pose[.trail] > 0.1)
        rig.play(MascotMoves.script(.joy, .cursor, mood: .done))
        for _ in 0..<20 { rig.step(1.0 / 60) }
        #expect(rig.pose[.trail] == 0)
        #expect(rig.pose[.spark] > 0)
    }

    @Test func heldPosesNeedNoSteps() {
        var rig = MascotRig(base: MascotMoves.pose(.idle, .cursor))
        rig.play(MascotMoves.script(.lookAround, .cursor))
        var held = 0.0, stepped = 0.0
        while rig.step(1.0 / 30) {
            stepped += 1.0 / 30
            if let h = rig.hold, h > 0.15 { held += h; rig.skip(h) }
        }
        #expect(held > 0.5)
        #expect(stepped < 2.5)
        #expect(!rig.isMoving)
    }
}

@Suite struct MascotLayoutTests {
    // This Mac: the last menu of Chrome ends at x 726, the first status item starts near x 1009.
    let builtIn = ScreenGeometry(kind: .notch, screenFrame: CGRect(x: 0, y: 0, width: 1728, height: 1117), notchRect: CGRect(x: 771.5, y: 1085, width: 185, height: 32), menuBarHeight: 33, centerX: 864)
    let hp = ScreenGeometry(kind: .plain, screenFrame: CGRect(x: -103, y: 1117, width: 1920, height: 1080), notchRect: nil, menuBarHeight: 30, centerX: 857)

    private func busy(_ progress: Double?) -> NotchItem { NotchItem(tab: "1", name: "a", state: .busy, text: "", progress: progress, seq: 1) }

    @Test func restingPlaceCoversNoMenuAndNoStatusItem() {
        let perch = IslandLayout.make(.perch, geometry: builtIn, focus: nil, listCount: 0, mascot: true)
        let r = perch.hitRect(in: builtIn)
        #expect(r.minX == 728.5 && r.minX > 726)
        #expect(r.maxX == 956.5)
        #expect(r.height == 32)
        #expect(IslandLayout.perchWidth <= 40)
        let mark = IslandLayout.make(.mini, geometry: builtIn, focus: busy(nil), listCount: 0, mascot: true).hitRect(in: builtIn)
        #expect(mark.maxX < 1009)
    }

    @Test func theMascotsEarIsTheSameInEveryRestingView() {
        let left = [IslandView.perch, .mini, .dot].map { IslandLayout.make($0, geometry: builtIn, focus: busy(0.5), listCount: 0, mascot: true).shapeFrame(in: builtIn).minX }
        #expect(Set(left) == [733.5])
        // Cards stay centred on the notch.
        #expect(IslandLayout.make(.ask, geometry: builtIn, focus: nil, listCount: 0, mascot: true).shapeFrame(in: builtIn).midX == 864)
    }

    @Test func withoutAMascotNothingChanges() {
        for v in [IslandView.none, .nudge, .mini, .dot, .toast, .ask, .list] {
            for g in [builtIn, hp] {
                let l = IslandLayout.make(v, geometry: g, focus: busy(0.5), listCount: 2)
                #expect(l.shift == 0 && l.rightFillet == l.fillet)
            }
        }
        var m = NotchModel()
        #expect(m.view(hover: false, peek: false, suppressed: false) == .none)
        #expect(m.view(hover: false, peek: false, suppressed: false, mascot: true) == .perch)
        #expect(m.view(hover: true, peek: false, suppressed: true, mascot: true) == .perch)
        m.apply(state: .busy, tab: "1", name: nil, text: nil, progress: nil)
        #expect(m.view(hover: true, peek: false, suppressed: false, details: false) == .mini)
        m.apply(state: .waiting, tab: "1", name: nil, text: "?", progress: nil)
        #expect(m.view(hover: true, peek: false, suppressed: false, details: false) == .mini)
        #expect(m.view(hover: false, peek: true, suppressed: false, details: false) == .ask)
    }

    @Test func shapeWithOneEarEndsAtTheHousing() {
        let b = NotchShape.path(width: 223, height: 32, radius: 11, fillet: 5, rightFillet: 0).boundingBoxOfPath
        #expect(abs(b.minX + 5) < 0.01 && abs(b.maxX - 223) < 0.01)
    }

    @Test func capsuleStaysInTheMenuBar() {
        let c = IslandLayout.make(.perch, geometry: hp, focus: nil, listCount: 0, mascot: true)
        #expect(c.top >= 0 && c.top + c.height <= 30)
    }
}

@Suite struct ShortWorkTests {
    @Test func shortCommandsNeverShow() {
        var w = ShortWork(minimum: 10)
        let r1 = w.holds(.busy, "a", now: 0, shown: nil)
        #expect(r1)
        #expect(w.nextDue == 10)
        let r2 = w.holds(.done, "a", now: 4, shown: nil)
        #expect(r2)
        #expect(w.nextDue == nil)
    }

    @Test func longCommandsShowWhenTheTimeIsUp() {
        var w = ShortWork(minimum: 10)
        let r3 = w.holds(.busy, "a", now: 0, shown: nil)
        #expect(r3)
        let r4 = w.holds(.busy, "b", now: 3, shown: nil)
        #expect(r4)
        // Progress does not restart the clock.
        let r5 = w.holds(.busy, "a", now: 5, shown: nil)
        #expect(r5)
        let early = w.due(now: 9), inTime = w.due(now: 10)
        #expect(early.isEmpty && inTime == ["a"])
        #expect(w.nextDue == 13)
        let r6 = w.holds(.busy, "a", now: 11, shown: .busy)
        #expect(!r6)
        let r7 = w.holds(.failed, "a", now: 12, shown: .busy)
        #expect(!r7)
    }

    @Test func questionsAndUnannouncedResultsAlwaysShow() {
        var w = ShortWork(minimum: 10)
        let r8 = w.holds(.busy, "a", now: 0, shown: nil)
        #expect(r8)
        let r9 = w.holds(.waiting, "a", now: 1, shown: nil)
        #expect(!r9)
        let r10 = w.holds(.done, "b", now: 1, shown: nil)
        #expect(!r10)
        var off = ShortWork()
        let r11 = off.holds(.busy, "a", now: 0, shown: nil)
        #expect(!r11)
    }
}
