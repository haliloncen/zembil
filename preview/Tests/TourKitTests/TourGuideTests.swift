import Foundation
import Testing
@testable import TourKit

/// A guide that has started, with the panel down and settled at t = 0.
private func running(_ progress: TourProgress = TourProgress(welcomed: true), context: TourContext = TourContext()) -> TourGuide {
    var guide = TourGuide(progress: progress, context: context)
    guide.start(now: 0)
    guide.handle(.panelShown, now: 0)
    return guide
}

private extension TourGuide {
    var shown: String? { note.map { "\($0.task?.rawValue ?? "farewell")/\($0.mood)" } }
}

@Suite("Tour: when a note comes")
struct TourTimingTests {
    let t = TourGuide.Timing()

    @Test func nothingBeforeStart() {
        var guide = TourGuide()
        guide.handle(.panelShown, now: 0)
        guide.update(now: 100)
        #expect(guide.note == nil)
        #expect(guide.nextWake(now: 100) == nil)
    }

    @Test func firstNoteWaitsForQuiet() {
        var guide = running()
        guide.update(now: t.settle)
        #expect(guide.note == nil) // the panel has just come down: quiet for `idle` first
        #expect(guide.nextWake(now: t.settle) == t.idle)
        guide.update(now: t.idle)
        #expect(guide.shown == "toggle/asking")
        #expect(guide.note?.greets == true)
        #expect(guide.note?.dots.first == .current)
        #expect(guide.note?.dots.dropFirst().allSatisfy { $0 == .todo } == true)
    }

    @Test func welcomeComesAsSoonAsThePanelSettles() {
        var guide = TourGuide()
        guide.welcome(now: 0)
        #expect(guide.progress.welcomed)
        #expect(guide.needsSave)
        guide.handle(.panelShown, now: 0)
        guide.handle(.typed, now: 0.2) // no note yet: nothing steps aside
        guide.update(now: t.settle)
        #expect(guide.shown == "toggle/asking")
    }

    @Test func nothingWhileHidden() {
        var guide = running()
        guide.handle(.panelHidden, now: 1)
        guide.update(now: 50)
        #expect(guide.note == nil)
        #expect(guide.nextWake(now: 50) == nil) // nothing ticks while nobody sees the panel
    }

    @Test func typingSendsItAsideAndItComesBackLaterEachTime() {
        var guide = running()
        guide.update(now: 3)
        #expect(guide.note != nil)
        guide.handle(.typed, now: 4)
        #expect(guide.note == nil)
        guide.update(now: 4 + t.aside - 0.1)
        #expect(guide.note == nil)
        guide.update(now: 4 + t.aside)
        #expect(guide.shown == "toggle/asking")
        guide.handle(.typed, now: 20)
        guide.update(now: 20 + 2 * t.aside - 0.1)
        #expect(guide.note == nil)
        guide.update(now: 20 + 2 * t.aside)
        #expect(guide.note != nil)
        // Never longer than the limit.
        for i in 0 ..< 6 { guide.handle(.typed, now: 100 + Double(i) * 100); guide.update(now: 100 + Double(i) * 100 + t.asideLimit) }
        #expect(guide.note != nil)
    }

    @Test func typingBeforeTheNoteCameAsksForALongerQuiet() {
        var guide = running()
        guide.handle(.typed, now: 0.5)
        guide.update(now: 0.5 + t.idle)
        #expect(guide.note == nil)
        guide.update(now: 0.5 + t.idleAfterWork)
        #expect(guide.note != nil)
    }

    @Test func aRunningCommandKeepsItAway() {
        var guide = running()
        guide.handle(.busy, now: 0.5)
        guide.update(now: 30)
        #expect(guide.note == nil)
        #expect(guide.nextWake(now: 30) == nil)
        guide.handle(.free, now: 40)
        #expect(guide.note != nil) // the last key was long ago, the panel settled long ago
    }

    @Test func showingAgainStartsAfresh() {
        var guide = running()
        guide.update(now: 3)
        guide.handle(.typed, now: 4)
        guide.handle(.typed, now: 5)
        guide.handle(.panelHidden, now: 6)
        guide.handle(.panelShown, now: 100)
        guide.update(now: 100 + t.idle)
        #expect(guide.note != nil)
    }

