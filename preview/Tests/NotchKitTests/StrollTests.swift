import CoreGraphics
import Foundation
import Testing
@testable import NotchKit

// Strolls along the menu bar: when they happen, what keeps them home, and how every creature goes out and comes back.

private let kinds: [MascotKind] = [.cat, .bat, .flame, .zembil]
private let step = 1.0 / 60

/// The MacBook's layout (StrollSheet.track) and a display without a notch.
private func tracks(_ kind: MascotKind) -> [StrollTrack] {
    [StrollSheet.track(kind), .capsule(scale: 1, hangs: kind.hangs, top: 24)]
}

private struct Walk {
    var seconds = 0.0
    var biggestStep: CGFloat = 0
    var seenOutside = false
    var lowest: CGFloat = -.infinity, highest: CGFloat = .infinity
    var home = false
}

/// Runs an outing at 60 steps a second until it is home. `hurry`: at that second it is called home.
private func walk(_ kind: MascotKind, _ name: String, _ track: StrollTrack, seed: UInt64, hurry: Double? = nil, limit: Double = 40, step: Double = step) -> Walk {
    var dice = MascotDice(seed: seed)
    let outing = StrollBook.make(name, kind, track, &dice)!
    var body = StrollCast.body(kind, pose: MascotMoves.pose(.idle, kind), track: track, seed: seed)!
    body.begin(outing)
    var w = Walk()
    var last = body.position
    var called = false
    while w.seconds < limit {
        if let at = hurry, w.seconds >= at, !called { called = true; body.comeHome(hurry: true) }
        body.step(step)
        w.seconds += step
        let p = body.position
        if body.rate > 0 { w.biggestStep = max(w.biggestStep, hypot(p.x - last.x, p.y - last.y) * CGFloat(1.0 / 60 / step)) }
        if p.x < track.left - 30 || p.x > track.right + 30 { w.seenOutside = true }
        w.lowest = max(w.lowest, p.y)
        w.highest = min(w.highest, p.y)
        last = p
        if body.isHome { w.home = true; break }
    }
    return w
}

@Suite struct StrollPlannerTests {
    private func good() -> StrollPlanner.Conditions { StrollPlanner.Conditions(sinceNear: 60, idle: 3) }

    /// Oyuncu every few minutes, Normal now and then, Sakin never; the first one a few minutes after it starts.
    @Test(arguments: MascotEnergy.allCases) func energyDecidesHowOften(_ e: MascotEnergy) {
        var p = StrollPlanner(now: 0, seed: 1)
        p.configure(energy: e, lowPower: false, reduceMotion: false, now: 0)
        guard e != .calm else {
            #expect(p.consider(.cat, now: 10_000, good()) == .failure(.off))
            return
        }
        let first = e == .playful ? StrollPlanner.Limits.first : StrollPlanner.Limits.normalFirst
        #expect(p.consider(.cat, now: first.lowerBound - 1, good()) == .failure(.notDue))
        #expect((try? p.consider(.cat, now: first.upperBound + 1, good()).get()) != nil)
        p.finished(now: 1000)
        let gap = e == .playful ? StrollPlanner.Limits.gap : StrollPlanner.Limits.normalGap
        #expect(p.gaps == gap)
        #expect(p.consider(.cat, now: 1000 + gap.lowerBound - 1, good()) == .failure(.notDue))
        #expect((try? p.consider(.cat, now: 1000 + gap.upperBound + 1, good()).get()) != nil)
    }

    /// Changing between Normal and Oyuncu starts the pace of the new energy.
    @Test func aNewEnergyTakesItsOwnPace() {
        var p = StrollPlanner(now: 0, seed: 9)
        p.configure(energy: .normal, lowPower: false, reduceMotion: false, now: 0)
        #expect(p.due >= StrollPlanner.Limits.normalFirst.lowerBound)
        p.configure(energy: .playful, lowPower: false, reduceMotion: false, now: 100)
        #expect(p.due - 100 <= StrollPlanner.Limits.first.upperBound)
        #expect(p.gaps == StrollPlanner.Limits.gap)
    }

