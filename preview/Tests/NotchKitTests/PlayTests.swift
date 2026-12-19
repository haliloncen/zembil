import CoreGraphics
import Foundation
import Testing
@testable import NotchKit

// Points around the cat's home in the ear left of the notch, y down: the menu bar is y -32...0, the notch x 18.5...203.5,
// the last menu title ends at x -27, the first status item starts at x 256.
private let catZone = CGRect(x: -18, y: -24, width: 36, height: 30)

/// A hand on a mouse: minimum-jerk movements with a little curve and tremor, sampled 60 times a second while it moves and
/// not while it rests. `replay` then sees them the way the game does.
private struct Hand {
    var t = 0.0
    var p: CGPoint
    var samples: [(p: CGPoint, t: Double, pressed: Bool)] = []
    var dice: MascotDice
    var pressed = false
    /// How far past its goal it may shoot before it corrects.
    var overshoot = 22.0

    init(_ p: CGPoint, seed: UInt64) {
        self.p = p
        dice = MascotDice(seed: seed)
    }

    mutating func d(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &dice) }
    mutating func r<T: BinaryFloatingPoint>(_ a: T, _ b: T) -> T where T.RawSignificand: FixedWidthInteger { T.random(in: a...b, using: &dice) }

    /// Fitts: farther takes longer, not proportionally.
    mutating func seconds(_ d: CGFloat) -> Double { 0.14 + 0.11 * log2(1 + Double(d) / 8) * r(0.85, 1.25) }

    mutating func go(_ q: CGPoint, seconds s: Double? = nil, curve: CGFloat? = nil) {
        let a = p, d = hypot(q.x - a.x, q.y - a.y)
        guard d > 0.5 else { return }
        let T = s ?? seconds(d), bend = curve ?? r(-0.08, 0.08) * d
        let n = max(2, Int(T * 60)), across = CGPoint(x: -(q.y - a.y) / d, y: (q.x - a.x) / d)
        for i in 1...n {
            let u = Double(i) / Double(n), s = CGFloat(10 * pow(u, 3) - 15 * pow(u, 4) + 6 * pow(u, 5))
            let b = CGFloat(sin(.pi * u)) * bend
            let shake = i == n ? CGPoint.zero : CGPoint(x: r(-0.4, 0.4), y: r(-0.4, 0.4))
            p = CGPoint(x: a.x + (q.x - a.x) * s + across.x * b + shake.x, y: a.y + (q.y - a.y) * s + across.y * b + shake.y)
            t += T / Double(n)
            samples.append((p, t, pressed))
        }
    }

    /// Aims at something: a little past it, or short, then one or two corrections.
    mutating func aim(_ q: CGPoint) {
        let d = hypot(q.x - p.x, q.y - p.y)
        guard d > 1 else { return }
        let dir = CGPoint(x: (q.x - p.x) / d, y: (q.y - p.y) / d), miss = r(-6, overshoot)
        go(CGPoint(x: q.x + dir.x * miss + r(-4, 4), y: q.y + dir.y * miss + r(-4, 4)))
        if r(0, 1) < 0.7 { go(CGPoint(x: q.x + r(-3, 3), y: q.y + r(-3, 3)), seconds: r(0.14, 0.3)) }
        if r(0, 1) < 0.25 { go(CGPoint(x: q.x + r(-2, 2), y: q.y + r(-2, 2)), seconds: r(0.1, 0.2)) }
    }

    mutating func rest(_ s: Double) { t += s }

    mutating func click() {
        pressed = true
        t += r(0.06, 0.14)
        samples.append((p, t, true))
        pressed = false
        t += 0.01
        samples.append((p, t, false))
    }

    /// A hand that lies on the mouse and hardly moves.
    mutating func tremble(_ s: Double) {
        let end = t + s
        while t < end {
            t += r(0.3, 1.5)
            p.x += r(-1, 1); p.y += r(-1, 1)
            samples.append((p, t, pressed))
        }
    }
}

private func P(x: Double, y: Double) -> CGPoint { CGPoint(x: x, y: y) }

// MARK: a working day

enum PlayErrand: CaseIterable { case pass, passBack, menuNext, menuHunt, tabs, drag, restOn, status, glide, idle }

private func errand(_ e: PlayErrand, _ h: inout Hand) {
    switch e {
    case .pass:
        // Across the top of the screen, through or right by the creature.
        let through = P(x: h.r(-45, 45), y: h.r(-30, 30)), from = P(x: h.r(-600, -150), y: h.r(-30, 400))
        let to = P(x: through.x + (through.x - from.x) * h.r(0.3, 1.5), y: through.y + (through.y - from.y) * h.r(0.3, 1.5))
        h.go(from); h.rest(h.r(0.1, 1)); h.go(to, curve: h.r(-20, 20))
    case .passBack:
        // Through it to the notch or a status item, and back to a menu shortly after.
        h.go(P(x: h.r(-300, -60), y: h.r(-25, 60))); h.rest(h.r(0.2, 1))
        h.aim(P(x: h.r(40, 330), y: h.r(-26, 10))); h.rest(h.r(0.3, 2.5)); if h.r(0, 1) < 0.5 { h.click() }
        h.aim(P(x: h.r(-300, -35), y: h.r(-25, -8))); h.rest(h.r(0.2, 1.5)); if h.r(0, 1) < 0.5 { h.click() }
    case .menuNext:
        // The last menu title, right beside the creature.
        h.aim(P(x: h.r(-45, -30), y: h.r(-22, -10))); h.rest(h.r(0.1, 0.8)); h.click()
    case .menuHunt:
        // Looking for something along the menu titles, back and forth, without opening them.
        h.go(P(x: h.r(-330, -120), y: h.r(-22, -10)))
        for _ in 0..<Int(h.d(4, 10)) {
            h.aim(P(x: h.r(-330, -28), y: h.r(-22, -10)))
            h.rest(h.r(0.05, 0.7))
        }
    case .tabs:
        // The tabs of a browser right under the menu bar, some of them under the creature.
        for _ in 0..<Int(h.d(2, 6)) {
            h.aim(P(x: h.r(-250, 420), y: h.r(8, 34))); h.rest(h.r(0.1, 0.9)); h.click(); h.rest(h.r(0.2, 2))
        }
    case .drag:
        // A window moved by its title bar right under the creature, shaken a little.
        h.go(P(x: h.r(-200, 200), y: h.r(10, 40))); h.pressed = true
        for _ in 0..<Int(h.d(3, 8)) { h.go(P(x: h.r(-80, 80), y: h.r(-5, 30)), seconds: h.r(0.12, 0.4)) }
        h.pressed = false; h.click()
    case .restOn:
        // Comes to rest on it by chance.
        h.aim(P(x: h.r(-12, 12), y: h.r(-18, 2))); h.tremble(h.r(1, 8))
    case .status:
        // Status items and the clock, across the notch.
        h.aim(P(x: h.r(260, 700), y: h.r(-24, -8))); h.rest(h.r(0.2, 1)); h.click()
    case .glide:
        // A long, slow, drifting move, the way one moves while thinking.
        h.go(P(x: h.r(-200, 300), y: h.r(-30, 120)), seconds: h.r(1.5, 4), curve: h.r(-60, 60))
    case .idle:
        h.rest(h.r(1, 20))
    }
}