    @Test func aSecondSettleIsNotANewShowing() {
        var guide = running()
        guide.update(now: 3)
        guide.handle(.panelShown, now: 4) // the panel settled again after a resize
        #expect(guide.note != nil)
        guide.handle(.typed, now: 5)
        guide.handle(.panelShown, now: 6) // and again: the note still waits as long as after any aside
        guide.update(now: 5 + t.idleAfterWork)
        #expect(guide.note == nil)
        guide.update(now: 5 + t.aside)
        #expect(guide.note != nil)
    }
}

@Suite("Tour: tasks")
struct TourTaskTests {
    let t = TourGuide.Timing()

    @Test func doneWhileShownIsCelebratedThenTheNextComesInPlace() {
        var guide = running(TourProgress(done: [.toggle], welcomed: true))
        guide.update(now: 3)
        #expect(guide.shown == "newTab/asking")
        #expect(guide.note?.greets == false)
        guide.handle(.tabOpened, now: 4)
        #expect(guide.shown == "newTab/done")
        #expect(guide.note?.dots[1] == .done)
        #expect(guide.note?.step == nil)
        #expect(guide.nextWake(now: 4) == 4 + t.celebrate)
        guide.update(now: 4 + t.celebrate)
        #expect(guide.shown == "moveTab/asking")
        #expect(guide.progress.done == [.toggle, .newTab])
    }

    @Test func aCelebrationEndsWhenTheUserStartsWorking() {
        var guide = running(TourProgress(done: [.toggle], welcomed: true))
        guide.update(now: 3)
        guide.handle(.tabOpened, now: 4)
        guide.handle(.typed, now: 4.3)
        #expect(guide.note == nil)
        guide.update(now: 4 + t.celebrate)
        #expect(guide.note == nil)
    }

    @Test func toggleNeedsAHideAndAShow() {
        var guide = running()
        guide.update(now: 3)
        guide.handle(.panelHidden, now: 5)
        #expect(guide.note == nil)
        guide.handle(.panelShown, now: 7)
        #expect(guide.progress.done.contains(.toggle))
        #expect(guide.note == nil) // praised once the panel has settled
        guide.update(now: 7 + t.settle)
        #expect(guide.shown == "toggle/done")
        guide.update(now: 7 + t.settle + t.celebrate)
        #expect(guide.shown == "newTab/asking")
    }

    @Test func aLatePraiseIsDropped() {
        var guide = running(TourProgress(done: [.toggle], welcomed: true))
        guide.update(now: 3)
        guide.handle(.typed, now: 4) // aside
        guide.handle(.busy, now: 4.5)
        guide.handle(.tabOpened, now: 5)
        guide.handle(.free, now: 5 + t.celebrateLate + 1)
        #expect(guide.shown != "newTab/done")
    }

    @Test func tasksDoneOutOfOrderAreTickedQuietly() {
        var guide = running()
        guide.update(now: 3)
        guide.handle(.themeChanged, now: 4)
        #expect(guide.shown == "toggle/asking")
        #expect(guide.progress.done == [.theme])
        let themeDot = guide.offered.firstIndex(of: .theme)!
        #expect(guide.note?.dots[themeDot] == .done)
    }

    @Test func eventsAreCountedWhileMutedButNothingShows() {
        var guide = running(TourProgress(muted: true, welcomed: true))
        guide.handle(.tabOpened, now: 1)
        guide.update(now: 10)
        #expect(guide.note == nil)
        #expect(guide.progress.done == [.newTab])
    }

    @Test(arguments: [
        (TourTask.newTab, TourEvent.tabOpened), (.moveTab, .tabMoved), (.split, .split), (.resize, .resized), (.rename, .tabRenamed),
        (.resources, .resourcesPeeked), (.island, .islandClicked), (.settings, .settingsOpened), (.theme, .themeChanged), (.mascot, .mascotChanged),
    ])
    func everyTaskHasItsEvent(task: TourTask, event: TourEvent) {
        #expect(task.isDone(by: event))
        #expect(TourTask.allCases.filter { $0.isDone(by: event) } == [task])
    }

    @Test func theIslandIsLeftOutWithoutAnIsland() {
        let guide = running(context: TourContext(island: .none))
        #expect(!guide.offered.contains(.island))
        #expect(guide.offered.count == TourTask.allCases.count - 1)
    }

