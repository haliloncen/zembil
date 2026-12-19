import Foundation
import LocaleKit
import Sparkle
import Testing
@testable import UpdateKit

private let zero3 = UpdateItem(version: "0.3", build: "202612181430")
/// The same update with its release page (the release channel's appcast always has one; dev-publish.sh writes one too).
private let zero3Notes = UpdateItem(version: "0.3", build: "202612181430", notesPage: URL(string: "https://github.com/haliloncen/zembil/releases/tag/v0.3"))

@Suite("Updates: gentle reminders go to the island")
struct UpdateRouterTests {
    /// A scheduled check never brings Sparkle's window by itself.
    @Test func scheduledFindsAreNotShownInSparklesWindow() {
        #expect(UpdateRouter.windowShowsScheduledUpdates == false)
    }

    @Test func aScheduledFindBecomesTheIslandsNotice() {
        var router = UpdateRouter()
        router.willShow(zero3, handledByWindow: false, installing: false)
        #expect(router.notice == UpdateNotice(.available, zero3))
        router.settled()
        #expect(router.notice == nil)
    }

    /// A check the user asked for is Sparkle's window's: the island says nothing.
    @Test func aCheckTheUserAskedForStaysInTheWindow() {
        var router = UpdateRouter()
        router.willShow(zero3, handledByWindow: true, installing: false)
        #expect(router.notice == nil)
    }

    @Test func aDownloadedUpdateWaitsForTheQuitAndStays() {
        var router = UpdateRouter()
        router.readyOnQuit(zero3)
        #expect(router.notice == UpdateNotice(.readyOnQuit, zero3))
        // Looking at the window or the end of the session do not make it less true.
        router.settled()
        router.willShow(zero3, handledByWindow: false, installing: true)
        #expect(router.notice == UpdateNotice(.readyOnQuit, zero3))
        var other = UpdateRouter()
        other.willShow(zero3, handledByWindow: false, installing: true)
        #expect(other.notice?.kind == .readyOnQuit)
    }

    /// Downloaded but not yet handed to Sparkle's installer: a quit does not install it, so the notice does not say so.
    @Test func aDownloadedUpdateThatIsNotInstallingIsOnlyAvailable() {
        var router = UpdateRouter()
        router.willShow(zero3, handledByWindow: false, installing: false)
        #expect(router.notice == UpdateNotice(.available, zero3))
    }

    /// Sparkle calls these by their Objective-C names; a Swift name that only nearly matches would be silently ignored.
    @Test func sparkleFindsEveryDelegateMethod() {
        let selectors = [
            "feedURLStringForUpdater:", "updater:mayPerformUpdateCheck:error:", "updater:willDownloadUpdate:withRequest:",
            "updaterShouldPromptForPermissionToCheckForUpdates:", "updater:didFindValidUpdate:", "updaterDidNotFindUpdate:",
            "updater:willInstallUpdateOnQuit:immediateInstallationBlock:", "updater:didAbortWithError:",
            "updater:didFinishUpdateCycleForUpdateCheck:error:", "updaterWillRelaunchApplication:",
            "supportsGentleScheduledUpdateReminders", "standardUserDriverShouldHandleShowingScheduledUpdate:andInImmediateFocus:",
            "standardUserDriverWillHandleShowingUpdate:forUpdate:state:", "standardUserDriverDidReceiveUserAttentionForUpdate:",
            "standardUserDriverWillFinishUpdateSession",
        ]
        for name in selectors {
            #expect(SparkleUpdater.instancesRespond(to: NSSelectorFromString(name)), "\(name)")
        }
    }
}

/// The island and its pills, Restart Now and its question, with a fake updater.
@MainActor
private final class Rig {
    let updater = FakeUpdater()
    let coordinator: UpdateCoordinator
    var island: [String] = []
    var asked: [Int] = []
    var answer = true
    var running = 0