/// What the creature does on a path, at what time. It carries out every move in `busy` seconds and catches every second time.
///
/// It sees the path the way the game does: at the pace of `MascotPlay.pause` for the distance, nothing of a calm creature
/// farther than `MascotPlay.notices`, no position twice (the watch passes on only movements), and a button that goes down
/// without a movement only while a stage is on (its click monitor is there only then).
private func replay(_ samples: [(p: CGPoint, t: Double, pressed: Bool)], level: PlayBrain.Level = .full, moves: [PlayMove] = CatPlayer.moves,
                    zone: CGRect = catZone, busy: Double = 1.6, seed: UInt64 = 1, tail: Double = 0, mayLeave: Bool = true,
                    see: ((PlayDirector, Double) -> Void)? = nil) -> [(act: PlayDirector.Act, t: Double)] {
    var d = PlayDirector(zone: zone, moves: moves, level: level, seed: seed), out: [(PlayDirector.Act, Double)] = []
    var done: Double?, caught = false, clock = 0.0
    func run(until t: Double) {
        while true {
            let next = [d.nextLook(clock), done].compactMap { $0 }.filter { $0 <= t }.min()
            guard let n = next else { break }
            clock = max(n, clock + 1e-3)
            if let f = done, f <= clock { done = nil; caught.toggle(); d.finished(caught: caught, now: clock) }
            take(d.tick(at: clock, mayLeave: mayLeave), clock)
        }
        clock = max(clock, t)
    }
    func take(_ acts: [PlayDirector.Act], _ t: Double) {
        for a in acts {
            out.append((a, t))
            switch a {
            case .move: done = t + busy
            case .end: done = t + 2.5
            case .callBack, .relax: done = nil
            default: break
            }
        }
        see?(d, t)
    }
    var seen: (p: CGPoint, t: Double)?
    for (i, s) in samples.enumerated() {
        let calm = d.stage == .calm, far = hypot(s.p.x, s.p.y)
        var at = s.t
        if s.p == seen?.p {
            // No movement: nothing to see. A button that goes down is heard only while a stage is on.
            guard s.pressed, !calm else { continue }
        } else {
            if calm, far >= MascotPlay.notices, !d.reader.isStroking { continue }
            if let last = seen {
                // The next look comes after the pace; a position the pointer has left by then is never seen.
                let look = last.t + MascotPlay.pause(distance: far, calm: calm)
                if s.t < look - 1e-9 {
                    if i + 1 < samples.count, samples[i + 1].t <= look { continue }
                    at = look
                }
            }
        }
        run(until: at)
        seen = (s.p, at)
        take(d.see(s.p, at: at, blocks: s.pressed ? .pressed : [], mayLeave: mayLeave), at)
    }
    run(until: (samples.last?.t ?? 0) + tail)
    return out
}

private func teased(_ acts: [(act: PlayDirector.Act, t: Double)]) -> Bool {
    acts.contains { if case .stroke = $0.act { return false }; return true }
}

@Suite struct PlayPathTests {
    /// Many plausible working days near the creature: none of them bothers it, the cat in its ear nor the bat under the notch
    /// (where the tabs and the address field are).
    @Test(arguments: [MascotKind.cat, .bat]) func aWorkingDayNeverTeases(_ kind: MascotKind) {
        var worst = 0.0, sampled = 0
        for seed in 1...1000 as ClosedRange<UInt64> {
            var h = Hand(P(x: -200, y: 200), seed: seed)
            for _ in 0..<Int(h.d(8, 20)) {
                errand(PlayErrand.allCases.randomElement(using: &h.dice)!, &h)
                h.rest(h.r(0.05, 3))
            }
            sampled += h.samples.count
            let acts = replay(h.samples, moves: PlayCast.moves(kind), zone: PlayCast.zone(kind), seed: seed) { d, t in worst = max(worst, d.reader.level(at: t)) }
            #expect(!teased(acts), "\(kind) seed \(seed): \(acts.map { "\($0.act)@\(String(format: "%.1f", $0.t))" })")
        }
        // Far enough from the threshold that a slightly different hand would not tip it over.
        #expect(worst < PlayBrain.Limits.bother, "highest level \(worst)")
        #expect(worst <= PlayBrain.Limits.bother - Self.headroom, "\(kind): highest level \(worst), headroom \(PlayBrain.Limits.bother - worst)")
        print("working day, \(kind): \(sampled) samples, highest tease level \(String(format: "%.2f", worst)) of \(PlayBrain.Limits.bother)")
    }

    /// What lies between the worst working day and the threshold.
    static let headroom = 0.5

