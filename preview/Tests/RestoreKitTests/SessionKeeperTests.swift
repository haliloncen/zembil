import Foundation
@testable import RestoreKit
import Testing
import TestWaits

/// When the session is written, read and deleted.
@MainActor
struct SessionKeeperTests {
    let folder = SessionStoreTests.Folder()

    static func layout(_ folders: [String], selected: Int = 0) -> SavedLayout {
        SavedLayout(tabs: folders.map { SavedTab(layout: .shell(SavedShell(folder: $0))) }, selected: selected)
    }

    static let split = SavedLayout(tabs: [
        SavedTab(name: "two", layout: .split(.sideBySide, ratio: 0.4, first: .shell(SavedShell(folder: "/a")),
                                             second: .shell(SavedShell(folder: "/b", claude: true))), focus: 1),
        SavedTab(layout: .split(.stacked, ratio: 0.5, first: .shell(SavedShell(folder: "/c")), second: .dashboard)),
    ], selected: 1)

    /// A keeper as the app has it after its launch (`launched`), or before.
    func keeper(on: Bool = true, launched: Bool = true) -> SessionKeeper {
        let keeper = SessionKeeper(store: folder.store, isOn: on, delay: .milliseconds(40))
        keeper.outputTime = .seconds(3600) // a slow machine is no quit that took too long
        keeper.now = { Date(timeIntervalSince1970: 1_800_000_000) }
        if launched { _ = keeper.launch() }
        return keeper
    }

    @Test func changesAreWrittenOnceAfterTheyStop() async {
        let keeper = keeper()
        keeper.changed(Self.layout(["/a"]))
        keeper.changed(Self.layout(["/a", "/b"]))
        keeper.changed(Self.layout(["/a", "/b", "/c"]))
        #expect(keeper.writes == 0 && keeper.isWaiting)
        await until { !keeper.isWaiting }
        #expect(keeper.writes == 1)
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        #expect(saved.layout == Self.layout(["/a", "/b", "/c"]) && !saved.atQuit)
        // The same state again is not written again.
        keeper.changed(Self.layout(["/a", "/b", "/c"]))
        #expect(!keeper.isWaiting)
    }

    @Test func aChangeBackBeforeTheWriteCancelsIt() async {
        let keeper = keeper()
        keeper.changed(Self.layout(["/a"]))
        await until { keeper.writes == 1 }
        keeper.changed(Self.layout(["/a", "/b"]))
        #expect(keeper.isWaiting)
        keeper.changed(Self.layout(["/a"]))
        #expect(!keeper.isWaiting && keeper.writes == 1)
    }