    /// The settings are a window of their own (feat/v2-sw-wire): opening them does the settings task and covers nothing
    /// in the panel, so the notes that follow (the theme, the mascot, the farewell) come there as usual, without waiting
    /// for the settings to close. Rewritten from `settingsHideTheNoteExceptForWhatIsDoneThere`, which held the last note
    /// back until the surface in the panel closed.
    @Test func theSettingsWindowLeavesTheNoteInThePanel() {
        var guide = running(TourProgress(done: [.toggle, .newTab, .moveTab, .split, .resize, .rename, .resources, .island], welcomed: true))
        guide.update(now: 3)
        #expect(guide.shown == "settings/asking")
        guide.handle(.settingsOpened, now: 4)
        #expect(guide.shown == "settings/done")
        guide.update(now: 4 + t.celebrate)
        #expect(guide.shown == "theme/asking")
        guide.handle(.themeChanged, now: 7)
        guide.update(now: 7 + t.celebrate)
        #expect(guide.shown == "mascot/asking")
        guide.handle(.mascotChanged, now: 9)
        guide.update(now: 9 + t.celebrate)
        #expect(guide.shown == "farewell/asking") // the settings may still be open: nothing waits for them
    }

    /// The window opened on another section (About from a menu, Shortcuts from a notice) while an earlier task is asked
    /// for: the settings task is ticked quietly and the note stays. Rewritten from `aboutCoversTasksToo` (About was a
    /// surface over the terminal; it is the settings window's last section now).
    @Test func theSettingsWindowCoversNoTask() {
        var guide = running()
        guide.update(now: t.idle)
        #expect(guide.shown == "toggle/asking")
        guide.handle(.settingsOpened, now: t.idle + 1)
        #expect(guide.shown == "toggle/asking")
        #expect(guide.progress.done.contains(.settings))
    }
}

@Suite("Tour: later, never, again")
struct TourCommandTests {
    let t = TourGuide.Timing()

    @Test func laterHidesForHours() {
        var guide = running()
        guide.update(now: 3)
        guide.later(now: 4)
        #expect(guide.note == nil)
        guide.update(now: 4 + t.later - 1)
        #expect(guide.note == nil)
        #expect(guide.nextWake(now: 5) == 4 + t.later)
        guide.update(now: 4 + t.later)
        #expect(guide.note != nil)
        #expect(!guide.progress.muted)
    }

    @Test func laterIsForgottenByTheNextLaunch() {
        var guide = running()
        guide.update(now: 3)
        guide.later(now: 4)
        var next = TourGuide(progress: guide.progress)
        next.start(now: 0)
        next.handle(.panelShown, now: 0)
        next.update(now: t.idle)
        #expect(next.note != nil)
    }

    @Test func neverIsKept() {
        var guide = running()
        guide.update(now: 3)
        guide.never(now: 4)
        #expect(guide.note == nil)
        #expect(guide.progress.muted)
        #expect(guide.needsSave)
        guide.update(now: 1000)
        #expect(guide.note == nil)
    }

    @Test func againFromTheMenuComesAtOnceAndGoesOnFromWhereItWas() {
        var guide = running(TourProgress(done: [.toggle, .newTab], muted: true, welcomed: true))
        guide.handle(.busy, now: 1)
        guide.handle(.typed, now: 1.5)
        guide.restart(now: 2)
        #expect(!guide.progress.muted)
        guide.update(now: 2)
        #expect(guide.shown == "moveTab/asking") // asked for: no waiting for quiet, not even for the command
        guide.handle(.typed, now: 3)
        #expect(guide.note == nil)
    }

    @Test func againFromTheMenuWhileHiddenIsNotAToggle() {
        var guide = running()
        guide.update(now: 3)
        guide.handle(.panelHidden, now: 5) // the user hid the panel
        guide.restart(now: 8) // and the menu brought it back with the tour
        guide.handle(.panelShown, now: 8.3)
        #expect(!guide.progress.done.contains(.toggle))
        guide.update(now: 8.3 + t.settle)
        #expect(guide.shown == "toggle/asking") // asked, not praised for something the user did not do
    }

    @Test func aHideBeforeTheTourStartedIsNotHalfAToggle() {
        // An agent run: the panel came and went before `tour start` / `tour restart`.
        for begin in [{ (g: inout TourGuide, now: Double) in g.start(now: now) }, { (g: inout TourGuide, now: Double) in g.restart(now: now) }] {
            var guide = TourGuide(progress: TourProgress(welcomed: true))
            guide.handle(.panelShown, now: 0)
            guide.handle(.panelHidden, now: 1)
            begin(&guide, 2)
            guide.handle(.panelShown, now: 2.3)
            guide.update(now: 2.3 + t.idle)
            #expect(guide.shown == "toggle/asking")
            #expect(guide.progress.done.isEmpty)
        }
    }