    /// A sloppier hand that shoots up to 40 pt past what it aims at: now and then the cat in the ear may be bothered (only
    /// that, it never plays), the bat under the notch not at all.
    @Test(arguments: [MascotKind.cat, .bat]) func aSloppyHandRarelyBothers(_ kind: MascotKind) {
        var bothered = 0, played = 0, worst = 0.0
        for seed in 1...1000 as ClosedRange<UInt64> {
            var h = Hand(P(x: -200, y: 200), seed: seed &+ 50_000)
            h.overshoot = 40
            for _ in 0..<Int(h.d(8, 20)) {
                errand(PlayErrand.allCases.randomElement(using: &h.dice)!, &h)
                h.rest(h.r(0.05, 3))
            }
            let acts = replay(h.samples, moves: PlayCast.moves(kind), zone: PlayCast.zone(kind), seed: seed) { d, t in worst = max(worst, d.reader.level(at: t)) }
            if teased(acts) { bothered += 1 }
            if acts.contains(where: { if case .move = $0.act { return true }; return false }) { played += 1 }
        }
        print("sloppy hand, \(kind): bothered on \(bothered) of 1000 days, highest level \(String(format: "%.2f", worst))")
        #expect(played == 0)
        #expect(bothered <= (kind == .bat ? 0 : 3), "\(kind): bothered on \(bothered) of 1000 days")
    }

    /// Each kind of errand alone, many times over, as the worst case of it.
    @Test(arguments: PlayErrand.allCases) func oneErrandOverAndOver(_ e: PlayErrand) {
        for seed in 1...60 as ClosedRange<UInt64> {
            var h = Hand(P(x: -150, y: 150), seed: seed &* 7919)
            for _ in 0..<12 { errand(e, &h); h.rest(h.r(0.05, 1.5)) }
            let acts = replay(h.samples, seed: seed)
            #expect(!teased(acts), "\(e) seed \(seed): \(acts.map { "\($0.act)" })")
        }
    }

    @Test func passingThroughTwiceIsNotTeasing() {
        var h = Hand(P(x: -300, y: 120), seed: 3)
        h.go(P(x: 260, y: -20)); h.rest(0.6); h.go(P(x: -300, y: 60))
        #expect(!teased(replay(h.samples)))
    }

    @Test func aButtonThatIsDownStopsEverything() {
        var h = Hand(P(x: -60, y: 40), seed: 2)
        h.pressed = true
        for i in 0..<40 { h.go(P(x: i % 2 == 0 ? -40 : 40, y: -8), seconds: 0.18) }
        #expect(!teased(replay(h.samples)))
    }
}

// MARK: teasing

enum PlayTease: CaseIterable { case wiggle, jabs, circles, scribble }

private func tease(_ k: PlayTease, seconds: Double, _ h: inout Hand) {
    let end = h.t + seconds
    switch k {
    case .wiggle:
        let a = h.d(18, 45), half = 1 / h.d(2, 5) / 2
        h.go(P(x: -a, y: -6))
        while h.t < end { h.go(P(x: h.p.x < 0 ? a : -a, y: h.r(-14, 0)), seconds: half) }
    case .jabs:
        let half = 1 / h.r(1.5, 3) / 2
        while h.t < end { h.go(P(x: h.r(-8, 8), y: -6), seconds: half); h.go(P(x: h.r(-15, 15), y: h.r(40, 70)), seconds: half) }
    case .circles:
        let r = h.r(22, 40), hz = h.r(1, 2)
        var a = 0.0
        while h.t < end { a += 2 * .pi * hz / 60; h.go(P(x: cos(a) * r, y: -9 + sin(a) * r), seconds: 1.0 / 60) }
    case .scribble:
        while h.t < end { h.go(P(x: h.r(-45, 45), y: h.r(-28, 40)), seconds: h.r(0.1, 0.25)) }
    }
}

@Suite struct PlayStageTests {
    @Test(arguments: PlayTease.allCases) func teasingGetsAnAnswer(_ k: PlayTease) {
        var slowest = (0.0, 0.0)
        defer { print("\(k): bothered within \(String(format: "%.1f", slowest.0)) s, plays within \(String(format: "%.1f", slowest.1)) s") }
        for seed in 1...20 as ClosedRange<UInt64> {
            var h = Hand(CGPoint(x: -200, y: 100), seed: seed)
            h.go(CGPoint(x: -60, y: 20)); h.rest(0.3)
            let start = h.t
            tease(k, seconds: 12, &h)
            let acts = replay(h.samples, seed: seed)
            let bother = acts.first { if case .bother = $0.act { return true }; return false }?.t
            let dodge = acts.first { if case .dodge = $0.act { return true }; return false }?.t
            let play = acts.first { if case .move = $0.act { return true }; return false }?.t
            slowest = (max(slowest.0, (bother ?? 99) - start), max(slowest.1, (play ?? 99) - start))
            #expect(bother.map { $0 - start < 3.5 } == true, "\(k) seed \(seed): bothered \(String(describing: bother.map { $0 - start }))")
            #expect(dodge != nil && dodge! > bother!, "\(k) seed \(seed)")
            // 2026-12-18 morning: the stages come sooner (play within 3.5 to 5.2 s, before 4.8 to 6.5 s). Evening: sooner still,
            // the slowest of these slow and wide teases within 2.8 to 3.9 s; a deliberate one takes about a second (`PlaySoonTests`).
            #expect(play.map { $0 - start < 4.5 } == true, "\(k) seed \(seed): plays \(String(describing: play.map { $0 - start }))")
        }
    }

    @Test func aSlowPointerThatRestsOnItStrokes() {
        var h = Hand(CGPoint(x: -120, y: 60), seed: 5)
        h.go(CGPoint(x: -2, y: -10), seconds: 2.2); h.tremble(4)
        let acts = replay(h.samples, tail: 1)
        #expect(acts.first?.act == .stroke(true))
        #expect(!teased(acts))
    }