    /// Asked from its menu it goes whatever the planner thinks, and then waits a whole gap before it goes by itself.
    @Test func askedForItGoesAtOnce() {
        var p = StrollPlanner(now: 0, seed: 12)
        p.configure(energy: .normal, lowPower: false, reduceMotion: false, now: 0)
        let name = p.pick(.cat, now: 5)
        #expect(name != nil && StrollBook.names(.cat).contains(name!) || name == StrollBook.rare(.cat))
        #expect(p.consider(.cat, now: 60, good()) == .failure(.notDue))
        p.finished(now: 30)
        #expect(p.consider(.cat, now: 30 + StrollPlanner.Limits.normalGap.lowerBound - 1, good()) == .failure(.notDue))
        // Sakin never goes by itself, but goes when asked.
        var calm = StrollPlanner(now: 0, seed: 13)
        calm.configure(energy: .calm, lowPower: false, reduceMotion: false, now: 0)
        #expect(calm.pick(.flame, now: 1) != nil)
    }

    /// The open panel keeps only the bat that hangs below the notch at home.
    @Test func theOpenPanelKeepsOnlyTheHangingBatHome() {
        #expect(NotchIsland.panelKeepsHome(open: true, hangs: true))
        #expect(!NotchIsland.panelKeepsHome(open: true, hangs: false))
        #expect(!NotchIsland.panelKeepsHome(open: false, hangs: true))
    }

    /// Work that starts or ends is no news: strolls and games go on. Questions, results and errors call them home.
    @Test func onlyNewsCallsItHome() {
        #expect(NotchIsland.isNews(.waiting) && NotchIsland.isNews(.failed) && NotchIsland.isNews(.done))
        #expect(!NotchIsland.isNews(.busy) && !NotchIsland.isNews(.idle))
    }

    /// Three weeks of Normal: a stroll every 20 to 40 minutes.
    @Test func normalStrollsNowAndThen() {
        var p = StrollPlanner(now: 0, seed: 78)
        p.configure(energy: .normal, lowPower: false, reduceMotion: false, now: 0)
        var dice = MascotDice(seed: 6)
        var now = 0.0, back = 0.0, count = 0
        while now < 21 * 86_400 {
            now += Double.random(in: 5...15, using: &dice)
            guard case .success = p.consider(.cat, now: now, good()) else { continue }
            if count > 0 {
                #expect(now - back >= StrollPlanner.Limits.normalGap.lowerBound)
                #expect(now - back <= StrollPlanner.Limits.normalGap.upperBound + 16)
            }
            count += 1
            back = now + 15
            p.finished(now: back)
        }
        let perHour = Double(count) / (21 * 24)
        #expect(perHour > 1.4 && perHour < 3.1, "\(count) outings, \(perHour) an hour")
    }

    @Test func lowPowerAndReduceMotionKeepItHome() {
        for (lp, rm) in [(true, false), (false, true)] {
            var p = StrollPlanner(now: 0, seed: 2)
            p.configure(energy: .playful, lowPower: lp, reduceMotion: rm, now: 0)
            #expect(p.consider(.flame, now: 10_000, good()) == .failure(.off))
        }
    }