    init() {
        coordinator = UpdateCoordinator(updater: updater)
        coordinator.showNotice = { [unowned self] words in island.append("show \(words.headline) | \(words.line) | \(words.actions.map(\.title).joined(separator: ", "))") }
        coordinator.clearNotice = { [unowned self] in island.append("clear") }
        coordinator.runningCommands = { [unowned self] in running }
        coordinator.confirmRestart = { [unowned self] count in
            asked.append(count)
            return answer
        }
    }
}

@Suite("Updates: the island's notice and Restart Now", .serialized)
@MainActor
struct UpdateCoordinatorTests {
    @Test func aReadyUpdateIsACalmNoticeWithTwoPills() {
        LanguageScope.$code.withValue("en") {
            let rig = Rig()
            rig.updater.announce(UpdateNotice(.readyOnQuit, zero3Notes))
            #expect(rig.island == ["show Zembil 0.3 is ready | It installs when you quit. | Restart Now, Release Notes"])
            // The same notice again (a state refresh) is not shown twice.
            rig.updater.setAutomatic(true)
            #expect(rig.island.count == 1)
        }
    }

    @Test func theNoticeInTurkish() {
        LanguageScope.$code.withValue("tr") {
            let words = UpdateIslandWords(UpdateNotice(.readyOnQuit, zero3Notes))
            #expect(words.headline == "Zembil 0.3 hazır")
            #expect(words.line == "Zembil’den çıkınca kurulur.")
            #expect(words.actions.map(\.title) == ["Yeniden Başlat", "Sürüm Notları"])
            let available = UpdateIslandWords(UpdateNotice(.available, zero3))
            #expect(available.headline == "Zembil 0.3 çıktı")
            #expect(available.actions.map(\.id) == [.view, .later])
            #expect(UpdateIslandWords(UpdateNotice(.readyOnQuit, zero3), channel: .development, newerFollows: true).line == "Ardından daha yenisi gelecek.")
        }
    }

    /// No notes page: a Release Notes pill would do nothing (Sparkle's window cannot open while the update waits), so the
    /// second pill is Later.
    @Test func withoutANotesPageTheSecondPillIsLater() {
        LanguageScope.$code.withValue("en") {
            let words = UpdateIslandWords(UpdateNotice(.readyOnQuit, zero3), channel: .development)
            #expect(words.actions.map(\.id) == [.restart, .later])
            #expect(words.actions.map(\.title) == ["Restart Now", "Later"])
            let file = UpdateItem(version: "0.2", build: "202612181430", notesPage: URL(fileURLWithPath: "/tmp/notes-202612181430.html"))
            #expect(UpdateIslandWords(UpdateNotice(.readyOnQuit, file), channel: .development).actions.map(\.id) == [.restart, .notes])
        }
    }