    @Test func stagesComeInOrderAndPlayEnds() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 9)
        // A game lasts 40 to 60 s now (2026-12-18 evening; 40 s of teasing were enough for the 15 to 24 s before).
        tease(.wiggle, seconds: 75, &h)
        let timed = replay(h.samples, seed: 9), acts = timed.map(\.act)
        let kinds = acts.map { a -> String in
            switch a { case .bother: "bother"; case .dodge: "dodge"; case .move: "move"; case .end: "end"; case .relax: "relax"; case .callBack: "back"; case .stroke: "stroke" }
        }
        let first = kinds.firstIndex(of: "bother"), d = kinds.firstIndex(of: "dodge"), m = kinds.firstIndex(of: "move"), e = kinds.firstIndex(of: "end")
        #expect(first != nil && d != nil && m != nil && e != nil)
        if let first, let d, let m, let e { #expect(first < d && d < m && m < e) }
        // Enough catches or the time is up; then it leaves the pointer alone for its rest however much one pokes (a breather
        // of 15 to 25 s now, a minute or two before).
        #expect(kinds.filter { $0 == "end" }.count == 1)
        if let e {
            let over = timed[e].t
            #expect(!timed.contains { if case .bother = $0.act { return $0.t > over && $0.t < over + PlayBrain.Limits.rest.playful.lowerBound }; return false })
        }
        // Moves that it knows, never the same twice in a row while it has another.
        let names = acts.compactMap { if case .move(let m) = $0 { return m.name }; return nil }
        #expect(names.count >= 2)
        #expect(zip(names, names.dropFirst()).allSatisfy { $0 != $1 })
    }

    /// After a game it rests, but only for a breather: teased on, it plays again within well under a minute (2026-12-18
    /// evening; it rested a minute or two before).
    @Test func enoughIsABreatherNotAGoodbye() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 4)
        tease(.scribble, seconds: 200, &h)
        let acts = replay(h.samples, seed: 4)
        let ends = acts.filter { if case .end = $0.act { return true }; return false }.map(\.t)
        let bothers = acts.filter { if case .bother = $0.act { return true }; return false }.map(\.t)
        #expect(ends.count >= 1)
        if let e = ends.first, let again = bothers.first(where: { $0 > e }) {
            #expect(again - e >= PlayBrain.Limits.rest.playful.lowerBound, "again after \(again - e) s")
            #expect(again - e <= PlayBrain.Limits.rest.playful.upperBound + 5, "again after \(again - e) s")
        }
        let starts = acts.filter { if case .move = $0.act { return true }; return false }.map(\.t)
        #expect(starts.contains { $0 > (ends.first ?? 0) + PlayBrain.Limits.rest.playful.lowerBound }, "no second game")
    }

    @Test func energyDecidesHowFarItGoes() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 6)
        tease(.wiggle, seconds: 30, &h)
        func has(_ acts: [(act: PlayDirector.Act, t: Double)], _ k: String) -> Bool {
            acts.contains { switch $0.act { case .move: k == "move"; case .dodge: k == "dodge"; case .bother: k == "bother"; case .end(let e): k == "end \(e)"; default: false } }
        }
        // Reduce Motion: glances only, which the resident gives on its own.
        #expect(!teased(replay(h.samples, level: .glances)))
        // Low Power Mode: bothered and away, never play; then it sulks.
        let low = replay(h.samples, level: .dodges)
        #expect(has(low, "bother") && has(low, "dodge") && !has(low, "move") && has(low, "end sulk"))
        // Sakin (2026-12-18 evening: it only got away before): a brief game in its place, never out of it.
        let calm = replay(h.samples, level: .reserved)
        #expect(has(calm, "bother") && has(calm, "dodge") && has(calm, "move"))
        #expect(calm.allSatisfy { if case .move(let m) = $0.act { return !m.leaves }; return true })
        // Characters that know no moves yet do the same.
        let unknown = replay(h.samples, level: .full, moves: [])
        #expect(has(unknown, "dodge") && !has(unknown, "move"))
        // Normal: play, a little shorter than Oyuncu.
        let normal = replay(h.samples, level: .short)
        #expect(has(normal, "move"))
        let full = replay(h.samples, level: .full)
        #expect(has(full, "move"))
        #expect(PlayBrain.level(.normal, lowPower: true, reduceMotion: false) == .dodges)
        #expect(PlayBrain.level(.playful, lowPower: false, reduceMotion: true) == .glances)
        #expect(PlayBrain.level(.calm, lowPower: false, reduceMotion: false) == .reserved)
        #expect(PlayBrain.level(.normal, lowPower: false, reduceMotion: false) == .short)
        #expect(PlayBrain.level(.playful, lowPower: false, reduceMotion: false) == .full)
    }

    /// Normal plays again after a breather (2026-12-18 evening: not within five minutes before). Teased during the rest right
    /// after a game, it does not start one.
    @Test func normalPlaysAgainAfterABreather() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 8)
        tease(.wiggle, seconds: 20, &h); h.rest(70); tease(.wiggle, seconds: 30, &h)
        let acts = replay(h.samples, level: .short, seed: 8)
        let starts = acts.filter { if case .move = $0.act { return true }; return false }.map(\.t)
        let ends = acts.filter { if case .end = $0.act { return true }; return false }.map(\.t)
        #expect(starts.contains { $0 < 20 })
        #expect(starts.contains { $0 > 90 }, "no second game: \(starts)")
        // The first game ended when the pointer stopped, with an ending, not just a shrug.
        #expect(ends.contains { $0 > 20 && $0 < 30 })
        // Right after that game, teased again: no new game before its rest is over.
        var r = Hand(CGPoint(x: -60, y: 20), seed: 8)
        tease(.wiggle, seconds: 20, &r); r.rest(5); tease(.wiggle, seconds: 10, &r)
        let soon = replay(r.samples, level: .short, seed: 8)
        let over = soon.first { if case .end = $0.act { return true }; return false }?.t ?? 0
        #expect(over > 0)
        #expect(!soon.contains { if case .move = $0.act { return $0.t > over }; return false })
    }

    @Test func somethingMoreImportantEndsItAtOnce() {
        var d = PlayDirector(zone: catZone, moves: CatPlayer.moves, level: .full, seed: 2)
        var h = Hand(CGPoint(x: -60, y: 20), seed: 2)
        tease(.wiggle, seconds: 6, &h)
        var acting = false
        for s in h.samples { for a in d.see(s.p, at: s.t) { if case .move = a { acting = true } } ; if acting { break } }
        #expect(acting)
        let t = h.t + 0.1
        #expect(d.interrupt(now: t) == [.callBack])
        #expect(d.stage == .calm)
        // A press does the same and nothing starts again while it is down.
        #expect(d.see(CGPoint(x: 0, y: -8), at: t + 0.2, blocks: .pressed).isEmpty)
        for a in d.see(CGPoint(x: 0, y: -8), at: t + 0.3, blocks: [.busy, .panel]) { #expect(a == .callBack) }
        // It does not start over at once after an interruption.
        var later = Hand(CGPoint(x: -60, y: 20), seed: 3)
        later.t = t + 1
        tease(.wiggle, seconds: 5, &later)
        let acts = later.samples.flatMap { d.see($0.p, at: $0.t) }
        #expect(!acts.contains { if case .move = $0 { return true }; return false })
    }

    /// Asked from its menu, it plays at once, at every energy that lets it move: Sakin gets a short game too.
    @Test(arguments: [PlayBrain.Level.dodges, .short, .full]) func askedToPlayItPlaysAtOnce(_ level: PlayBrain.Level) {
        var d = PlayDirector(zone: catZone, moves: CatPlayer.moves, level: level, seed: 5)
        // The pointer rests on the menu's row under the creature.
        let p = CGPoint(x: 6, y: 30)
        d.invite(at: 10, pointer: p)
        #expect(d.stage == .play)
        var first: (PlayDirector.Act, Double)?
        var t = 10.0
        while t < 12, first == nil {
            t = d.nextLook(t) ?? t + 0.1
            if let a = d.tick(at: t).first { first = (a, t) }
        }
        guard case .move(let m)? = first?.0 else { Issue.record("\(level): \(String(describing: first))"); return }
        #expect(m.name == "swat")
        #expect(first!.1 - 10 < 0.5)
        // The game ends the way games end, and it is no invitation any more.
        d.finished(caught: true, now: t + 1.6)
        var ended = false
        var u = t + 1.6
        // Games are longer now (2026-12-18 evening): up to a minute, 40 s before.
        while u < t + 70, !ended {
            u += 0.2
            for a in d.see(CGPoint(x: p.x + CGFloat(sin(u * 9)) * 6, y: p.y), at: u) {
                if case .end = a { ended = true }
                if case .move = a { d.finished(caught: true, now: u + 1) }
            }
        }
        #expect(ended)
        #expect(!d.brain.invited)
    }

    @Test func whatIsBetweenItAndThePointerKeepsItHome() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 11)
        tease(.jabs, seconds: 20, &h)
        var d = PlayDirector(zone: catZone, moves: CatPlayer.moves, level: .full, seed: 11), names: [String] = []
        for s in h.samples { for case .move(let m) in d.see(s.p, at: s.t, mayLeave: false) { names.append(m.name); d.finished(caught: false, now: s.t) } }
        #expect(!names.isEmpty)
        #expect(!names.contains("pounce"))
    }
}

