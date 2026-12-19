import AppKit
import CoreGraphics
import LocaleKit
import Testing
@testable import NotchKit

// The creature at home answers the pointer at once (2026-12-18 morning): its eyes follow a pointer near by, a quick pass
// gets a start, a click a small bounce, a right click its menu.

private let kinds: [MascotKind] = [.cat, .bat, .flame, .zembil]

/// Runs a rig until everything rests (at most `limit` seconds) and returns how long it took and how many steps it drew.
private func settle(_ rig: inout MascotRig, limit: Double = 4) -> (seconds: Double, steps: Int) {
    var t = 0.0, steps = 0, drawn = rig.pose
    while rig.step(1 / rig.rate), t < limit {
        t += 1 / rig.rate
        if let h = rig.hold, h > 0.15 { rig.skip(h); t += h }
        if MascotRig.differs(drawn, rig.pose) { steps += 1; drawn = rig.pose }
    }
    return (t, steps)
}

@Suite struct GazeTests {
    /// The gaze wins over the eyes of whatever plays, the head goes a little along, and letting go brings back the eyes the
    /// script and the mood want.
    @Test(arguments: kinds) func theEyesFollowAndComeBack(_ kind: MascotKind) {
        let base = MascotMoves.pose(.idle, kind)
        var rig = MascotRig(base: base)
        let g = MascotGaze.toward(CGPoint(x: 80, y: 30), kind: kind, energy: .normal)
        #expect(g.x > 0.5 && g.y > 0)
        rig.look(g)
        _ = settle(&rig)
        for (c, v) in g.head { #expect(abs(rig.pose[c] - (base[c] + v)) < 0.05, "\(kind) \(c): \(rig.pose[c]) for \(base[c] + v)") }
        // A glance that plays meanwhile does not take the eyes away.
        rig.play(MascotMoves.script(.glance(x: -1, y: 0), kind))
        _ = settle(&rig)
        #expect(abs(rig.pose[.lookX] - g.x) < 0.03 && abs(rig.pose[.lookY] - g.y) < 0.03, "\(kind): \(rig.pose[.lookX]), \(rig.pose[.lookY])")
        rig.look(nil)
        _ = settle(&rig)
        for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
            // The glance holds its own pose on purpose (MascotRigTests); only the gaze's part must be gone.
            if [.lookX, .lookY, .open, .rot, .nod, .lean, .x, .earL, .earR, .lagX, .side, .reach, .heave, .tail, .swing, .tip, .slosh].contains(c) { continue }
            #expect(abs(rig.pose[c] - base[c]) < 0.01, "\(kind) \(c)")
        }
        #expect(abs(rig.pose[.lookX] - (-1)) < 0.05, "\(kind): the glance's eyes are back")
    }

    /// Following costs only while the pointer moves: a small turn of the eyes settles within a fraction of a second.
    @Test(arguments: kinds) func followingIsCheap(_ kind: MascotKind) {
        var rig = MascotRig(base: MascotMoves.pose(.idle, kind))
        rig.look(MascotGaze.toward(CGPoint(x: -60, y: 10), kind: kind, energy: .playful))
        rig.pace(30)
        let s = settle(&rig)
        #expect(s.seconds < 0.9, "\(kind): \(s.seconds) s")
        #expect(s.steps <= 26, "\(kind): \(s.steps) steps")
    }

    @Test(arguments: kinds) func reduceMotionAndLowPowerMoveOnlyTheEyes(_ kind: MascotKind) {
        for (rm, lp) in [(true, false), (false, true)] {
            let g = MascotGaze.toward(CGPoint(x: 90, y: -20), kind: kind, energy: .playful, reduceMotion: rm, lowPower: lp, open: MascotMoves.pose(.idle, kind)[.open])
            // Nothing but the eyes: the bat opens its shut eyes to follow.
            #expect(Set(g.head.keys).isSubset(of: [.open]))
            #expect(kind == .bat ? g.head[.open] != nil : g.head.isEmpty)
            #expect(g.x > 0.5)
        }
        let calm = MascotGaze.toward(CGPoint(x: 90, y: 0), kind: kind, energy: .calm)
        let playful = MascotGaze.toward(CGPoint(x: 90, y: 0), kind: kind, energy: .playful)
        let a = calm.head.values.map(abs).reduce(0, +), b = playful.head.values.map(abs).reduce(0, +)
        #expect(b > a)
    }