    @Test func everyConditionKeepsItHomeAndItAsksAgainLater() {
        let cases: [(WritableKeyPath<StrollPlanner.Conditions, Bool>, StrollPlanner.Refusal)] = [
            (\.asleep, .sleepy), (\.presenting, .presenting), (\.hidden, .hidden), (\.panel, .panel), (\.busy, .busy),
            (\.pressed, .pressed), (\.menu, .menu), (\.tired, .tired),
        ]
        for (key, why) in cases {
            var p = StrollPlanner(now: 0, seed: 3)
            p.configure(energy: .playful, lowPower: false, reduceMotion: false, now: 0)
            var c = good()
            c[keyPath: key] = true
            #expect(p.consider(.cat, now: 1000, c) == .failure(why))
            // Not again right away; after the retry it goes.
            #expect(p.consider(.cat, now: 1000 + StrollPlanner.Limits.retry.lowerBound - 1, good()) == .failure(.notDue))
            #expect((try? p.consider(.cat, now: 1000 + StrollPlanner.Limits.retry.upperBound + 1, good()).get()) != nil)
        }
        var p = StrollPlanner(now: 0, seed: 4)
        p.configure(energy: .playful, lowPower: false, reduceMotion: false, now: 0)
        var c = good()
        c.pointerBelowBar = 150
        #expect(p.consider(.bat, now: 1000, c) == .failure(.pointer))
        c = good()
        c.sinceNear = 3
        #expect(p.consider(.bat, now: 2000, c) == .failure(.pointer))
        c = good()
        c.idle = StrollPlanner.Limits.away + 1
        #expect(p.consider(.bat, now: 3000, c) == .failure(.nobody))
    }

    @Test func theGapGrowsWhileNobodyIsThere() {
        #expect(StrollPlanner.stretch(idle: 0) == 1)
        #expect(StrollPlanner.stretch(idle: StrollPlanner.Limits.idle) == 1)
        #expect(StrollPlanner.stretch(idle: StrollPlanner.Limits.idle + 400) == 2)
        #expect(StrollPlanner.stretch(idle: 100_000) == 4)
    }