// MARK: sooner, longer, livelier (2026-12-18 evening)

/// The owner: it should take little work to get it playing, the games should last longer, and the ways it plays should vary.
@Suite struct PlaySoonTests {
    private func first(_ acts: [(act: PlayDirector.Act, t: Double)], _ k: String) -> Double? {
        acts.first { a in
            switch a.act { case .move: k == "move"; case .bother: k == "bother"; case .dodge: k == "dodge"; case .end: k == "end"; default: false }
        }?.t
    }

    /// A deliberate tease, a few quick wiggles right over it, gets it playing in about a second, at Normal (the default) as
    /// at Oyuncu; and a tease that stops after a second and a bit still gets its game.
    @Test(arguments: [PlayBrain.Level.short, .full]) func aSecondOfTeasingStartsPlay(_ level: PlayBrain.Level) {
        var slowest = 0.0
        for seed in 1...20 as ClosedRange<UInt64> {
            var h = Hand(CGPoint(x: -70, y: 30), seed: seed)
            h.go(CGPoint(x: -34, y: -8)); h.rest(0.4)
            let start = h.t, a = h.r(26.0, 34.0), half = h.r(0.13, 0.18)
            while h.t < start + 1.3 { h.go(CGPoint(x: h.p.x < 0 ? a : -a, y: h.r(-12, -2)), seconds: half) }
            let acts = replay(h.samples, level: level, seed: seed, tail: 1.5)
            let play = first(acts, "move")
            slowest = max(slowest, (play ?? 99) - start)
            #expect(play.map { $0 - start <= 1.5 } == true, "\(level) seed \(seed): plays \(String(describing: play.map { $0 - start }))")
        }
        print("\(level): a 1.3 s tease plays within \(String(format: "%.2f", slowest)) s")
    }

    /// One quick pass right through it, or close by, at any speed a hand travels with, is nothing at all: no look, no game.
    @Test(arguments: [PlayBrain.Level.reserved, .short, .full]) func aSingleFastPassDoesNothing(_ level: PlayBrain.Level) {
        for seed in 1...40 as ClosedRange<UInt64> {
            var h = Hand(CGPoint(x: -400, y: 60), seed: seed)
            let through = CGPoint(x: h.r(-20.0, 20.0) as CGFloat, y: h.r(-20.0, 10.0) as CGFloat), from = CGPoint(x: h.r(-500.0, -200.0) as CGFloat, y: h.r(-30.0, 300.0) as CGFloat)
            h.go(from); h.rest(0.5)
            h.go(CGPoint(x: through.x + (through.x - from.x), y: through.y + (through.y - from.y)), seconds: h.r(0.18, 0.6), curve: h.r(-15, 15))
            h.rest(3)
            #expect(!teased(replay(h.samples, level: level, seed: seed, tail: 3)), "\(level) seed \(seed)")
        }
    }

    /// A game goes on while the pointer plays along: well past its first catch and for most of a minute, and it ends with an
    /// ending of its own, not the moment it has caught the pointer once.
    @Test(arguments: [PlayBrain.Level.short, .full]) func playLastsLongerAndSurvivesACatch(_ level: PlayBrain.Level) {
        for seed in [3, 12, 21] as [UInt64] {
            var h = Hand(CGPoint(x: -60, y: 20), seed: seed)
            tease(.wiggle, seconds: 80, &h)
            // `replay` catches on the first move and every second one after.
            let acts = replay(h.samples, level: level, seed: seed)
            guard let start = first(acts, "move"), let end = first(acts, "end") else { Issue.record("\(level) seed \(seed): no game"); continue }
            let moves = acts.filter { if case .move = $0.act { return $0.t < end }; return false }
            #expect(end - start >= PlayBrain.game(level).seconds.lowerBound - 0.5, "\(level) seed \(seed): game of \(end - start) s")
            #expect(moves.count >= 8, "\(level) seed \(seed): \(moves.count) moves")
        }
    }