    @Test func theQuitWritesOutputAndTheSessionAndNothingAfterIt() throws {
        let keeper = keeper()
        var asked: [String] = []
        keeper.quit(Self.split) { tab, pane in
            asked.append("\(tab).\(pane)")
            return Data("\u{1B}[31mtab \(tab) pane \(pane)\u{1B}[0m\n".utf8)
        }
        // The tab on screen first; every shell once, the dashboard never.
        #expect(asked == ["1.0", "0.0", "0.1"])
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        #expect(saved.atQuit && saved.selected == 1 && saved.tabs[0].name == "two" && saved.tabs[0].focus == 1)
        let names = saved.tabs.flatMap(\.layout.shells).compactMap(\.output)
        #expect(names.count == 3 && names.allSatisfy { $0.hasPrefix("pane-") && $0.hasSuffix(".out") })
        #expect(names.map { $0.split(separator: "-").suffix(2).joined(separator: "-") } == ["0-0.out", "0-1.out", "1-0.out"])
        #expect(saved.tabs[0].layout.shells.map(\.claude) == [false, true])
        let text = String(decoding: try #require(keeper.takeOutput(names[1])), as: UTF8.self)
        #expect(text == "\u{1B}[0m\u{1B}[31mtab 0 pane 1\u{1B}[0m\u{1B}[0m")
        // Nothing writes over the quit's file.
        keeper.changed(Self.layout(["/elsewhere"]))
        #expect(!keeper.isWaiting)
        keeper.quit(Self.layout(["/again"])) { _, _ in Data("x".utf8) }
        #expect(folder.store.load() == .session(saved))
        #expect(keeper.writes == 1)
    }

    @Test func aPaneWithNothingToShowGetsNoFile() {
        let keeper = keeper()
        keeper.quit(Self.split) { tab, _ in tab == 0 ? Data("   \n".utf8) : nil }
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        #expect(saved.tabs.flatMap(\.layout.shells).allSatisfy { $0.output == nil })
        #expect(folder.store.outputFiles().isEmpty)
    }

    @Test func oldOutputGoesAtTheQuit() throws {
        let keeper = keeper()
        try folder.store.writeOutput(Data("stale".utf8), name: "pane-9-9.out")
        keeper.quit(Self.layout(["/a"])) { _, _ in nil }
        #expect(folder.store.outputFiles().isEmpty)
    }

    @Test func aSessionFileOfAnEarlierQuitNeverNamesALaterQuitsFiles() throws {
        // Restore, then a quit killed after its output files and before its session file: the session file left is the
        // earlier quit's, and the names in it are not the new files' (the same tab and pane get a new name).
        keeper().quit(Self.split) { tab, pane in Data("first \(tab).\(pane)\n".utf8) }
        guard case let .session(first) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        keeper().quit(Self.split) { tab, pane in Data("second \(tab).\(pane)\n".utf8) }
        guard case let .session(second) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        let firstNames = first.tabs.flatMap(\.layout.shells).compactMap(\.output)
        let secondNames = second.tabs.flatMap(\.layout.shells).compactMap(\.output)
        #expect(firstNames.count == 3 && secondNames.count == 3 && Set(firstNames).isDisjoint(with: secondNames))
        try folder.store.save(first)
        let next = keeper(launched: false)
        let session = try #require(next.launch())
        #expect(session.tabs.flatMap(\.layout.shells).compactMap(\.output).allSatisfy { next.takeOutput($0) == nil })
    }

    @Test func theQuitStopsAskingForOutputWhenItsTimeIsUp() {
        let keeper = keeper()
        var asked: [String] = []
        keeper.quit(Self.split) { tab, pane in
            asked.append("\(tab).\(pane)")
            keeper.outputTime = .zero // this pane used it up
            return Data("tab \(tab) pane \(pane)\n".utf8)
        }
        // The tab on screen is asked, nobody after it. The session is written all the same, every tab in it.
        #expect(asked == ["1.0"])
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        #expect(saved.tabs.count == 2 && saved.tabs[0].layout.shells.allSatisfy { $0.output == nil } && saved.tabs[1].layout.shells[0].output != nil)
    }

    @Test func nothingIsWrittenBeforeTheLaunchHasRead() {
        keeper().quit(Self.split) { _, _ in Data("x\n".utf8) }
        let early = keeper(launched: false)
        // The first tab of a launch in progress, and even a quit, leave the last session alone.
        early.changed(Self.layout(["/new"]))
        #expect(!early.isWaiting)
        early.quit(Self.layout(["/new"])) { _, _ in nil }
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("the session went")
            return
        }
        #expect(saved.layout.tabs.count == 2 && early.writes == 0)
    }

    @Test func aQuitWithoutTabsLeavesNothing() {
        keeper().quit(Self.split) { _, _ in Data("x\n".utf8) }
        keeper().quit(SavedLayout(tabs: [], selected: 0)) { _, _ in nil }
        #expect(folder.store.load() == .none && folder.store.outputFiles().isEmpty)
    }

    @Test func offWritesNothingAndTurningOffDeletesEverything() async {
        let off = keeper(on: false)
        off.changed(Self.layout(["/a"]))
        #expect(!off.isWaiting)
        off.quit(Self.split) { _, _ in
            Issue.record("output asked while off")
            return nil
        }
        #expect(folder.store.load() == .none && off.writes == 0)

        let on = keeper()
        on.quit(Self.split) { _, _ in Data("text\n".utf8) }
        #expect(!folder.store.outputFiles().isEmpty)
        let next = keeper()
        next.setOn(false, layout: Self.split)
        #expect(folder.store.load() == .none && folder.store.outputFiles().isEmpty)
        // On again: the tabs are written after the delay.
        next.setOn(true, layout: Self.split)
        await until { next.writes == 1 }
        #expect(next.writes == 1)
    }