    @Test func aFinishedTourRestartedWhileHiddenStartsWithTheFirstTask() {
        var guide = running(TourProgress(done: Set(TourTask.allCases), welcomed: true, finished: true))
        guide.handle(.panelHidden, now: 5)
        guide.restart(now: 8)
        guide.handle(.panelShown, now: 8.3)
        guide.update(now: 8.3 + t.settle)
        #expect(guide.progress.done.isEmpty)
        #expect(guide.shown == "toggle/asking")
        #expect(guide.note?.greets == true)
    }

    @Test func theUsersOwnToggleAfterARestartStillCounts() {
        var guide = running()
        guide.restart(now: 1)
        guide.update(now: 1)
        guide.handle(.panelHidden, now: 3)
        guide.handle(.panelShown, now: 4)
        #expect(guide.progress.done.contains(.toggle))
    }

    @Test func againAfterTheEndStartsOver() {
        var guide = running(TourProgress(done: Set(TourTask.allCases), welcomed: true, finished: true))
        guide.update(now: 30)
        #expect(guide.note == nil)
        guide.restart(now: 31)
        #expect(guide.progress.done.isEmpty)
        #expect(!guide.progress.finished)
        #expect(guide.shown == "toggle/asking")
    }

    @Test func theLastNoteIsReadThenGone() {
        var guide = running(TourProgress(done: Set(TourTask.allCases), welcomed: true))
        guide.update(now: 3)
        #expect(guide.shown == "farewell/asking")
        #expect(guide.note?.dots.allSatisfy { $0 == .done } == true)
        guide.handle(.typed, now: 3 + t.farewellRead)
        #expect(guide.progress.finished)
        guide.update(now: 100)
        #expect(guide.note == nil)
    }

    @Test func theLastNoteGlimpsedStays() {
        var guide = running(TourProgress(done: Set(TourTask.allCases), welcomed: true))
        guide.update(now: 3)
        guide.handle(.typed, now: 3.5) // too soon to count as read
        #expect(!guide.progress.finished)
        guide.update(now: 3.5 + t.aside)
        #expect(guide.shown == "farewell/asking")
        guide.close(now: 20)
        #expect(guide.progress.finished)
        #expect(guide.note == nil)
    }
}

@Suite("Tour: events and storage")
struct TourStorageTests {
    @Test func eventNamesRoundTrip() {
        for event in TourEvent.all { #expect(TourEvent(name: event.name) == event) }
        #expect(TourEvent(name: "TABOPENED") == .tabOpened)
        #expect(TourEvent(name: "nope") == nil)
    }

    @MainActor @Test func storeKeepsProgress() throws {
        let suite = "tour-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = TourStore(defaults: defaults)
        #expect(store.load() == TourProgress())
        let progress = TourProgress(done: [.split, .toggle], muted: true, welcomed: true, finished: false)
        store.save(progress)
        #expect(TourStore(defaults: defaults).load() == progress)
        #expect(defaults.stringArray(forKey: TourStore.Key.done) == ["toggle", "split"]) // in the tour's order
        defaults.set(["toggle", "somethingNew"], forKey: TourStore.Key.done)
        #expect(store.load().done == [.toggle])
    }

    @MainActor @Test func agentRunsKeepItInMemory() {
        let store = TourStore(defaults: nil)
        store.save(TourProgress(done: [.theme]))
        #expect(store.load().done == [.theme])
    }
}

@Suite("Tour: splits and resizes")
struct TourLayoutTests {
    let half = ["a": CGRect(x: 0, y: 0, width: 0.5, height: 1), "b": CGRect(x: 0.5, y: 0, width: 0.5, height: 1)]

    @Test func aNewPaneIsASplit() {
        var watch = TourLayoutWatch()
        #expect(watch.see(tab: "t1", tiles: ["a": CGRect(x: 0, y: 0, width: 1, height: 1)]) == nil)
        #expect(watch.see(tab: "t1", tiles: half) == .split)
        #expect(watch.see(tab: "t1", tiles: half) == nil)
    }

    @Test func aTabFirstSeenSplitWasSplit() {
        var watch = TourLayoutWatch()
        #expect(watch.see(tab: "t2", tiles: half) == .split)
    }