    @Test func aSmallMoveOfThePointerIsNoRedraw() {
        let a = MascotGaze.toward(CGPoint(x: 60, y: 0), kind: .cat, energy: .normal)
        let b = MascotGaze.toward(CGPoint(x: 61, y: 0.5), kind: .cat, energy: .normal)
        #expect(!b.differs(from: a, by: 0.09))
        #expect(b.differs(from: nil, by: 0.09))
        #expect(MascotGaze.toward(CGPoint(x: -60, y: 0), kind: .cat, energy: .normal).differs(from: a, by: 0.09))
    }

    @Test func aRigThatSnapsKeepsWatching() {
        var rig = MascotRig(base: MascotMoves.pose(.idle, .cat))
        let g = MascotGaze(x: 0.7, y: -0.3, head: [.rot: 2])
        rig.look(g)
        rig.snap(to: MascotMoves.pose(.busy, .cat))
        #expect(rig.gaze == g)
        #expect(abs(rig.pose[.lookX] - 0.7) < 1e-9)
        #expect(!rig.isMoving)
    }
}

@Suite struct ReactionTests {
    static let all: [MascotReaction] = [.flinch(side: -1), .flinch(side: 1), .boop, .perk]

    /// Every answer is over within a second and leaves the creature as it was, in every mood it may come in.
    @Test(arguments: kinds) func shortAndBackToItsPose(_ kind: MascotKind) {
        for mood in [MascotMood.idle, .busy, .waiting, .drowsy] {
            for r in Self.all {
                for e in MascotEnergy.allCases {
                    let base = MascotMoves.pose(mood, kind)
                    var rig = MascotRig(base: base)
                    let script = MascotReaction.script(r, kind, energy: e)
                    #expect(script.length <= 1.0, "\(kind) \(r.name): \(script.length) s")
                    rig.play(script)
                    let s = settle(&rig)
                    #expect(s.seconds < 2.2, "\(kind) \(mood) \(r.name) \(e): \(s.seconds) s")
                    for c in MascotChannel.allCases where !MascotChannel.effects.contains(c) {
                        #expect(abs(rig.pose[c] - base[c]) < 0.02, "\(kind) \(mood) \(r.name) leaves \(c) at \(rig.pose[c])")
                    }
                }
            }
        }
    }

    /// Cheap: a start costs a handful of steps, a click a few more.
    @Test(arguments: kinds) func cheap(_ kind: MascotKind) {
        for r in Self.all {
            var rig = MascotRig(base: MascotMoves.pose(.idle, kind))
            rig.play(MascotReaction.script(r, kind, energy: .playful))
            let s = settle(&rig)
            let limit = r == .boop || r == .perk ? 80 : 40
            #expect(s.steps <= limit, "\(kind) \(r.name): \(s.steps) steps")
        }
    }

    /// Reduce Motion: only the eyes, a blink. Low Power Mode: a start is a blink, a click a smaller bounce.
    @Test(arguments: kinds) func reduceMotionOnlyBlinks(_ kind: MascotKind) {
        for r in Self.all {
            let s = MascotReaction.script(r, kind, energy: .playful, reduceMotion: true)
            #expect(Set(s.keys.map(\.channel)) == [.open])
        }
        #expect(Set(MascotReaction.script(.flinch(side: 1), kind, energy: .normal, lowPower: true).keys.map(\.channel)) == [.open])
        #expect(MascotReaction.script(.boop, kind, energy: .normal, lowPower: true).keys.count > 2)
    }

    /// The brain lets a start through only over idle life and only while it can afford it; a click wakes a sleeper.
    @Test func whenItAnswers() {
        var b = MascotBrain(now: 0, seed: 3, energy: .normal)
        #expect(b.answer(.flinch(side: 1), now: 1) == .react)
        #expect(b.answer(.boop, now: 1) == .react)
        // A question: the alert is not interrupted.
        _ = b.handle(.status(.waiting, fresh: true), now: 2)
        #expect(b.answer(.flinch(side: 1), now: 2.1) == .none)
        #expect(b.answer(.boop, now: 2.1) == .none)
        _ = b.finished(steps: 30, now: 3)
        #expect(b.answer(.boop, now: 3.1) == .react)
        // Asleep: no start, but a click wakes it.
        var s = MascotBrain(now: 0, seed: 4, energy: .calm)
        var t = 0.0
        while s.mood != .asleep, t < 2000 {
            t = max(t + 0.5, s.nextWake ?? t + 1)
            if s.wake(now: t) != nil { _ = s.finished(steps: 5, now: t + 0.5) }
        }
        #expect(s.mood == .asleep)
        #expect(s.answer(.flinch(side: -1), now: t + 1) == .none)
        #expect(s.answer(.boop, now: t + 1) == .play(.wake))
        #expect(s.mood == .idle)
        // Paused: nothing.
        var p = MascotBrain(now: 0, seed: 5)
        p.pause(.tucked, now: 1)
        #expect(p.answer(.boop, now: 2) == .none)
    }