    /// Every creature varies its moves and never does the same one twice in a row, also when it may not leave its place.
    @Test(arguments: [MascotKind.cat, .bat, .flame, .zembil]) func movesNeverRepeatBackToBack(_ kind: MascotKind) {
        var used = Set<String>()
        for seed in 1...8 as ClosedRange<UInt64> {
            for tk in PlayTease.allCases {
                var h = Hand(CGPoint(x: -60, y: 20), seed: seed)
                tease(tk, seconds: 40, &h)
                let mayLeave = seed % 3 != 0
                let acts = replay(h.samples, level: .full, moves: PlayCast.moves(kind), zone: PlayCast.zone(kind), seed: seed, mayLeave: mayLeave)
                var last: String?
                for a in acts {
                    switch a.act {
                    case .move(let m):
                        #expect(m.name != last, "\(kind) \(tk) seed \(seed): \(m.name) twice")
                        #expect(mayLeave || !m.leaves)
                        last = m.name
                        used.insert(m.name)
                    case .end, .relax, .callBack: last = nil
                    default: break
                    }
                }
            }
        }
        #expect(used.count == PlayCast.moves(kind).count, "\(kind): only \(used.sorted())")
    }

    /// Sakin takes a longer tease, plays briefly in its place and then not again for a while.
    @Test func calmPlaysBrieflyAtHome() {
        var h = Hand(CGPoint(x: -60, y: 20), seed: 7)
        tease(.wiggle, seconds: 50, &h)
        let acts = replay(h.samples, level: .reserved, seed: 7)
        guard let start = first(acts, "move"), let end = first(acts, "end") else { Issue.record("no game"); return }
        #expect(end - start <= PlayBrain.Limits.calm.seconds.upperBound + 2.5)
        #expect(!acts.contains { if case .move = $0.act { return $0.t > end }; return false })
        // Slower to start than Normal.
        let normal = replay(h.samples, level: .short, seed: 7)
        #expect(first(normal, "move").map { $0 < start } == true)
    }
}

// MARK: quick passes

@Suite struct PassTests {
    private func pass(_ from: CGPoint, _ to: CGPoint, seconds: Double, at start: Double = 0, step: Double = 1.0 / 30) -> [(CGPoint, Double)] {
        let n = max(1, Int(seconds / step))
        return (0...n).map { i in
            let u = CGFloat(i) / CGFloat(n)
            return (CGPoint(x: from.x + (to.x - from.x) * u, y: from.y + (to.y - from.y) * u), start + Double(i) * step)
        }
    }

    private func starts(_ path: [(CGPoint, Double)], energy: MascotEnergy = .normal) -> [CGFloat] {
        var r = PassReader()
        return path.compactMap { r.see($0.0, at: $0.1, zone: catZone, energy: energy) }
    }

    @Test func aQuickPassCloseByStartsIt() {
        // Right past its left side, 1500 pt/s, from the menus down to a window.
        let s = starts(pass(CGPoint(x: -30, y: -200), CGPoint(x: -30, y: 250), seconds: 0.3))
        #expect(s == [-1])
        // Through it from the left: it starts away from where the pointer came from.
        #expect(starts(pass(CGPoint(x: -300, y: -8), CGPoint(x: 300, y: -8), seconds: 0.4)) == [-1])
        #expect(starts(pass(CGPoint(x: 300, y: -8), CGPoint(x: -300, y: -8), seconds: 0.4)) == [1])
    }

    @Test func slowOrFarIsNothing() {
        #expect(starts(pass(CGPoint(x: -30, y: -200), CGPoint(x: -30, y: 250), seconds: 1.2)).isEmpty)
        #expect(starts(pass(CGPoint(x: -90, y: -200), CGPoint(x: -90, y: 250), seconds: 0.3)).isEmpty)
        // Two looks with a rest between them are no movement.
        var r = PassReader()
        #expect(r.see(CGPoint(x: -300, y: 0), at: 0, zone: catZone, energy: .playful) == nil)
        #expect(r.see(CGPoint(x: 300, y: 0), at: 0.5, zone: catZone, energy: .playful) == nil)
    }

    @Test(arguments: MascotEnergy.allCases) func startsAreKeptApart(_ e: MascotEnergy) {
        var path: [(CGPoint, Double)] = []
        for k in 0..<20 { path += pass(CGPoint(x: -300, y: -8), CGPoint(x: 300, y: -8), seconds: 0.3, at: Double(k) * 0.6) }
        let n = starts(path, energy: e).count
        // 12 s of passes back and forth: one start per quiet time at most.
        #expect(n >= 1 && n <= Int(12 / PassReader.quiet(e)) + 1, "\(e): \(n)")
    }

    /// Working days near the cat, as the play tests replay them: starts come now and then, at most three a minute even on
    /// these days crowded with errands next to it, and they never count for the game (the working-day test above stays as it was).
    @Test func aWorkingDayStartsItNowAndThen() {
        var count = 0, seconds = 0.0
        for seed in 1...300 as ClosedRange<UInt64> {
            var h = Hand(P(x: -200, y: 200), seed: seed)
            for _ in 0..<Int(h.d(8, 20)) {
                errand(PlayErrand.allCases.randomElement(using: &h.dice)!, &h)
                h.rest(h.r(0.05, 3))
            }
            var r = PassReader(), seen: Double = -1
            for s in h.samples {
                // At the watch's pace for the distance.
                let far = hypot(s.p.x, s.p.y)
                guard far < MascotPlay.notices, s.t - seen >= MascotPlay.pause(distance: far, calm: true) - 1e-9 else { continue }
                seen = s.t
                if r.see(s.p, at: s.t, zone: catZone, energy: .normal) != nil { count += 1 }
            }
            seconds += h.t
        }
        let perMinute = Double(count) / seconds * 60
        print("working day: \(count) starts in \(Int(seconds)) s, \(String(format: "%.1f", perMinute)) a minute")
        #expect(count > 0)
        // Measured 2.1 a minute (2026-12-18) on these dense days; the quiet time alone would allow 15. Subtle stays guarded.
        #expect(perMinute <= 3)
    }
}

// MARK: the bodies

