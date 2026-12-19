import Foundation
import Testing
@testable import SoundKit

/// The router's rules, one by one, on made-up time. Nothing is played: the router only answers with cues.
@Suite struct SoundRouterTests {
    /// Launched at 0; the launch's quiet is over at 8, so the tests start at 100.
    private func router(_ settings: SoundSettings = SoundSettings()) -> SoundRouter {
        SoundRouter(settings: settings, launchedAt: 0)
    }

    /// Hands the moments in at their times, then asks for every cue due up to `until`, in steps of 0.05 s.
    private func run(_ router: inout SoundRouter, _ moments: [(TimeInterval, SoundOccurrence)], until end: TimeInterval) -> [(TimeInterval, SoundCue)] {
        var cues: [(TimeInterval, SoundCue)] = []
        var pending = moments.sorted { $0.0 < $1.0 }
        var t = pending.first?.0 ?? 0
        while t <= end + 0.000_1 {
            while let next = pending.first, next.0 <= t + 0.000_1 {
                router.receive(next.1, at: next.0)
                pending.removeFirst()
            }
            if let deadline = router.nextDeadline, deadline <= t + 0.000_1, let cue = router.due(at: t) { cues.append((t, cue)) }
            t += 0.05
        }
        return cues
    }

    // MARK: each event

    @Test(arguments: SoundEvent.allCases) func eachEventPlaysItsOwnSoundWhenNobodyLooks(_ event: SoundEvent) {
        var settings = SoundSettings()
        settings[event].isOn = true // the account switch is off by default
        var r = router(settings)
        let cues = run(&r, [(100, SoundOccurrence(event, source: "p1"))], until: 103)
        #expect(cues.map(\.1.event) == [event])
        #expect(cues.first?.1.name == event.defaultSound)
        #expect(cues.first?.1.volume == SoundSettings.defaultVolume)
        // One gathering, then it plays: within half a second; a bell waits the echo window, for the news it may herald.
        let wait = event == .bell ? r.timing.echoWindow : r.timing.gather
        #expect(abs((cues.first?.0 ?? 0) - (100 + wait)) < 0.06)
    }

    @Test func theDefaultsAreOnExceptTheAccountSwitchAndAllDistinct() {
        let settings = SoundSettings()
        #expect(SoundEvent.allCases.filter { settings[$0].isOn } == [.needsYou, .agentFinished, .commandFinished, .commandFailed, .bell, .updateReady])
        let names = SoundEvent.allCases.map(\.defaultSound)
        #expect(Set(names).count == names.count)
        #expect(settings.enabled && !settings.alsoWhenLooking)
    }

    @Test func theAccountSwitchIsSilentByDefault() {
        var r = router()
        #expect(r.receive(SoundOccurrence(.accountSwitched, source: SoundOccurrence.accounts), at: 100) == .silent)
        #expect(run(&r, [], until: 102).isEmpty)
    }

    /// Owner, 2026-12-19: the notch's update notice had no sound. It has its own event, on by default (Submarine), and
    /// keeps the sounds' rules: muted, it is silent.
    @Test func theUpdateNoticePlaysItsOwnSound() {
        var r = router()
        let heard = run(&r, [(100, SoundOccurrence(.updateReady, source: SoundOccurrence.updates))], until: 102)
        #expect(heard.map(\.1.event) == [.updateReady] && heard.first?.1.name == "Submarine")
        var muted = SoundSettings()
        muted.enabled = false
        var quiet = router(muted)
        #expect(quiet.receive(SoundOccurrence(.updateReady, source: SoundOccurrence.updates), at: 100) == .off)
    }

    @Test func noneIsSilentAndAnEventSwitchedOffToo() {
        var settings = SoundSettings()
        settings[.agentFinished].name = ""
        settings[.commandFinished].isOn = false
        var r = router(settings)
        #expect(r.receive(SoundOccurrence(.agentFinished, source: "p1"), at: 100) == .silent)
        #expect(r.receive(SoundOccurrence(.commandFinished, source: "p2"), at: 100) == .silent)
        #expect(!r.isWaiting)
    }

