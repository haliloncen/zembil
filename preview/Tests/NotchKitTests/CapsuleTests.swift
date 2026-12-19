import AppKit
import CoreGraphics
import LocaleKit
import Testing
@testable import NotchKit

/// Seven points a letter, a bit more for the value's digits: the layout without the system's fonts.
private func measure(_ s: String, _ style: CapsuleText.Style) -> CGFloat { CGFloat(s.count) * (style == .more ? 6 : 7) }

private func plain(bar: CGFloat, width: CGFloat = 1920) -> ScreenGeometry {
    ScreenGeometry(kind: .plain, screenFrame: CGRect(x: -103, y: 1117, width: width, height: 1080), notchRect: nil, menuBarHeight: bar, centerX: -103 + width / 2)
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@Suite(.language("tr")) struct RunClockTests {
    @Test func text() {
        #expect(RunClock.text(0) == "0:00")
        #expect(RunClock.text(42.9) == "0:42")
        #expect(RunClock.text(728) == "12:08")
        #expect(RunClock.text(3599) == "59:59")
        #expect(RunClock.text(3600) == "1 sa")
        #expect(RunClock.text(3845) == "1 sa 4 dk")
        #expect(RunClock.text(26 * 3600 + 59) == "26 sa")
        #expect(RunClock.text(-5) == "0:00" && RunClock.text(.nan) == "0:00" && RunClock.text(.infinity) == "0:00")
    }

    @Test func stepsOnceASecondThenOnceAMinute() {
        #expect(abs(RunClock.nextChange(after: 42.25) - 0.75) < 1e-9)
        #expect(RunClock.nextChange(after: 10) == 1)
        #expect(RunClock.nextChange(after: 3599.5) == 0.5)
        #expect(RunClock.nextChange(after: 3600) == 60)
        #expect(RunClock.nextChange(after: 3725) == 55)
        // The text changes exactly where the clock says it does.
        for t in stride(from: 0.0, through: 7300, by: 37.3) {
            let next = RunClock.nextChange(after: t)
            #expect(RunClock.text(t + next) != RunClock.text(t))
            #expect(RunClock.text(t + next - 0.01) == RunClock.text(t))
        }
    }

    @Test func roomGrowsAStepEarlyAndNeverNarrows() {
        #expect(RunClock.widest(0) == "0:00" && RunClock.widest(599) == "0:00" && RunClock.widest(600) == "00:00" && RunClock.widest(3599) == "00:00")
        #expect(RunClock.widest(3600) == "0 sa 00 dk" && RunClock.widest(35999) == "0 sa 00 dk" && RunClock.widest(36000) == "00 sa 00 dk")
        // From the last step before a new span on, the room is that of the span to come.
        #expect(RunClock.room(598) == "0:00" && RunClock.room(599) == "00:00" && RunClock.room(3598.5) == "00:00" && RunClock.room(3599) == "0 sa 00 dk")
        #expect(RunClock.room(3600) == "0 sa 00 dk" && RunClock.room(35939) == "0 sa 00 dk" && RunClock.room(35940) == "00 sa 00 dk")
        // With the system's font: the text on show, and the next one, fit the room; the room never narrows.
        var last: CGFloat = 0
        for t in (Array(stride(from: 0.0, through: 40_000, by: 7.3)) + [599, 600, 3599, 3600, 3660, 35940, 36000, 36060]).sorted() {
            let room = CapsuleText.width(RunClock.room(t), .value)
            #expect(CapsuleText.width(RunClock.text(t), .value) <= room)
            #expect(CapsuleText.width(RunClock.text(t + RunClock.nextChange(after: t)), .value) <= room)
            #expect(room >= last)
            last = room
        }
    }

    @Test func spoken() {
        #expect(RunClock.spoken(42) == "42 saniye")
        #expect(RunClock.spoken(728) == "12 dakika")
        #expect(RunClock.spoken(3845) == "1 saat 4 dakika")
        #expect(RunClock.spoken(7200) == "2 saat")
    }
}

@Suite struct CapsuleTextTests {
    @Test func shortensInASensiblePlace() {
        let line = "/usr/local/bin/python3 scripts/egitim_verisi_hazirla.py --ortam test"
        // The program's folders go first.
        #expect(CapsuleText.shorten(line, to: 400, measure: measure) == "python3 scripts/egitim_verisi_hazirla.py --ortam test")
        // Then whole words from the end, unless that leaves too little; then the long word keeps its end.
        let short = CapsuleText.shorten(line, to: 150, measure: measure)
        #expect(short == "python3 egitim_v…a.py")
        #expect(CapsuleText.shorten("pnpm test --watch --reporter dot", to: 150, measure: measure) == "pnpm test --watch…")
        #expect(CapsuleText.shorten("pnpm", to: 10, measure: measure) == nil)
        for width in stride(from: 40.0, through: 400, by: 7) {
            if let s = CapsuleText.shorten(line, to: width, measure: measure) { #expect(measure(s, .lead) <= width) }
        }
    }

    @Test func steadyWidthForChangingDigits() {
        #expect(CapsuleText.steady("12:08") == "00:00")
        #expect(CapsuleText.steady("1 sa 4 dk") == "0 sa 0 dk")
        #expect(CapsuleText.steady("%66") == "%00")
    }
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@Suite(.language("tr")) struct CapsuleLayoutTests {
    private func item(_ state: NotchState, name: String = "zembil", progress: Double? = nil, what: String? = nil, headline: String? = nil, started: Double? = 0, took: Double? = nil) -> NotchModel {
        var m = NotchModel()
        // A result's duration comes from the work it ends.
        if let took { m.apply(state: .busy, tab: "1", name: name, text: "", progress: nil, what: what, now: 0) }
        m.apply(state: state, tab: "1", name: name, text: state == .waiting ? "pnpm db:gecis --ortam test" : "", progress: progress, headline: headline, what: what,
                started: took == nil ? started : nil, now: took ?? 42)
        return m
    }

    @Test func roomFollowsTheDisplay() {
        #expect(CapsuleRoom.width(screen: 1920) == 260)
        #expect(CapsuleRoom.width(screen: 2560) == 260)
        // 15 % of the width, and never into the menus of the app on the left or the status items on the right.
        #expect(CapsuleRoom.width(screen: 1728) == 108)
        #expect(CapsuleRoom.width(screen: 1680) == 60)
        #expect(CapsuleRoom.width(screen: 1440) == 0)
        for w in stride(from: 800.0, through: 6000, by: 40) {
            let room = CapsuleRoom.width(screen: w)
            #expect(room <= 260 && room <= w * 0.15)
            if room > 0 { #expect(w / 2 - room / 2 >= CapsuleRoom.menus) }
        }
    }

    @Test func heightFollowsTheMenuBar() {
        #expect(CapsuleRoom.height(menuBar: 24) == 20)
        #expect(CapsuleRoom.height(menuBar: 30) == 24)
        #expect(CapsuleRoom.height(menuBar: 33) == 26)
        #expect(CapsuleRoom.height(menuBar: 37) == 26)
        #expect(CapsuleRoom.height(menuBar: 0) == 24)
        for bar in [24.0, 30, 33, 37] {
            let g = plain(bar: bar), c = CapsuleFit.make(CapsuleContent(item(.busy)), height: CapsuleRoom.height(menuBar: bar), room: 260, mascot: true, measure: measure)
            let l = IslandLayout.make(.mini, geometry: g, focus: nil, listCount: 0, mascot: true, capsule: c)
            // Centred in the bar, on whole points.
            #expect(l.top >= 2 && l.top + l.height <= bar && abs((bar - l.height) / 2 - l.top) <= 0.5 && l.top == l.top.rounded())
        }
        let none = IslandLayout.make(.mini, geometry: plain(bar: 0), focus: nil, listCount: 0, capsule: CapsuleFit.make(CapsuleContent(item(.busy)), height: 24, room: 260, mascot: false, measure: measure))
        #expect(none.top == 2 && none.height == 24)
    }

    @Test func wordsWhenThereIsRoomCompactWhenNot() {
        let c = CapsuleContent(item(.busy, what: "Claude Code", headline: "Claude Code çalışıyor"))
        #expect(c.leads == ["Claude Code çalışıyor", "Claude Code"])
        #expect(c.sub == "zembil")
        let wide = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 42, measure: measure)
        #expect(!wide.isCompact && wide.hasValue)
        // The folder tells two agents apart; the verb gives way for it.
        #expect(wide.lead == "Claude Code" && wide.sub == "zembil")
        #expect(wide.width <= 260)
        let roomy = CapsuleFit.make(c, height: 24, room: 400, mascot: true, now: 42, measure: measure)
        #expect(roomy.lead == "Claude Code çalışıyor" && roomy.sub == "zembil")
        let none = CapsuleFit.make(c, height: 24, room: 0, mascot: true, now: 42, measure: measure)
        #expect(none.isCompact && !none.hasValue && none.lead.isEmpty)
        #expect(none.width == 54)
        // A percentage stays even then.
        let bar = CapsuleFit.make(CapsuleContent(item(.busy, progress: 0.66)), height: 24, room: 0, mascot: true, measure: measure)
        #expect(bar.isCompact && bar.hasValue && bar.width > none.width)
        // Not as the neck of a card.
        #expect(!CapsuleFit.make(CapsuleContent(item(.busy, progress: 0.66)), height: 24, room: 0, mascot: true, bare: true, measure: measure).hasValue)
    }

    @Test func neverAnEmptyHalfAndEvenMargins() {
        let models = [item(.busy, what: "pnpm test"), item(.busy, progress: 0.4, what: "pnpm build"), item(.waiting), item(.done, what: "swift test", took: 81),
                      item(.failed, what: "/usr/local/bin/python3 scripts/egitim_verisi_hazirla.py --ortam test --hepsi", took: 3)]
        for m in models {
            for room in stride(from: 0.0, through: 260, by: 13) {
                for mascot in [true, false] {
                    let f = CapsuleFit.make(CapsuleContent(m), height: 24, room: room, mascot: mascot, now: 100, measure: measure)
                    #expect(f.isCompact ? f.width <= 90 : f.width <= room)
                    #expect(f.width.truncatingRemainder(dividingBy: 2) == 0)
                    // The mark sits as far from its end as from the top and the bottom.
                    let inset = (24 - CapsuleFit.mark) / 2
                    #expect(mascot ? f.width - f.markX - CapsuleFit.mark == inset : f.markX == inset)
                    guard !f.isCompact else { continue }
                    // What is written ends 10 or 11 points before what closes the line, whatever the room.
                    let used = f.leadX + measure(f.lead, .lead) + (f.sub.isEmpty ? 0 : 6 + measure(f.sub, .sub))
                    let right = f.hasValue ? f.valueRight + measure(CapsuleText.steady(CapsuleContent(m).value.text(now: 100)), .value) : (mascot ? inset + CapsuleFit.mark : 0)
                    let more = f.more.isEmpty ? 0 : 6 + f.moreWidth
                    #expect(f.width - used - right - more >= 10 && f.width - used - right - more <= 12)
                }
            }
        }
    }

    @Test func aCountForMoreRunningTabs() {
        var m = item(.busy, what: "pnpm test")
        m.apply(state: .busy, tab: "2", name: "web", text: "", progress: nil, what: "pnpm build")
        m.apply(state: .busy, tab: "3", name: "api", text: "", progress: nil, what: "go test")
        let c = CapsuleContent(m)
        #expect(c.more == 2)
        let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, measure: measure)
        #expect(f.more == "+2" && f.width <= 260)
    }

    @Test func resultsSayHowLongTheyTook() {
        let c = CapsuleContent(item(.done, what: "pnpm test", took: 102))
        #expect(c.leads == ["pnpm test"] && c.sub == "bitti" && c.value == .took(102))
        #expect(c.value.text(now: 0) == "1:42")
        #expect(c.spoken(now: 0) == "pnpm test, bitti, 1 dakika sürdü")
        let failed = CapsuleContent(item(.failed, what: "swift test", took: 21))
        #expect(failed.sub == "hata")
        let wait = CapsuleContent(item(.waiting, headline: "Claude Code onay bekliyor"))
        #expect(wait.leads == ["pnpm db:gecis --ortam test"] && wait.value == .none)
        #expect(wait.spoken(now: 0) == "Claude Code onay bekliyor: pnpm db:gecis --ortam test, zembil")
    }

    @Test func voiceOverSaysWhatAndHowLong() {
        let c = CapsuleContent(item(.busy, what: "Claude Code", headline: "Claude Code çalışıyor", started: 0))
        #expect(c.spoken(now: 42) == "Claude Code çalışıyor, zembil, 42 saniyedir")
        #expect(c.spoken(now: 728) == "Claude Code çalışıyor, zembil, 12 dakikadır")
        #expect(c.spoken(now: 3600) == "Claude Code çalışıyor, zembil, 1 saattir")
        #expect(CapsuleContent(item(.busy, progress: 0.66, what: "pnpm build")).spoken(now: 0) == "pnpm build, zembil, %66")
    }

    @Test func cardsHangFromTheCapsule() {
        let g = plain(bar: 30)
        let c = CapsuleFit.make(CapsuleContent(item(.waiting)), height: 24, room: 260, mascot: true, wide: false, bare: true, measure: measure)
        let ask = IslandLayout.make(.ask, geometry: g, focus: nil, listCount: 0, mascot: true, capsule: c)
        #expect(ask.neck == c.width && ask.width == 440)
        // The card begins 3 pt below the menu bar, the neck stays inside it.
        #expect(ask.top + ask.shoulder == 33 && ask.top + 24 <= 30)
        #expect(ask.height == ask.shoulder + 112)
        // Without a menu bar (a full-screen app) a card is on its own.
        var hidden = g
        hidden.menuBarHeight = 0
        let alone = IslandLayout.make(.toast, geometry: hidden, focus: nil, listCount: 0, mascot: true, capsule: nil)
        #expect(alone.neck == 0 && alone.top == 10 && alone.height == 66)
    }
}

@Suite struct CapsuleShapeTests {
    @Test func everyShapeOnTheWayIsWhole() {
        let capsule = CapsuleShape(head: 216, body: 216, top: 3, bottom: 27, shoulder: 33)
        let card = CapsuleShape(head: 54, body: 440, top: 3, bottom: 145, shoulder: 33)
        #expect(capsule.isPlain && capsule.openness == 0)
        #expect(!card.isPlain && card.openness == 1)
        #expect(card.width == 440 && card.height == 142)
        var motion = CapsuleMotion(capsule)
        motion.go(to: card)
        var steps = 0, last = motion.shape
        while motion.isMoving, steps < 400 {
            motion.step(1.0 / 120)
            let s = motion.shape, b = s.path().boundingBoxOfPath
            #expect(b.minX >= -0.01 && b.maxX <= s.width + 0.01 && b.minY >= -0.01 && b.maxY <= s.height + 0.01)
            #expect(!b.isNull && b.width.isFinite)
            // No jumps: a frame (120 Hz) moves no farther than the spring itself does at its fastest.
            #expect(abs(s.width - last.width) < 25 && abs(s.bottom - last.bottom) < 12)
            last = s
            steps += 1
            // Turned round half way, it goes back from where it is.
            if steps == 12 { motion.go(to: capsule) }
        }
        #expect(!motion.isMoving && motion.shape == capsule)
        #expect(steps < 200)
    }
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@Suite(.language("tr")) struct StartTimeTests {
    @Test func survivesProgressAndQuestions() {
        var m = NotchModel()
        m.apply(state: .busy, tab: "1", name: "a", text: "pnpm test", progress: nil, now: 100)
        #expect(m.items["1"]?.started == 100 && m.items["1"]?.what == "pnpm test")
        m.apply(state: .busy, tab: "1", name: "a", text: "pnpm test", progress: 0.3, now: 130)
        m.apply(state: .busy, tab: "1", name: "a", text: "pnpm test", progress: 0.6, now: 140)
        #expect(m.items["1"]?.started == 100)
        m.apply(state: .waiting, tab: "1", name: "a", text: "?", progress: nil, now: 150)
        #expect(m.items["1"]?.started == 100)
        m.apply(state: .busy, tab: "1", name: "a", text: "pnpm test", progress: nil, now: 155)
        #expect(m.items["1"]?.started == 100)
        m.apply(state: .done, tab: "1", name: "a", text: "ok", progress: nil, headline: "Komut bitti", now: 160)
        #expect(m.items["1"]?.took == 60 && m.items["1"]?.started == nil && m.items["1"]?.what == "pnpm test")
        // Done said twice does not measure again.
        m.apply(state: .done, tab: "1", name: "a", text: "ok", progress: nil, now: 170)
        #expect(m.items["1"]?.took == 60)
        // New work starts its own clock.
        m.apply(state: .busy, tab: "1", name: "a", text: "pnpm build", progress: nil, now: 200)
        #expect(m.items["1"]?.started == 200 && m.items["1"]?.took == nil)
    }

    @Test func workHeldBackKeepsItsTrueStart() {
        var w = ShortWork(minimum: 10)
        _ = w.holds(.busy, "a", now: 50, shown: nil)
        _ = w.holds(.busy, "a", now: 55, shown: nil)
        #expect(w.start("a") == 50)
        let since = w.start("a")
        #expect(w.due(now: 60) == ["a"] && w.start("a") == nil)
        var m = NotchModel()
        m.apply(state: .busy, tab: "a", name: "x", text: "make", progress: nil, started: since, now: 60)
        #expect(m.items["a"]?.started == 50)
        // A caller that knows better: the start it gives wins over the first report.
        m.apply(state: .busy, tab: "b", name: "x", text: "", progress: nil, headline: "Claude Code çalışıyor", started: 12, now: 60)
        #expect(m.items["b"]?.started == 12 && m.items["b"]?.what == "Claude Code")
        // The same start given again, a little off, is the same work.
        m.apply(state: .busy, tab: "a", name: "x", text: "make", progress: 0.5, started: 50.4, now: 70)
        #expect(m.items["a"]?.started == 50)
    }

    @Test func noStartNoDuration() {
        var m = NotchModel()
        m.apply(state: .done, tab: "1", name: "a", text: "ok", progress: nil, now: 10)
        #expect(m.items["1"]?.took == nil)
        #expect(CapsuleContent(m).value == .none)
    }
}

/// The capsule's view itself, with the system's fonts, in a window that is never shown; movements are stepped by hand.
/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.serialized, .language("tr")) struct CapsuleViewTests {
    private static func running(_ what: String = "pnpm test", folder: String = "web", headline: String? = nil) -> CapsuleContent {
        var m = NotchModel()
        m.apply(state: .busy, tab: "1", name: folder, text: what, progress: nil, headline: headline, what: what, started: 0, now: 0)
        return CapsuleContent(m)
    }

    private static func shape(_ f: CapsuleFit, alpha: CGFloat = 1) -> CapsuleShape {
        CapsuleShape(head: f.width, body: f.width, top: 3, bottom: 3 + f.height, shoulder: 33, radius: f.height / 2, alpha: alpha)
    }

    /// A capsule in a window nobody sees, with these looks for as long as `body` runs.
    private static func view(_ options: CapsuleView.Options = .init(contrast: false, transparency: false, motion: false), _ body: (CapsuleView, NSWindow) -> Void) {
        let saved = CapsuleView.options
        CapsuleView.options = options
        defer { CapsuleView.options = saved }
        let v = CapsuleView(shape: CapsuleShape(head: 54, body: 54, top: 3, bottom: 27, shoulder: 33, alpha: 0))
        let window = NSWindow(contentRect: v.bounds, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = v
        body(v, window)
        v.stop()
    }

    @Test func aTimeThatOutgrowsItsRoomAsksForANewFit() {
        let c = Self.running()
        Self.view { v, _ in
            // Laid out at the first moment, the clock stepped on to the second: does it need a new fit?
            let steps: [(Double, Double, Bool)] = [(597, 598, false), (598, 599, true), (3540, 3599, true), (3599, 3600, false), (3600, 3660, false),
                                                   (32400, 35940, true), (35940, 36000, false), (36000, 36060, false), (36000, 39599, false)]
            for (laid, then, grows) in steps {
                var f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: laid)
                #expect(!f.isCompact && f.hasValue && f.valueWidth == CapsuleText.width(f.valueRoom, .value))
                v.show(c, f, goal: Self.shape(f), now: laid, animate: false)
                #expect(v.refresh(now: then) == grows, "\(RunClock.text(laid)) → \(RunClock.text(then))")
                if grows {
                    // What the island does then.
                    f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: then)
                    v.show(c, f, goal: Self.shape(f), now: then, animate: false)
                    #expect(!v.refresh(now: then))
                }
                // The value fits the place it was laid out for, so it never reaches the folder ("we1 sa 1 dk").
                guard let line = v.linesForTesting.last else { Issue.record("no words"); continue }
                #expect(line.value == RunClock.text(then))
                #expect(CapsuleText.width(line.value, .value) <= line.valueRoom, "\(line.value) in \(line.valueRoom)")
            }
        }
    }

    @Test func growingForTheNextTimeKeepsTheWords() {
        let c = Self.running()
        Self.view { v, _ in
            let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 3598)
            v.show(c, f, goal: Self.shape(f), now: 3598, animate: false)
            #expect(v.refresh(now: 3599))
            let wider = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 3599)
            #expect(wider.width > f.width)
            v.show(c, wider, goal: Self.shape(wider), now: 3599, animate: true)
            var steps = 0
            while v.isMoving, steps < 400 {
                v.advance(1.0 / 120)
                steps += 1
                // The same words stay in full while the capsule makes room for "1 sa …": no blink on the hour.
                #expect(v.linesForTesting.count == 1 && v.linesForTesting.allSatisfy { $0.alpha == 1 })
            }
            #expect(steps > 5 && v.shape.width == wider.width)
        }
    }

    @Test func reduceMotionFadesOutThenIn() {
        let wide = Self.running("Claude Code", folder: "zembil", headline: "Claude Code çalışıyor")
        Self.view(.init(contrast: false, transparency: false, motion: true)) { v, _ in
            var rested = 0
            v.onRest = { rested += 1 }
            let a = CapsuleFit.make(wide, height: 24, room: 260, mascot: true, now: 42)
            v.show(wide, a, goal: Self.shape(a), now: 42, animate: false)
            let home = CapsuleFit.make(CapsuleContent(), height: 24, room: 260, mascot: true)
            rested = 0
            v.show(CapsuleContent(), home, goal: Self.shape(home), now: 43, animate: true)
            // It does not change yet: the old capsule fades out as it is.
            #expect(v.shape.width == a.width && v.alphaValue == 1 && rested == 0)
            var steps = 0, changed = false, last = v.alphaValue
            while v.isMoving, steps < 200 {
                v.advance(1.0 / 120)
                steps += 1
                if v.shape.width == a.width, !changed {
                    // Fading out: the old words with the old shape, nothing cut.
                    #expect(v.alphaValue <= last && v.linesForTesting.last?.lead == "Claude Code")
                } else {
                    // Changed while nobody could see it, then fading in: the new shape, none of the old words.
                    if changed { #expect(v.alphaValue >= last) } else { #expect(last < 0.05 && v.alphaValue < 0.05) }
                    changed = true
                    #expect(v.shape.width == home.width)
                    #expect(v.linesForTesting.allSatisfy { $0.alpha == 0 })
                }
                last = v.alphaValue
            }
            #expect(changed && v.alphaValue == 1 && steps < 60 && rested >= 1)
        }
    }

    @Test func reduceMotionFadesBeforeItCloses() {
        let c = Self.running()
        Self.view(.init(contrast: false, transparency: false, motion: true)) { v, _ in
            var rested = 0
            v.onRest = { rested += 1 }
            let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 42)
            v.show(c, f, goal: Self.shape(f), now: 42, animate: false)
            rested = 0
            // Nothing to report: it closes where it is.
            v.show(c, f, goal: Self.shape(f, alpha: 0), now: 43, animate: true)
            #expect(rested == 0 && v.alphaValue == 1)
            var steps = 0, last = v.alphaValue
            while rested == 0, steps < 200 {
                v.advance(1.0 / 120)
                steps += 1
                #expect(v.alphaValue <= last)
                last = v.alphaValue
            }
            // The window goes away (the presenter orders it out on rest) only once it has faded.
            #expect(rested == 1 && v.alphaValue == 0 && steps >= 10)
        }
    }

    @Test func reduceMotionChangesAValueInPlace() {
        let c = Self.running()
        Self.view(.init(contrast: false, transparency: false, motion: true)) { v, _ in
            let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 42)
            v.show(c, f, goal: Self.shape(f), now: 42, animate: false)
            v.show(c, f, goal: Self.shape(f), now: 43, animate: true)
            #expect(!v.isMoving && v.alphaValue == 1 && v.linesForTesting.last?.value == "0:43")
        }
    }

    @Test func contrastSwitchedOnWhileItShows() {
        let c = Self.running()
        Self.view { v, _ in
            let f = CapsuleFit.make(c, height: 24, room: 260, mascot: true, now: 42)
            v.show(c, f, goal: Self.shape(f), now: 42, animate: false)
            #expect(abs((v.linesForTesting.last?.color ?? 0) - 0.68) < 0.01 && abs(v.rimTopForTesting - 0.32) < 0.01)
            CapsuleView.options.contrast = true
            v.matchSettings()
            // At once, not with the next state.
            #expect(abs((v.linesForTesting.last?.color ?? 0) - 0.9) < 0.01 && abs(v.rimTopForTesting - 0.85) < 0.01)
            CapsuleView.options.contrast = false
            v.matchSettings()
            #expect(abs((v.linesForTesting.last?.color ?? 0) - 0.68) < 0.01 && abs(v.rimTopForTesting - 0.32) < 0.01)
        }
    }

    @Test func theHomeCapsuleHasItsRimFromTheStart() {
        Self.view { v, _ in
            let home = CapsuleFit.make(CapsuleContent(), height: 24, room: 260, mascot: true)
            v.show(CapsuleContent(), home, goal: Self.shape(home), now: 0, animate: false)
            #expect(abs(v.rimTopForTesting - 0.32) < 0.01)
        }
    }

    @Test func aCardThatIsGoneLeavesNothingBehind() {
        Self.view { v, window in
            let ring = GlyphView(size: 18)
            ring.set(.ring(nil))
            v.card.frame.size = CGSize(width: 440, height: 120)
            v.card.addSubview(ring)
            #expect(ring.window === window)
            v.emptyCard()
            // Out of the window, its mark stops turning (its timer, or `MarkClock`, needs a window it can be seen in).
            #expect(v.card.subviews.isEmpty && v.card.frame.size == .zero && ring.window == nil)
        }
    }
}