@MainActor
private func bodies(_ kind: MascotKind) -> any PlayBody {
    PlayCast.body(kind, pose: MascotMoves.pose(.idle, kind), seed: 3)!
}

private struct Pointing {
    var path: [(CGPoint, Double)]
    func at(_ t: Double) -> PlayPointer {
        guard let i = path.lastIndex(where: { $0.1 <= t }) else { return PlayPointer(p: path[0].0) }
        guard i + 1 < path.count else { return PlayPointer(p: path[i].0) }
        let (a, ta) = path[i], (b, tb) = path[i + 1], u = CGFloat((t - ta) / (tb - ta))
        return PlayPointer(p: CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u), v: CGPoint(x: (b.x - a.x) / CGFloat(tb - ta), y: (b.y - a.y) / CGFloat(tb - ta)))
    }
}

@Suite @MainActor struct PlayBodyTests {
    static let cases: [(MascotKind, String)] = [(.cat, "swat"), (.cat, "flurry"), (.cat, "feint"), (.cat, "pounce"), (.bat, "boo"), (.bat, "swing"), (.bat, "loop"),
                                                (.bat, "perch"), (.flame, "flare"), (.flame, "dance"), (.flame, "leap"), (.flame, "feint"), (.zembil, "toss"),
                                                (.zembil, "swing"), (.zembil, "peek"), (.zembil, "snap")]

    /// Every move comes home on its own, without jumps, within reach, and ends in the pose it started from.
    @Test func everyMoveComesHome() {
        for (kind, name) in Self.cases {
            let ways: [[(CGPoint, Double)]] = [[(CGPoint(x: -30, y: 40), 0.0), (CGPoint(x: -30, y: 40), 9)],
                             [(CGPoint(x: -24, y: 30), 0.0), (CGPoint(x: -24, y: 30), 1.5), (CGPoint(x: 10, y: 60), 2.2), (CGPoint(x: -50, y: 45), 3), (CGPoint(x: -20, y: 50), 9)]]
            for (n, way) in ways.enumerated() {
                let pointer = Pointing(path: way)
                var b = bodies(kind), t = 0.0, last = b.bounds, jumps: CGFloat = 0, far: CGFloat = 0
                let m = PlayCast.moves(kind).first { $0.name == name }!
                b.begin(m, pointer.at(0))
                while t < 12, !(b.isHome && t > 0.1) {
                    b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60
                    let r = b.bounds
                    jumps = max(jumps, hypot(r.midX - last.midX, r.midY - last.midY))
                    far = max(far, hypot(r.midX, r.midY))
                    last = r
                }
                #expect(b.isHome, "\(kind) \(name) path \(n): not home after \(t) s, doing \(b.doing)")
                // No more than a fast cat travels in one step at 60 per second.
                #expect(jumps < 40, "\(kind) \(name) path \(n): jump \(jumps)")
                #expect(far < PlayBrain.Limits.reach + 40, "\(kind) \(name) path \(n): went \(far) away")
            }
        }
    }

    /// Called back from every moment of every move, it is home within half a second.
    @Test func calledBackItHurries() {
        for (kind, name) in Self.cases {
            let pointer = Pointing(path: [(CGPoint(x: -24, y: 30), 0), (CGPoint(x: -24, y: 30), 1.5), (CGPoint(x: 10, y: 60), 2.2), (CGPoint(x: -40, y: 45), 9)])
            let m = PlayCast.moves(kind).first { $0.name == name }!
            var worst = 0.0
            for stop in stride(from: 0.05, through: 3.5, by: 0.15) {
                var b = bodies(kind), t = 0.0
                b.begin(m, pointer.at(0))
                while t < stop { b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60 }
                b.comeHome(hurry: true)
                let from = t
                while !b.isHome, t - from < 2 { b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60 }
                #expect(b.isHome, "\(kind) \(name) called at \(stop): \(b.doing)")
                worst = max(worst, t - from)
            }
            #expect(worst <= 0.6, "\(kind) \(name): \(worst) s")
            print("\(kind) \(name): home within \(String(format: "%.2f", worst)) s when called back")
        }
    }

    /// A pointer that is carried away too fast, or too far, is let go.
    @Test func itLetsGo() {
        for (kind, name) in [(MascotKind.cat, "pounce"), (.bat, "perch"), (.flame, "leap"), (.zembil, "snap")] {
            // Rests long enough to be caught, then leaves for the other end of the screen.
            let pointer = Pointing(path: [(CGPoint(x: -30, y: 40), 0), (CGPoint(x: -30, y: 40), 2.6), (CGPoint(x: -900, y: 500), 2.9), (CGPoint(x: -900, y: 500), 9)])
            var b = bodies(kind), t = 0.0, caughtAt: Double?, far: CGFloat = 0
            b.begin(PlayCast.moves(kind).first { $0.name == name }!, pointer.at(0))
            while t < 9, !(b.isHome && t > 0.1) {
                b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60
                if b.caught, caughtAt == nil { caughtAt = t }
                far = max(far, hypot(b.bounds.midX, b.bounds.midY))
            }
            #expect(caughtAt != nil, "\(kind) never caught")
            #expect(b.isHome)
            #expect(far < PlayBrain.Limits.reach + 40, "\(kind) carried \(far)")
        }
    }

    /// The little fire Alev lights at the pointer's tip goes out when the pointer is pulled away fast, and nothing burns on once it is home.
    @Test func aFastPointerBlowsTheSparkOut() {
        let pointer = Pointing(path: [(CGPoint(x: -30, y: 40), 0), (CGPoint(x: -30, y: 40), 1.8), (CGPoint(x: 90, y: 140), 1.88), (CGPoint(x: 90, y: 140), 9)])
        var b = FlamePlayer(pose: MascotMoves.pose(.idle, .flame), seed: 3), t = 0.0, litAt: Double?, blownAt: Double?
        b.begin(FlamePlayer.moves.first { $0.leaves }!, pointer.at(0))
        while t < 9, !(b.isHome && t > 0.1) {
            b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60
            if let w = b.wick {
                if litAt == nil { litAt = t }
                if w.blown, blownAt == nil { blownAt = t }
            }
        }
        #expect(litAt != nil, "never lit")
        #expect(blownAt.map { $0 < 2 } == true, "lit at \(String(describing: litAt)), blown at \(String(describing: blownAt))")
        #expect(b.isHome && b.wick == nil)
    }