    /// Three weeks of a Mac in use, the brain waking every 15 to 40 seconds: gaps of 4 to 10 minutes, never the same twice
    /// in a row, the rare one about once a day and never twice within 12 hours.
    @Test(arguments: kinds) func weeksOfStrolls(_ kind: MascotKind) {
        var p = StrollPlanner(now: 0, seed: 77)
        p.configure(energy: .playful, lowPower: false, reduceMotion: false, now: 0)
        var dice = MascotDice(seed: 5)
        var now = 0.0, back = 0.0, last: String?, rares: [Double] = [], count = 0
        let days = 21.0, rare = StrollBook.rare(kind)
        while now < days * 86_400 {
            now += Double.random(in: 15...40, using: &dice)
            guard case .success(let name) = p.consider(kind, now: now, good()) else { continue }
            if count > 0 {
                #expect(now - back >= StrollPlanner.Limits.gap.lowerBound)
                #expect(now - back <= StrollPlanner.Limits.gap.upperBound + 41)
            }
            #expect(name != last)
            if name == rare { if let r = rares.last { #expect(now - r >= StrollPlanner.Limits.rareEvery) }; rares.append(now) }
            last = name
            count += 1
            back = now + 15
            p.finished(now: back)
        }
        let perDay = Double(rares.count) / days
        #expect(perDay > 0.5 && perDay < 2.0, "rare \(rares.count) in \(days) days")
        #expect(Double(count) / days > 24 * 60 / 10.5, "\(count) outings")
    }

    /// Asleep with nobody at the Mac it stays asleep; with somebody there it is woken for the next look (`sleepy`).
    @Test func asleepItStaysAsleep() {
        var p = StrollPlanner(now: 0, seed: 6)
        p.configure(energy: .playful, lowPower: false, reduceMotion: false, now: 0)
        var c = good()
        c.asleep = true
        c.idle = StrollPlanner.Limits.idle + 1
        for k in 1...50 { #expect(p.consider(.zembil, now: Double(k) * 600, c) == .failure(.asleep)) }
        c.idle = StrollPlanner.Limits.idle - 1
        #expect(p.consider(.zembil, now: 51 * 600, c) == .failure(.sleepy))
    }
}

@Suite struct StrollPresenceTests {
    typealias H = StrollPresence.Holder

    /// A browser that keeps the display awake for a film in a tab in the background is nobody presenting: that sign kept the
    /// owner's creature home before. Nor is a browser in front in an ordinary (even a zoomed) window.
    @Test func aFilmInABrowserIsNoPresentation() {
        #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.google.Chrome")]) == nil)
        #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.google.Chrome", front: true)]) == nil)
        #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.apple.Safari", front: false, coversDisplay: true)]) == nil)
        #expect(StrollPresence.sign(mirrored: false, holders: []) == nil)
    }

    @Test func realPresentingCounts() {
        #expect(StrollPresence.sign(mirrored: true, holders: []) == .mirrored)
        // A slideshow or a film over the whole display, menu bar included, in front.
        #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.apple.Preview", front: true, coversDisplay: true)]) == .fullScreen(app: "com.apple.Preview"))
        // A slideshow, a shared screen being shown, a recording: whether in front or not.
        for app in ["com.apple.iWork.Keynote", "com.microsoft.Powerpoint", "com.apple.ScreenSharing", "com.obsproject.obs-studio", "com.loom.desktop"] {
            #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.google.Chrome"), H(app: app)]) == .sharing(app: app))
        }
        #expect(StrollPresence.Sign.sharing(app: "com.apple.iWork.Keynote").line == "presenting: com.apple.iWork.Keynote")
    }

    /// A call or chat app keeping the display awake is no presentation by itself: a Slack huddle without sharing, a clip in
    /// Slack, an evening in a Discord voice channel (the checker found Slack holding such a sign on the owner's Mac on
    /// 2026-12-18, which would have kept every stroll home). With a second sign it counts like any other app.
    @Test func aCallAloneIsNoPresentation() {
        #expect(StrollPresence.presenters.isDisjoint(with: StrollPresence.callers))
        #expect(StrollPresence.callers.contains("Cisco-Systems.Spark"))
        for app in StrollPresence.callers {
            #expect(StrollPresence.sign(mirrored: false, holders: [H(app: app)]) == nil, "\(app)")
            #expect(StrollPresence.sign(mirrored: false, holders: [H(app: app, front: true)]) == nil, "\(app) in front, in a window")
            #expect(StrollPresence.sign(mirrored: false, holders: [H(app: app, front: false, coversDisplay: true)]) == nil, "\(app) behind")
            #expect(StrollPresence.sign(mirrored: false, holders: [H(app: app, front: true, coversDisplay: true)]) == .fullScreen(app: app))
            #expect(StrollPresence.sign(mirrored: true, holders: [H(app: app)]) == .mirrored)
        }
        // The owner's Mac that morning: Slack and a browser holding the display awake, neither in front over the whole display.
        #expect(StrollPresence.sign(mirrored: false, holders: [H(app: "com.tinyspeck.slackmacgap"), H(app: "com.google.Chrome")]) == nil)
    }
}

@Suite struct StrollTrackTests {
    /// Status items may reach the housing on a crowded bar and cannot be seen without Accessibility: right of the housing it
    /// never stays, it only turns round there. Its only rest is home, in its own ear.
    @Test func theEarRestsOnlyAtHome() {
        let t = StrollSheet.track(.cat)
        let h = t.housing!
        #expect(t.rests == [-8...8])
        #expect(t.rests.allSatisfy { StrollTrack.ear.contains($0.lowerBound) && StrollTrack.ear.contains($0.upperBound) })
        #expect(t.far == nil)
        #expect(t.turn!.lowerBound >= h.upperBound + 14)
        #expect(t.turn!.upperBound - t.turn!.lowerBound <= 50)
        for x in stride(from: h.upperBound, through: t.right, by: 2) { #expect(!t.mayRest(x), "rests at \(x)") }
        // Left of the ear lie the app's menus: it goes there only briefly and never far.
        #expect(t.left >= StrollTrack.ear.lowerBound - 40)
        #expect(!t.mayRest(-30) && !t.mayRest(100) && !t.mayRest(t.right))
        // With the island's right ear, it turns round beyond that too.
        let wide = StrollTrack.ear(home: 0, scale: 1, housing: 18.5...203.5, screen: -770...958, rightEar: 60)
        #expect(wide.rests == [-8...8] && wide.turn!.lowerBound >= 203.5 + 60 + 14)
    }

    @Test func underTheHousingWindowButtonsAreAvoided() {
        let free = StrollTrack.below(home: 864, housing: 771.5...956.5)
        let blocked = StrollTrack.below(home: 864, housing: 771.5...956.5, blocked: [(-90)...(-40)])
        #expect(free.mayRest(-60) && !blocked.mayRest(-60))
        #expect(blocked.rests.allSatisfy { !$0.overlaps(-90 ... -40) })
        // Beyond the ends of the housing lie menus and status items: it rests only under the housing.
        for t in [free, blocked] { #expect(t.rests.allSatisfy { $0.lowerBound >= -92.5 && $0.upperBound <= 92.5 }) }
        #expect(!free.mayRest(free.right - 14) && !free.mayRest(free.left + 14))
    }

    @Test func withoutANotchItKeepsCloseToItsCapsule() {
        let t = StrollTrack.capsule(scale: 0.75, top: 24)
        #expect(t.left >= -121 && t.right <= 121)
        #expect(t.rests == [-6...6])
    }

    /// Everything that takes longer than a glance happens where it may stay; it never goes past its stretch.
    @Test(arguments: kinds) func outingsStayOnlyWhereTheyMay(_ kind: MascotKind) {
        // The MacBook's layout, a capsule, and an ear whose island reaches right of the housing (where it then turns round).
        for track in tracks(kind) + (kind == .bat ? [] : [StrollTrack.ear(home: 0, scale: 1, housing: 18.5...203.5, screen: -770...958, rightEar: 60, hangs: kind.hangs)]) {
            for name in StrollBook.all(kind) {
                for seed in UInt64(1)...12 {
                    var dice = MascotDice(seed: seed)
                    let o = StrollBook.make(name, kind, track, &dice)!
                    var x: CGFloat = 0
                    for part in o.parts {
                        switch part {
                        case .go(let to, _):
                            #expect(to >= track.left && to <= track.right)
                            x = to
                        case .act(let a, let s):
                            if s > 1.0 || a == .giant || a == .burst { #expect(track.mayRest(x), "\(kind) \(name) \(a) at \(x)") }
                        }
                    }
                }
            }
        }
    }
}

@Suite struct StrollBodyTests {
    /// Every outing of every creature, on both kinds of display: 8 to 20 seconds, home again, never a jump while it can be seen,
    /// never far beyond its stretch, never above the top of the screen or deep below the bar.
    @Test(arguments: kinds) func everyOutingGoesAndComesBack(_ kind: MascotKind) {
        for track in tracks(kind) {
            for name in StrollBook.all(kind) {
                for seed in UInt64(1)...5 {
                    // The stage steps at 60 or 30 frames a second.
                    let w = walk(kind, name, track, seed: seed, step: seed % 2 == 0 ? 1.0 / 30 : 1.0 / 60)
                    let notch = track == StrollSheet.track(kind)
                    let tag = "\(kind) \(name) seed \(seed) notch \(notch)"
                    #expect(w.home, "\(tag) not home after \(w.seconds)")
                    // Beside a notch 8 to 20 seconds; close to a capsule there is less room and it may be shorter.
                    #expect(w.seconds >= (notch ? 8 : 5) && w.seconds <= 20.5, "\(tag): \(w.seconds) s")
                    #expect(w.biggestStep < 6, "\(tag): jump \(w.biggestStep)")
                    #expect(!w.seenOutside, "\(tag)")
                    #expect(w.highest > -track.top - 30, "\(tag): \(w.highest)")
                    #expect(w.lowest < 80, "\(tag): \(w.lowest)")
                }
            }
        }
    }

    /// Called home at any moment, it is out of sight or home within a second and a half, and home within three.
    @Test(arguments: kinds) func itHurriesHomeFromAnyMoment(_ kind: MascotKind) {
        let track = StrollSheet.track(kind)
        for name in StrollBook.all(kind) {
            let whole = walk(kind, name, track, seed: 9).seconds
            for at in stride(from: 0.3, to: whole - 0.2, by: 0.9) {
                var dice = MascotDice(seed: 9)
                var body = StrollCast.body(kind, pose: MascotMoves.pose(.idle, kind), track: track, seed: 9)!
                body.begin(StrollBook.make(name, kind, track, &dice)!)
                var t = 0.0
                while t < at { body.step(step); t += step }
                guard !body.isHome else { continue }
                body.comeHome(hurry: true)
                #expect(body.hurrying)
                var gone: Double?
                var s = 0.0
                while s < 6, !body.isHome {
                    body.step(step)
                    s += step
                    if gone == nil, body.rate == 0 || abs(body.position.x) < 8 { gone = s }
                }
                #expect(body.isHome, "\(kind) \(name) at \(at)")
                #expect((gone ?? s) <= 1.5, "\(kind) \(name) at \(at): out of the way after \(gone ?? s)")
                #expect(s <= 3, "\(kind) \(name) at \(at): home after \(s)")
            }
        }
    }

    /// A paw on the ground stays where it is until it lifts: the cat never slides.
    @Test func theCatsPawsNeverSlide() {
        let track = StrollSheet.track(.cat)
        for name in StrollBook.all(.cat) {
            var dice = MascotDice(seed: 3)
            var cat = CatWalker(pose: MascotMoves.pose(.idle, .cat), track: track, seed: 3)
            cat.begin(StrollBook.make(name, .cat, track, &dice)!)
            var before = cat.paws, t = 0.0
            while t < 30, !cat.isHome {
                cat.step(step)
                t += step
                if case .go(_, let gait) = cat.phase, gait != .roll, cat.rate > 0 {
                    for (a, b) in zip(before, cat.paws) where a.down && b.down && a.held == nil && b.held == nil {
                        #expect(hypot(a.p.x - b.p.x, a.p.y - b.p.y) < 0.01, "\(name) at \(t)")
                    }
                }
                before = cat.paws
            }
        }
    }

    /// The pose it hands back is the one it took over: the figure at home goes on without a jump.
    @Test(arguments: kinds) func itHandsBackThePoseItTook(_ kind: MascotKind) {
        let track = StrollSheet.track(kind)
        let start = MascotMoves.pose(.idle, kind)
        for name in StrollBook.names(kind) {
            var dice = MascotDice(seed: 4)
            var body = StrollCast.body(kind, pose: start, track: track, seed: 4)!
            body.begin(StrollBook.make(name, kind, track, &dice)!)
            var t = 0.0
            while t < 30, !body.isHome { body.step(step); t += step }
            for c in MascotChannel.allCases where ![.open, .lookX, .lookY].contains(c) {
                #expect(abs(body.pose[c] - start[c]) < 0.05, "\(kind) \(name) \(c): \(body.pose[c]) vs \(start[c])")
            }
        }
    }
}

@Suite struct StrollGuardTests {
    @Test func thePointerNearTheBarSendsItHome() {
        let span: ClosedRange<CGFloat> = 700...1100, bar: CGFloat = 1085
        #expect(StrollGuard.hurry(pointer: pt(900, 1050), creature: pt(800, 1090), barBottom: bar, span: span))
        #expect(StrollGuard.hurry(pointer: pt(500, 1000), creature: pt(800, 1090), barBottom: bar, span: span))
        #expect(!StrollGuard.hurry(pointer: pt(900, 700), creature: pt(800, 1090), barBottom: bar, span: span))
        // Far to the side, near the bar, it may go on.
        #expect(!StrollGuard.hurry(pointer: pt(100, 1100), creature: pt(800, 1090), barBottom: bar, span: span))
        // Close to the creature it goes home whatever.
        #expect(StrollGuard.hurry(pointer: pt(820, 1000), creature: pt(800, 1090), barBottom: bar, span: span))
    }
}