    @Test func deepInDebtItStopsStarting() {
        var b = MascotBrain(now: 0, seed: 6, energy: .normal)
        _ = b.finished(steps: Int(b.capacity * 2), now: 0.1)
        #expect(b.answer(.flinch(side: 1), now: 0.2) == .none)
        #expect(b.answer(.boop, now: 0.2) == .react)
    }
}

@MainActor
@Suite struct MascotMenuTests {
    /// The rows fit their words in the long languages too, and the menu stays small.
    @Test(arguments: ["en", "tr", "de", "ru", "fr", "pl"]) func rowsFit(_ code: String) {
        LanguageScope.$code.withValue(code) {
            let v = MascotMenuView(items: MascotMenuItem.allCases, standIn: true)
            let size = v.idealSize
            #expect(size.width <= 260, "\(code): \(size.width)")
            #expect(size.height == MascotMenuView.inset * 2 + 2 * MascotMenuView.rowHeight)
            for item in MascotMenuItem.allCases {
                let w = NSAttributedString(string: item.title, attributes: [.font: NSFont.systemFont(ofSize: 13)]).size().width
                #expect(w + 34 + 8 + 2 * MascotMenuView.inset <= size.width, "\(code) \(item): \(item.title)")
            }
        }
    }

    @Test func itsWordsComeFromTheCatalog() {
        LanguageScope.$code.withValue("tr") {
            #expect(MascotMenuItem.stroll.title == "Gezintiye çık")
            #expect(MascotMenuItem.play.title == "Oyna")
        }
        LanguageScope.$code.withValue("de") { #expect(MascotMenuItem.stroll.title == "Spazieren gehen") }
        LanguageScope.$code.withValue("en") { #expect(MascotMenuItem.play.title == "Play") }
    }

    /// The real panel, far off every screen: it opens under the bar and the point, takes no keyboard, a click on a row
    /// (events sent to its own window) chooses and closes it.
    @Test func aClickOnARowChooses() throws {
        let screen = CGRect(x: -30000, y: -30000, width: 1512, height: 982)
        let bar = screen.maxY - 37
        let menu = MascotMenu()
        var chosen: [MascotMenuItem] = []
        menu.onChoose = { chosen.append($0) }
        menu.show(MascotMenuItem.allCases, at: CGPoint(x: screen.midX - 30, y: screen.maxY - 20), barBottom: bar, screen: screen)
        #expect(menu.isOpen)
        let window = try #require(menu.viewForTesting?.window)
        #expect(window.frame.maxY <= bar)
        #expect(screen.contains(window.frame))
        #expect(!window.isKeyWindow && !window.canBecomeKey)
        // The second row: "Play".
        let v = try #require(menu.viewForTesting)
        let row = CGPoint(x: v.bounds.midX, y: MascotMenuView.inset + MascotMenuView.rowHeight / 2)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let e = try #require(NSEvent.mouseEvent(with: type, location: v.convert(row, to: nil), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1))
            window.sendEvent(e)
        }
        #expect(chosen == [.play])
        #expect(!menu.isOpen)
        // Shown again, it closes without a choice.
        menu.show([.stroll], at: CGPoint(x: screen.minX + 2, y: screen.maxY - 20), barBottom: bar, screen: screen)
        #expect(menu.items == [.stroll])
        #expect((menu.viewForTesting?.window?.frame.minX ?? 0) >= screen.minX + 6)
        menu.close(animated: false)
        #expect(!menu.isOpen)
        #expect(chosen == [.play])
    }

    @Test func itDrawsWithoutAWindowServer() {
        for dark in [true, false] {
            let image = NotchIsland.mascotMenuPicture(dark: dark, hover: .stroll)
            #expect(image != nil)
            #expect((image?.width ?? 0) > 200)
        }
    }
}