    @Test func turningOffCancelsAWaitingWrite() async {
        let keeper = keeper()
        keeper.changed(Self.layout(["/a"]))
        keeper.setOn(false, layout: Self.layout(["/a"]))
        #expect(!keeper.isWaiting)
        try? await Task.sleep(for: .milliseconds(160)) // four times the delay: nothing comes
        #expect(folder.store.load() == .none && keeper.writes == 0)
    }

    @Test func theLaunchBringsBackWhatTheQuitWrote() throws {
        keeper().quit(Self.split) { _, _ in Data("x\n".utf8) }
        let next = keeper(launched: false)
        let session = try #require(next.launch())
        #expect(session.layout.tabs.count == 2 && session.atQuit)
        #expect(next.takeOutput(try #require(session.tabs[1].layout.shells[0].output)) != nil)
        // The tabs as they come back change on the way; that write is dropped when the restore is done.
        next.changed(Self.layout(["/half", "/way"]))
        #expect(next.isWaiting)
        next.finishRestore(session.layout)
        #expect(!next.isWaiting)
        // What was not shown goes too.
        #expect(folder.store.outputFiles().isEmpty)
        // The restored tabs count as written: the same tabs are not written again.
        next.changed(session.layout)
        #expect(!next.isWaiting)
    }

    @Test func theLaunchDeletesUnshownWhenOffOrInvalid() throws {
        keeper().quit(Self.split) { _, _ in Data("x\n".utf8) }
        #expect(keeper(on: false, launched: false).launch() == nil)
        #expect(folder.store.load() == .none && folder.store.outputFiles().isEmpty)

        keeper().quit(Self.split) { _, _ in Data("x\n".utf8) }
        try Data("garbage".utf8).write(to: folder.store.sessionFile)
        #expect(keeper(launched: false).launch() == nil)
        #expect(folder.store.load() == .none && folder.store.outputFiles().isEmpty)

        // Output files without a session (a quit that died between them) go too.
        try folder.store.writeOutput(Data("left".utf8), name: "pane-0-0.out")
        #expect(keeper(launched: false).launch() == nil)
        #expect(folder.store.outputFiles().isEmpty)
    }

    @Test func aRunWithoutAFolderKeepsNothing() {
        let keeper = SessionKeeper(store: nil, isOn: true, delay: .milliseconds(10))
        _ = keeper.launch()
        keeper.changed(Self.split)
        #expect(!keeper.isWaiting)
        keeper.quit(Self.split) { _, _ in
            Issue.record("output asked without a folder")
            return nil
        }
        #expect(keeper.launch() == nil && keeper.writes == 0)
    }

    @Test func theTotalBudgetFavoursTheTabOnScreen() {
        let keeper = keeper()
        let big = Data(String(repeating: String(repeating: "w", count: 1000) + "\n", count: 4000).utf8) // ~4 MB
        let many = SavedLayout(tabs: (0 ..< 12).map { SavedTab(layout: .shell(SavedShell(folder: "/t\($0)"))) }, selected: 11)
        keeper.quit(many) { _, _ in big }
        guard case let .session(saved) = folder.store.load() else {
            Issue.record("nothing written")
            return
        }
        let total = folder.store.outputFiles().reduce(0) { $0 + ((try? Data(contentsOf: $1).count) ?? 0) }
        #expect(total <= SavedOutput.maxTotalBytes)
        // The tab on screen is asked first and keeps its output; the last ones asked find the budget spent.
        #expect(saved.tabs[11].layout.shells[0].output != nil && saved.tabs[0].layout.shells[0].output != nil)
        #expect(saved.tabs[10].layout.shells[0].output == nil)
        #expect(saved.tabs.filter { $0.layout.shells[0].output == nil }.count >= 2)
    }
}