/// Asserts Turkish words, so it runs in Turkish (`InLanguage`).
@MainActor @Suite(.language("tr")) struct HoverListTimeTests {
    @Test func aLongRunFitsItsRow() {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .medium)
        func width(_ s: String) -> CGFloat { ceil((s as NSString).size(withAttributes: [.font: font]).width) }
        var m = NotchModel()
        m.apply(state: .busy, tab: "1", name: "web", text: "pnpm test", progress: nil, started: 0, now: 0)
        guard let it = m.items["1"] else { Issue.record("no item"); return }
        // A label draws its text 2 pt inside its frame.
        for t in [42.0, 3599, 3660, 35940, 39540, 39599, 86340] {
            #expect(width(RunClock.text(t)) <= IslandPresenter.rowValueWidth(it, now: t) - 4, "\(RunClock.text(t))")
        }
        // Below ten hours the place stays as it always was.
        #expect(IslandPresenter.rowValueWidth(it, now: 35000) == 70)
    }
}

@Suite struct CapsuleClickTests {
    @Test func withACardOnlyTheNeckTakesClicksInTheBar() {
        let g = plain(bar: 30)
        var m = NotchModel()
        m.apply(state: .waiting, tab: "1", name: "zembil", text: "pnpm db:gecis --ortam test", progress: nil, now: 0)
        let content = CapsuleContent(m)
        let wide = CapsuleFit.make(content, height: 24, room: 260, mascot: true, measure: measure)
        let rest = IslandLayout.make(.mini, geometry: g, focus: nil, listCount: 0, mascot: true, capsule: wide).hitRect(in: g)
        let bare = CapsuleFit.make(content, height: 24, room: 260, mascot: true, wide: false, bare: true, measure: measure)
        let ask = IslandLayout.make(.ask, geometry: g, focus: nil, listCount: 0, mascot: true, capsule: bare)
        guard let neck = CapsulePresenter.neck(ask, in: g) else { Issue.record("no neck"); return }
        #expect(neck.width == bare.width && neck.width < rest.width)
        #expect(abs(neck.midX - g.centerX) < 0.01)
        // From the capsule's top down to where the card begins, 3 pt below the bar.
        #expect(neck.maxY == g.screenTop - ask.top && neck.minY == g.screenTop - 33)
        var hidden = g
        hidden.menuBarHeight = 0
        #expect(CapsulePresenter.neck(IslandLayout.make(.toast, geometry: hidden, focus: nil, listCount: 0, mascot: true, capsule: nil), in: hidden) == nil)
    }
}