    @Test func playSoundsOffSilencesEverything() {
        var r = router(SoundSettings(enabled: false))
        for event in SoundEvent.allCases { #expect(r.receive(SoundOccurrence(event, source: "p1"), at: 100) == .off) }
        #expect(run(&r, [], until: 102).isEmpty)
    }

    @Test func theVolumeTravelsWithTheCue() {
        var r = router(SoundSettings(volume: 0.25))
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1"))], until: 101)
        #expect(cues.first?.1.volume == 0.25)
    }

    // MARK: looking

    @Test func notForTheTabTheUserIsLookingAt() {
        var r = router()
        #expect(r.receive(SoundOccurrence(.commandFinished, source: "p1", looking: true), at: 100) == .looking)
        #expect(run(&r, [], until: 102).isEmpty)
        // Another tab, at the same time, is news.
        let cues = run(&r, [(103, SoundOccurrence(.commandFinished, source: "p2", looking: false))], until: 105)
        #expect(cues.map(\.1.event) == [.commandFinished])
    }

    @Test func alsoWhenLookingPlaysForTheTabInSight() {
        var r = router(SoundSettings(alsoWhenLooking: true))
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1", looking: true))], until: 101)
        #expect(cues.map(\.1.event) == [.needsYou])
    }

    // MARK: once per event

    @Test func theSameNewsTwiceIsOneSound() {
        var r = router()
        // Claude Code says "done" twice; the notch repeats its notice when the tab changes.
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1")), (101, SoundOccurrence(.agentFinished, source: "p1")),
                            (104.5, SoundOccurrence(.agentFinished, source: "p1"))], until: 106)
        #expect(cues.count == 1)
        #expect(r.log.contains { $0.hasPrefix("drop repeated agentFinished p1") })
    }

    @Test func theSameEventLaterIsNewsAgain() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1")), (110, SoundOccurrence(.agentFinished, source: "p1"))], until: 112)
        #expect(cues.map(\.1.event) == [.agentFinished, .agentFinished])
    }

    // MARK: echoes

    @Test func aBellBesideTheAgentsQuestionIsItsEcho() {
        var r = router()
        // The bell may come first or last; either way only "needs you" plays.
        let first = run(&r, [(100, SoundOccurrence(.bell, source: "p1")), (100.2, SoundOccurrence(.needsYou, source: "p1"))], until: 102)
        #expect(first.map(\.1.event) == [.needsYou])
        let after = run(&r, [(120, SoundOccurrence(.agentFinished, source: "p1")), (121.4, SoundOccurrence(.bell, source: "p1"))], until: 125)
        #expect(after.map(\.1.event) == [.agentFinished])
        #expect(r.log.contains("drop echo bell p1"))
    }

    /// The bell first, the agent's news up to the echo window later: the bell has not played yet, and never does.
    @Test(arguments: [0.6, 1.5, 1.9], [SoundEvent.needsYou, .agentFinished, .commandFailed])
    func aBellWellBeforeTheNewsIsStillItsEcho(after delay: TimeInterval, news: SoundEvent) {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.bell, source: "p1")), (100 + delay, SoundOccurrence(news, source: "p1"))], until: 106)
        #expect(cues.map(\.1.event) == [news], "bell \(delay) s before \(news)")
        // The news plays after its own gathering, not after the bell's longer wait.
        #expect(abs((cues.first?.0 ?? 0) - (100 + delay + r.timing.gather)) < 0.06)
        #expect(r.log.contains("drop echo bell p1"))
    }

    @Test(arguments: [0.2, 0.6, 1.5, 1.9]) func aBellAfterTheNewsIsDroppedAtOnce(after delay: TimeInterval) {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1")), (100 + delay, SoundOccurrence(.bell, source: "p1"))], until: 106)
        #expect(cues.map(\.1.event) == [.needsYou])
        #expect(r.log.contains("drop echo bell p1"))
        var direct = router()
        direct.receive(SoundOccurrence(.agentFinished, source: "p1"), at: 100)
        #expect(direct.receive(SoundOccurrence(.bell, source: "p1"), at: 100 + delay) == .echo)
    }

    @Test func aBellOutsideTheEchoWindowIsItsOwn() {
        var r = router()
        // Rung 2.5 s before the agent's question: it played at 102 (the bell's wait), the question at 103.2 (the gap).
        let cues = run(&r, [(100, SoundOccurrence(.bell, source: "p1")), (102.5, SoundOccurrence(.needsYou, source: "p1"))], until: 106)
        #expect(cues.map(\.1.event) == [.bell, .needsYou])
        #expect(abs((cues.first?.0 ?? 0) - 102) < 0.06)
        #expect(cues.count == 2 && abs(cues[1].0 - 103.2) < 0.06)
    }

    @Test func aLoneBellWaitsOnlyForItsOwnPanesNews() {
        var r = router()
        // Another pane's news does not take the bell: they are gathered, and the news, more important, plays.
        let cues = run(&r, [(100, SoundOccurrence(.bell, source: "p1")), (100.8, SoundOccurrence(.commandFinished, source: "p2"))], until: 104)
        #expect(cues.map(\.1.event) == [.commandFinished])
        #expect(abs((cues.first?.0 ?? 0) - 101.3) < 0.06)
        #expect(cues.first?.1.gathered == 2)
    }

    /// `cat` of a binary file: tens of thousands of bells from one pane. Every bell costs the same, the router keeps one
    /// time per event, one Tink plays, and the log says the repeats once.
    @Test func aFloodOfBellsCostsTheSamePerBell() {
        var r = router()
        let count = 50_000
        let start = Date()
        for i in 0 ..< count {
            r.receive(SoundOccurrence(.bell, source: "p1"), at: 100 + Double(i) / Double(count))
            if i % 10_000 == 0 { #expect(r.kept <= 3) }
        }
        let took = Date().timeIntervalSince(start)
        // Before, each bell looked at all the others of the last 5 s: 40 000 took 68 s in a debug build.
        #expect(took < 5, "took \(took) s")
        #expect(r.kept <= 3)
        let cues = run(&r, [], until: 104)
        #expect(cues.map(\.1.name) == ["Tink"])
        #expect(r.log.count <= SoundRouter.logLength)
        #expect(r.log.contains("(\(count - 2)× more)"))
        // The same while sounds are off and the pane is looked at: still one time per event.
        var off = router(SoundSettings(enabled: false))
        for i in 0 ..< count { off.receive(SoundOccurrence(.bell, source: "p1", looking: true), at: 100 + Double(i) / Double(count)) }
        #expect(off.kept <= 2)
    }

    @Test func anEchoStaysQuietEvenWhenItsEventIsSwitchedOff() {
        var settings = SoundSettings()
        settings[.needsYou].isOn = false
        var r = router(settings)
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1")), (100.1, SoundOccurrence(.bell, source: "p1"))], until: 102)
        #expect(cues.isEmpty)
    }

    @Test func anEchoOfWhatTheUserLooksAtStaysQuiet() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1", looking: true)), (100.1, SoundOccurrence(.bell, source: "p1"))], until: 102)
        #expect(cues.isEmpty)
    }

    @Test func aBellAloneRings() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.bell, source: "p1"))], until: 102)
        #expect(cues.map(\.1.name) == ["Tink"])
    }

    @Test func aBellInAnotherPaneIsNoEcho() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1")), (103, SoundOccurrence(.bell, source: "p2"))], until: 105)
        #expect(cues.map(\.1.event) == [.agentFinished, .bell])
    }

    // MARK: bursts and priority

    @Test func manyPanesFinishingAtOncePlayOnce() {
        var r = router()
        let moments = (0 ..< 6).map { (100 + Double($0) * 0.05, SoundOccurrence(.commandFinished, source: "p\($0)")) }
        let cues = run(&r, moments, until: 103)
        #expect(cues.count == 1)
        #expect(cues.first?.1.gathered == 6)
    }

    @Test func needsYouWinsOverFinished() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1")), (100.1, SoundOccurrence(.commandFinished, source: "p2")),
                            (100.3, SoundOccurrence(.needsYou, source: "p3"))], until: 103)
        #expect(cues.map(\.1.event) == [.needsYou])
    }

    @Test func aFailureWinsOverASuccess() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.commandFinished, source: "p1")), (100.1, SoundOccurrence(.commandFailed, source: "p2"))], until: 102)
        #expect(cues.map(\.1.event) == [.commandFailed])
    }

    @Test func soonAfterASoundTheNextWaitsItsTurn() {
        var r = router()
        // "Finished" plays at 100.5; "needs you" at 101.0 waits until 101.7 (the gap), then plays.
        let cues = run(&r, [(100, SoundOccurrence(.agentFinished, source: "p1")), (101, SoundOccurrence(.needsYou, source: "p2"))], until: 104)
        #expect(cues.map(\.1.event) == [.agentFinished, .needsYou])
        #expect(cues.count == 2 && cues[1].0 - cues[0].0 >= r.timing.gap - 0.000_1)
    }

    @Test func theSameEventAtMostOnceEveryFewSeconds() {
        var r = router()
        // Another pane finishing 2 s later: the same sound would come again too soon, so it does not.
        let cues = run(&r, [(100, SoundOccurrence(.commandFinished, source: "p1")), (102, SoundOccurrence(.commandFinished, source: "p2")),
                            (106, SoundOccurrence(.commandFinished, source: "p3"))], until: 108)
        #expect(cues.map(\.0).count == 2)
        #expect(r.log.contains("drop spacing commandFinished p2"))
    }

    @Test func anotherAgentAskingIsHeardOnceTheSameSoundMayComeAgain() {
        var r = router()
        // Two agents need the user 2 s apart: the second call is not lost, it waits until 4 s after the first.
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1")), (102, SoundOccurrence(.needsYou, source: "p2"))], until: 110)
        #expect(cues.map(\.1.event) == [.needsYou, .needsYou])
        #expect(cues.count == 2 && abs(cues[1].0 - (cues[0].0 + r.timing.sameEvent)) < 0.06)
        #expect(r.log.contains("hold needsYou p2"))
        // A third asking meanwhile joins the held call: one sound for both.
        var three = router()
        let more = run(&three, [(100, SoundOccurrence(.needsYou, source: "p1")), (102, SoundOccurrence(.needsYou, source: "p2")),
                                (103.5, SoundOccurrence(.needsYou, source: "p3"))], until: 110)
        #expect(more.count == 2 && more.last?.1.gathered == 2)
    }

    @Test func aHeldCallOfAClosedPaneIsForgotten() {
        var r = router()
        let first = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1")), (102, SoundOccurrence(.needsYou, source: "p2"))], until: 103)
        #expect(first.count == 1 && r.isWaiting)
        r.forget("p2")
        #expect(!r.isWaiting && r.nextDeadline == nil)
        #expect(run(&r, [], until: 106).isEmpty)
    }

    @Test func whenTheBestIsTooSoonTheNextOnePlays() {
        var r = router()
        let cues = run(&r, [(100, SoundOccurrence(.needsYou, source: "p1")),
                            (102, SoundOccurrence(.needsYou, source: "p2")), (102.1, SoundOccurrence(.commandFinished, source: "p3"))], until: 104)
        #expect(cues.map(\.1.event) == [.needsYou, .commandFinished])
    }

    // MARK: quiet times

    @Test func nothingInTheFirstSecondsAfterLaunch() {
        var r = SoundRouter(launchedAt: 50)
        #expect(r.receive(SoundOccurrence(.needsYou, source: "p1"), at: 52) == .launch)
        #expect(r.receive(SoundOccurrence(.needsYou, source: "p1"), at: 57.9) == .launch)
        #expect(r.receive(SoundOccurrence(.needsYou, source: "p1"), at: 58.1) == nil)
    }

    @Test func aHushedSourceStaysQuietWhileOthersSpeak() {
        var r = router()
        r.hush("restored", until: 110)
        #expect(r.receive(SoundOccurrence(.agentFinished, source: "restored"), at: 105) == .hushed)
        let cues = run(&r, [(105, SoundOccurrence(.commandFailed, source: "p2"))], until: 107)
        #expect(cues.map(\.1.event) == [.commandFailed])
        #expect(r.receive(SoundOccurrence(.agentFinished, source: "restored"), at: 111) == nil)
    }

    @Test func aClosedPaneTakesItsWaitingMomentWithIt() {
        var r = router()
        r.receive(SoundOccurrence(.commandFinished, source: "p1"), at: 100)
        r.forget("p1")
        #expect(r.nextDeadline == nil)
        #expect(run(&r, [], until: 102).isEmpty)
    }

    @Test func turningSoundsOffWhileAMomentWaitsPlaysNothing() {
        var r = router()
        r.receive(SoundOccurrence(.needsYou, source: "p1"), at: 100)
        r.settings.enabled = false
        #expect(r.due(at: 100.6) == nil)
        #expect(r.nextDeadline == nil)
    }
}