    /// Left alone, the little fire burns down within a few seconds.
    @Test func theSparkBurnsDown() {
        let pointer = Pointing(path: [(CGPoint(x: -30, y: 40), 0), (CGPoint(x: -30, y: 40), 12)])
        var b = FlamePlayer(pose: MascotMoves.pose(.idle, .flame), seed: 5), t = 0.0, lit = 0.0
        b.begin(FlamePlayer.moves.first { $0.leaves }!, pointer.at(0))
        while t < 12, !(b.isHome && t > 0.1) {
            b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60
            if let w = b.wick, w.out == nil { lit += 1.0 / 60; #expect(!w.blown) }
        }
        #expect(lit > 1 && lit < 3, "burnt \(lit) s")
        #expect(b.isHome)
    }

    /// Zembil never goes farther than the reach of a game (its rope hangs from above the screen's edge), and whatever it throws
    /// comes back into the basket.
    @Test func theRopeHoldsAndTheCherryComesBack() {
        let ways: [[(CGPoint, Double)]] = [[(CGPoint(x: -30, y: 40), 0), (CGPoint(x: -30, y: 40), 6)],
                                           [(CGPoint(x: -60, y: 120), 0), (CGPoint(x: -60, y: 120), 1.2), (CGPoint(x: 40, y: 150), 2), (CGPoint(x: -140, y: 80), 2.8), (CGPoint(x: -140, y: 80), 9)],
                                           [(CGPoint(x: -10, y: 20), 0), (CGPoint(x: -10, y: 20), 0.9), (CGPoint(x: -400, y: 300), 1.1), (CGPoint(x: -400, y: 300), 9)]]
        for m in ZembilPlayer.moves {
            for (n, way) in ways.enumerated() {
                let pointer = Pointing(path: way)
                var b = ZembilPlayer(pose: MascotMoves.pose(.idle, .zembil), seed: 7), t = 0.0, longest: CGFloat = 0, farthest: CGFloat = 0, threw = false
                b.begin(m, pointer.at(0))
                while t < 12, !(b.isHome && t > 0.1) {
                    b.step(1.0 / 60, pointer.at(t)); t += 1.0 / 60
                    if b.isFree { longest = max(longest, (b.knot.p - b.anchor).size); farthest = max(farthest, (b.knot.p - b.home).size) }
                    if let c = b.cherry, c.way != .held { threw = true }
                }
                #expect(farthest <= PlayBrain.Limits.reach, "\(m.name) path \(n): went \(farthest)")
                #expect(longest <= PlayBrain.Limits.reach - ZembilPlayer.anchor.y, "\(m.name) path \(n): rope \(longest)")
                #expect(b.isHome && b.cherry == nil && !b.isFree, "\(m.name) path \(n): \(b.doing)")
                if m.name == "toss", n == 0 { #expect(threw) }
            }
        }
    }

    /// Every creature's "enough" is over in two and a half seconds and leaves it as it was.
    @Test func endingsAreShortAndComeBack() {
        for kind in [MascotKind.flame, .zembil] {
            let base = MascotMoves.pose(.idle, kind)
            for e in [PlayEnding.content, .worn, .sulk] {
                for side in [-1.0, 1] {
                    guard let s = PlayEndings.script(kind, e, side: side, rope: base[.reach]) else { Issue.record("\(kind) \(e)"); continue }
                    var rig = MascotRig(base: base), t = 0.0
                    rig.play(s)
                    while rig.step(1.0 / 120), t < 6 { t += 1.0 / 120 }
                    #expect(t <= 2.5, "\(kind) \(e): \(t) s")
                    for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
                        #expect(abs(rig.pose[c] - base[c]) < 0.05, "\(kind) \(e) \(c): \(rig.pose[c]) vs \(base[c])")
                    }
                }
            }
        }
        #expect(PlayEndings.script(.cat, .content, side: 1) == nil)
    }

    /// Getting away, Alev and Zembil end up wholly behind the housing beside them, and peeping shows only an edge of them.
    @Test func awayIsBehindTheHousing() {
        for kind in [MascotKind.flame, .zembil] {
            for side: CGFloat in [-1, 1] {
                let hid = MascotAttitude.away(kind, side: side, look: CGPoint(x: -30 * side, y: 30), peeping: false, housing: true)
                let peep = MascotAttitude.away(kind, side: side, look: CGPoint(x: -30 * side, y: 30), peeping: true, housing: true)
                // Half its width, generously: a flame is 9 wide each side, the basket 12 with its rim.
                let half: CGFloat = kind == .flame ? 9 : 12
                #expect(hid.shift.x - half >= MascotAttitude.housing, "\(kind) hidden at \(hid.shift.x)")
                #expect(peep.shift.x - half < MascotAttitude.housing && peep.shift.x > MascotAttitude.housing - 4, "\(kind) peeping at \(peep.shift.x)")
                #expect(hid.pose[.ledge] == 0)
            }
        }
    }

    /// Teased, the hanging bat gets away along the edge, in sight: all of it, never pulled up by the pointer (owner,
    /// 2026-12-18: it hid whenever the pointer came near; the game's own moves stay as they were).
    @Test func theBatDodgesInSight() {
        for side: CGFloat in [-1, 1] {
            let away = MascotAttitude.away(.bat, side: side, look: CGPoint(x: -30 * side, y: 30), peeping: false, housing: true)
            #expect(away.peep == nil, "\(side)")
            #expect(away.shift.x * side < 0 && abs(away.shift.x) <= 26, "\(side): \(away.shift)")
        }
        // Up behind the edge (a panel or window buttons), only the eyes now and then, as before.
        #expect(MascotAttitude.away(.bat, side: 1, look: .zero, peeping: true, housing: true, tucked: true).peep == 20)
    }

    @Test func everyKindHasAPlace() {
        for k in MascotKind.allCases {
            let m = PlayCast.moves(k)
            #expect(Set(m.map(\.name)).count == m.count)
            if MascotKind.offered.contains(k) { #expect(m.count >= 2 && m.contains { $0.leaves } && m.contains { !$0.leaves }, "\(k)") }
        }
    }
}