@Suite(.language("en")) struct CapsuleEnglishTests {
    private func item(_ state: NotchState, progress: Double? = nil, what: String? = nil, headline: String? = nil, took: Double? = nil) -> NotchModel {
        var m = NotchModel()
        if let took { m.apply(state: .busy, tab: "1", name: "zembil", text: "", progress: nil, what: what, now: 0) }
        m.apply(state: state, tab: "1", name: "zembil", text: "", progress: progress, headline: headline, what: what, started: took == nil ? 0 : nil, now: took ?? 42)
        return m
    }

    @Test func theClockFromAnHourOn() {
        #expect(RunClock.text(728) == "12:08")
        #expect(RunClock.text(3600) == "1 hr")
        #expect(RunClock.text(3845) == "1 hr 4 min")
        #expect(RunClock.widest(3600) == "0 hr 00 min" && RunClock.widest(36000) == "00 hr 00 min")
        for t in stride(from: 3000.0, through: 40000, by: 997) {
            #expect(CapsuleText.width(RunClock.text(t), .value) <= CapsuleText.width(RunClock.room(t), .value))
        }
    }

    @Test func voiceOverSaysItInEnglish() {
        #expect(RunClock.spoken(1) == "1 second" && RunClock.spoken(3845) == "1 hour 4 minutes" && RunClock.spoken(7200) == "2 hours")
        let busy = CapsuleContent(item(.busy, what: "Claude Code", headline: "Claude Code is working"))
        #expect(busy.spoken(now: 42) == "Claude Code is working, zembil, for 42 seconds")
        #expect(busy.spoken(now: 3845) == "Claude Code is working, zembil, for 1 hour 4 minutes")
        #expect(CapsuleContent(item(.busy, progress: 0.66, what: "pnpm build")).spoken(now: 0) == "pnpm build, zembil, 66%")
        let done = CapsuleContent(item(.done, what: "pnpm test", took: 102))
        #expect(done.sub == "done" && done.spoken(now: 0) == "pnpm test, done, took 1 minute")
    }

    @Test func theAgentIsReadOutOfAnEnglishHeadline() {
        #expect(NotchModel.what(headline: "Claude Code is working", text: "") == "Claude Code")
        #expect(NotchModel.what(headline: "Claude Code çalışıyor", text: "") == nil)
        #expect(NotchModel.what(headline: " is working", text: "") == nil)
        #expect(LanguageScope.$code.withValue("tr") { NotchModel.what(headline: "Claude Code çalışıyor", text: "") } == "Claude Code")
    }

    @Test func charactersKeepTheirNames() {
        // Tekir, Alev and Zembil are names in every language; Yarasa is a word, "Bat" in English.
        #expect(MascotKind.offered.map(\.title) == ["Bat", "Tekir", "Alev", "Zembil"])
        #expect(LanguageScope.$code.withValue("tr") { MascotKind.offered.map(\.title) } == ["Yarasa", "Tekir", "Alev", "Zembil"])
        #expect(MascotEnergy.allCases.map(\.title) == ["Calm", "Normal", "Playful"])
        #expect(MascotPerch.allCases.map(\.title) == ["Below", "Beside"])
    }
}