    @Test func movedTilesAreAResize() {
        var watch = TourLayoutWatch()
        _ = watch.see(tab: "t1", tiles: half)
        let wider = ["a": CGRect(x: 0, y: 0, width: 0.62, height: 1), "b": CGRect(x: 0.62, y: 0, width: 0.38, height: 1)]
        #expect(watch.see(tab: "t1", tiles: wider) == .resized)
        // Focus moved by a click: the same tiles, nothing to say.
        #expect(watch.see(tab: "t1", tiles: wider) == nil)
    }

    /// The agents dashboard (feat/v2-agents) is a pane of the tree but no shell: opening it, closing it or moving it to
    /// another tab is neither a split nor a resize; the divider beside it is a resize; a shell added beside it is a split.
    @Test func theDashboardAsideIsNoSplit() {
        var watch = TourLayoutWatch()
        let whole = ["a": CGRect(x: 0, y: 0, width: 1, height: 1)]
        #expect(watch.see(tab: "t1", tiles: whole) == nil)
        // Opened: the shell gives it the right part of the tab.
        #expect(watch.see(tab: "t1", tiles: ["a": CGRect(x: 0, y: 0, width: 0.7, height: 1)], aside: ["agents": CGRect(x: 0.7, y: 0, width: 0.3, height: 1)]) == nil)
        // Its divider dragged.
        #expect(watch.see(tab: "t1", tiles: ["a": CGRect(x: 0, y: 0, width: 0.6, height: 1)], aside: ["agents": CGRect(x: 0.6, y: 0, width: 0.4, height: 1)]) == .resized)
        // A second shell beside it.
        let two = ["a": CGRect(x: 0, y: 0, width: 0.3, height: 1), "b": CGRect(x: 0.3, y: 0, width: 0.3, height: 1)]
        #expect(watch.see(tab: "t1", tiles: two, aside: ["agents": CGRect(x: 0.6, y: 0, width: 0.4, height: 1)]) == .split)
        // Closed: the shells take its room back, in the same shares.
        #expect(watch.see(tab: "t1", tiles: half) == nil)
        // Opened in a tab seen for the first time, with one shell.
        #expect(watch.see(tab: "t2", tiles: ["c": CGRect(x: 0, y: 0, width: 0.7, height: 1)], aside: ["agents": CGRect(x: 0.7, y: 0, width: 0.3, height: 1)]) == nil)
    }

    @Test func aClosedPaneIsNeither() {
        var watch = TourLayoutWatch()
        _ = watch.see(tab: "t1", tiles: half)
        #expect(watch.see(tab: "t1", tiles: ["a": CGRect(x: 0, y: 0, width: 1, height: 1)]) == nil)
        watch.forget(tab: "t1")
        #expect(watch.see(tab: "t1", tiles: ["a": CGRect(x: 0, y: 0, width: 1, height: 1)]) == nil)
    }
}

@Suite("Tour: one after another")
struct TourChainTests {
    let t = TourGuide.Timing()

    @Test func theNextTaskDoneDuringAPraiseIsPraisedInItsPlace() {
        var guide = running(TourProgress(done: [.toggle, .newTab, .moveTab, .split, .resize, .rename, .resources], welcomed: true))
        guide.update(now: 3)
        #expect(guide.shown == "island/asking")
        guide.handle(.islandClicked, now: 4)
        #expect(guide.shown == "island/done")
        guide.handle(.settingsOpened, now: 4.5)
        #expect(guide.shown == "settings/done")
        guide.update(now: 4.5 + t.celebrate)
        #expect(guide.shown == "theme/asking")
        guide.update(now: 30)
        #expect(guide.shown == "theme/asking") // no old praise turns up later
    }

    @Test func aPraiseThatMissedItsMomentIsNotGivenAfterTheNextQuestion() {
        var guide = running(TourProgress(done: [.toggle], welcomed: true))
        guide.update(now: 3)
        guide.handle(.typed, now: 3.5)
        guide.handle(.tabOpened, now: 3.6) // praise pending, but the user keeps typing
        for i in 1 ... 10 { guide.handle(.typed, now: 3.6 + Double(i)) }
        guide.update(now: 40)
        #expect(guide.shown == "moveTab/asking")
        guide.update(now: 41)
        #expect(guide.shown == "moveTab/asking")
    }
}