    /// The island caps the headline at 48 characters and the line under it at 32 (`StatusText`): every language fits.
    @Test func everyLanguageFitsTheIsland() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for kind in [UpdateNotice.Kind.readyOnQuit, .available] {
                    for newer in [false, true] {
                        for item in [UpdateItem(version: "10.12", build: "202612181430"), zero3Notes] {
                            let words = UpdateIslandWords(UpdateNotice(kind, item), newerFollows: newer)
                            #expect(words.headline.count <= 40, "\(code): \(words.headline)")
                            #expect(words.line.count <= 32, "\(code): \(words.line)")
                            #expect(words.actions.allSatisfy { $0.title.count <= 24 }, "\(code): \(words.actions.map(\.title))")
                        }
                    }
                }
            }
        }
    }

    @Test func restartNowWithoutRunningCommandsInstallsAtOnce() {
        let rig = Rig()
        rig.updater.session(true, canInstallNow: true)
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        rig.coordinator.perform(.restart)
        #expect(rig.asked.isEmpty)
        #expect(rig.updater.calls.last == "installNow")
        #expect(rig.coordinator.relaunchConfirmed)
    }

    /// A relaunch ends the shells: with commands running Zembil asks first, and "Cancel" leaves everything as it was.
    @Test func restartNowAsksWhenCommandsRun() {
        let rig = Rig()
        rig.updater.session(true, canInstallNow: true)
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        rig.running = 2
        rig.answer = false
        rig.coordinator.perform(.restart)
        #expect(rig.asked == [2])
        #expect(!rig.updater.calls.contains("installNow"))
        #expect(!rig.coordinator.relaunchConfirmed)

        rig.answer = true
        rig.coordinator.restartNow()
        #expect(rig.asked == [2, 2])
        #expect(rig.updater.calls.last == "installNow")
        // The quit that follows does not ask a second time.
        #expect(rig.coordinator.relaunchConfirmed)
        rig.coordinator.quitCancelled()
        #expect(!rig.coordinator.relaunchConfirmed)
        // A confirmation does not outlive a minute.
        rig.coordinator.restartNow()
        #expect(rig.coordinator.relaunchConfirmed)
        let later = Date().addingTimeInterval(61)
        rig.coordinator.now = { later }
        #expect(!rig.coordinator.relaunchConfirmed)
    }

    /// The quit question after Restart Now: skipped only for the installer's own quit, and asked again once a quit was
    /// cancelled on the way (unsaved edits in the card) or when no installer was started at all.
    @Test func theQuitAsksAgainAfterACancelledQuit() {
        let rig = Rig()
        rig.running = 1
        #expect(rig.coordinator.quitAsks(running: 1))
        #expect(!rig.coordinator.quitAsks(running: 0))
        rig.updater.session(true, canInstallNow: true)
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        rig.coordinator.restartNow()
        #expect(rig.asked == [1])
        // The installer's quit: not asked a second time.
        #expect(!rig.coordinator.quitAsks(running: 1))
        // The card's note was cancelled: the quit did not happen, the next one asks.
        rig.coordinator.quitCancelled()
        #expect(rig.coordinator.quitAsks(running: 1))
    }

    /// The immediate-installation block did not start anything: no quit is waved through.
    @Test func aRestartThatStartedNothingLeavesTheQuitQuestion() {
        let rig = Rig()
        rig.updater.session(true, canInstallNow: true)
        rig.updater.installStarts = false
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        rig.coordinator.restartNow()
        #expect(rig.updater.calls.last == "installNow")
        #expect(!rig.coordinator.relaunchConfirmed)
        #expect(rig.coordinator.quitAsks(running: 1))
    }

    /// An update Sparkle's scheduled session holds (no immediate-installation block): Restart Now brings Sparkle's window,
    /// whose Install button decides; nothing is asked here, and the quit that follows asks as any quit does.
    @Test func restartNowWithoutTheBlockOpensSparklesWindow() {
        let rig = Rig()
        rig.running = 2
        rig.updater.session(true, canInstallNow: false)
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        rig.coordinator.perform(.restart)
        #expect(rig.asked.isEmpty)
        #expect(rig.updater.calls == ["check"])
        #expect(rig.island.last == "clear")
        #expect(!rig.coordinator.relaunchConfirmed)
        #expect(rig.coordinator.quitAsks(running: 2))
    }

    /// The development copy looks in the background when Sparkle is free: at once, or when the open session ends; one owed
    /// check however many asked for it.
    @Test func anOwedCheckWaitsForSparklesSession() {
        let rig = Rig()
        rig.coordinator.checkWhenFree("start")
        #expect(rig.updater.calls == ["checkInBackground"])
        #expect(!rig.coordinator.owesCheck)

        rig.updater.session(true)
        rig.coordinator.checkWhenFree("dev-publish")
        rig.coordinator.checkWhenFree("dev-publish")
        #expect(rig.updater.calls == ["checkInBackground"])
        #expect(rig.coordinator.owesCheck)
        rig.updater.session(false)
        #expect(rig.updater.calls == ["checkInBackground", "checkInBackground"])
        #expect(!rig.coordinator.owesCheck)
        // Nothing owed: a later change of state checks nothing.
        rig.updater.session(true)
        rig.updater.session(false)
        #expect(rig.updater.calls.count == 2)
    }

    /// dev-publish while a downloaded build waits for the quit: Sparkle cannot look (its session stays open until the quit),
    /// so the island says it again, with the newer build coming after the restart; nothing is checked now.
    @Test func aPingWhileABuildWaitsSaysTheNewerOneComesAfterTheRestart() {
        LanguageScope.$code.withValue("en") {
            let rig = Rig()
            rig.updater.session(true, canInstallNow: true)
            rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
            #expect(rig.island.count == 1)
            rig.coordinator.devPublished()
            #expect(rig.island.count == 2)
            #expect(rig.island.last == "show Zembil 0.3 is ready | A newer build comes after it. | Restart Now, Later")
            #expect(!rig.updater.calls.contains("checkInBackground"))
            #expect(rig.coordinator.owesCheck)
            #expect(rig.coordinator.newerFollows)
            // Another notice (after the restart, the newer build) is told plainly again.
            rig.updater.announce(UpdateNotice(.readyOnQuit, UpdateItem(version: "0.3", build: "202612181500")))
            #expect(!rig.coordinator.newerFollows)
            #expect(rig.island.last?.contains("It installs when you quit.") == true)
        }
    }

    /// A ping without a waiting build simply checks.
    @Test func aPingWithNothingWaitingChecks() {
        let rig = Rig()
        rig.coordinator.devPublished()
        #expect(rig.updater.calls == ["checkInBackground"])
        #expect(rig.island.isEmpty)
        #expect(!rig.coordinator.newerFollows)
    }

    /// The disabled updater owes nothing and checks nothing.
    @Test func theDisabledUpdaterIsNeverAskedToCheck() {
        let coordinator = UpdateCoordinator(updater: DisabledUpdater(reason: "agent run"))
        coordinator.checkWhenFree("start")
        coordinator.devPublished()
        #expect(!coordinator.owesCheck)
    }

    /// Development builds share a version: the notice names the build too.
    @Test func theDevelopmentChannelNamesTheBuild() {
        LanguageScope.$code.withValue("en") {
            #expect(UpdateIslandWords(UpdateNotice(.readyOnQuit, zero3), channel: .development).headline == "Zembil 0.3 (202612181430) is ready")
            #expect(UpdateIslandWords(UpdateNotice(.readyOnQuit, zero3), channel: .release).headline == "Zembil 0.3 is ready")
        }
    }

    @Test func thePills() {
        let rig = Rig()
        rig.updater.announce(UpdateNotice(.available, zero3))
        rig.coordinator.perform(.notes)
        rig.coordinator.perform(.view)
        #expect(rig.updater.calls == ["notes", "check"])
        #expect(rig.island.last == "clear")
        rig.coordinator.perform(.later)
        #expect(rig.updater.calls == ["notes", "check"])
    }

    /// While the panel is open the island is hidden: the notice waits and comes when it closes.
    @Test func aNoticeWaitsForThePanelToClose() {
        let rig = Rig()
        rig.coordinator.isPanelOpen = true
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        #expect(rig.island.isEmpty)
        rig.coordinator.isPanelOpen = false
        #expect(rig.island.count == 1)
        #expect(rig.coordinator.shown == UpdateNotice(.readyOnQuit, zero3))
    }

    @Test func theNoticeLeavesTheIslandAfterAWhile() async throws {
        let rig = Rig()
        rig.coordinator.islandSeconds = 0.05
        rig.updater.announce(UpdateNotice(.readyOnQuit, zero3))
        try await Task.sleep(for: .milliseconds(300))
        #expect(rig.island.last == "clear")
        // It is still the updater's state, for the menu and About.
        #expect(rig.coordinator.state.notice == UpdateNotice(.readyOnQuit, zero3))
    }

    @Test func aGoneNoticeIsCleared() {
        let rig = Rig()
        rig.updater.announce(UpdateNotice(.available, zero3))
        rig.updater.announce(nil)
        #expect(rig.island.last == "clear")
        #expect(rig.coordinator.shown == nil)
    }
}
