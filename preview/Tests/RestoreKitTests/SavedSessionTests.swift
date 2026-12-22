import Foundation
@testable import RestoreKit
import Synchronization
import Testing
import TestWaits

/// The session file: what it holds, how it is read back, and what a damaged, absurd or newer one does.
struct SavedSessionTests {
    static let two = SavedPane.split(.sideBySide, ratio: 0.3, first: .shell(SavedShell(folder: "/tmp/a")),
                                     second: .split(.stacked, ratio: 0.7, first: .shell(SavedShell(folder: "/tmp/b", claude: true, output: "pane-0-1.out")),
                                                    second: .dashboard))

    static func session(_ tabs: [SavedTab], selected: Int = 0) -> SavedSession {
        SavedSession(layout: SavedLayout(tabs: tabs, selected: selected), saved: Date(timeIntervalSince1970: 1_800_000_000), atQuit: true)
    }

    @Test func roundTripKeepsTabsSplitsRatiosAndFocus() throws {
        let session = Self.session([SavedTab(name: "build", layout: Self.two, focus: 1), SavedTab(layout: .shell(SavedShell(folder: "/")))], selected: 1)
        let data = try JSONEncoder().encode(session)
        let back = try JSONDecoder().decode(SavedSession.self, from: data)
        #expect(back == session)
        #expect(back.tabs[0].layout.leaves.count == 3)
        guard case let .split(axis, ratio, _, second) = back.tabs[0].layout, case let .split(inner, innerRatio, _, _) = second else {
            Issue.record("not a split")
            return
        }
        #expect(axis == .sideBySide && ratio == 0.3 && inner == .stacked && innerRatio == 0.7)
        #expect(back.tabs[0].layout.shells.map(\.claude) == [false, true])
    }

    @Test func theFileNamesItselfAndHoldsNoEnvironmentOrCommand() throws {
        let data = try JSONEncoder().encode(Self.session([SavedTab(layout: Self.two)]))
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\"format\":\"zembil-session\""))
        #expect(text.contains("\"version\":1"))
        #expect(!text.contains("PATH") && !text.contains("command") && !text.contains("claude --continue"))
    }

    @Test func aNewerOrForeignFileIsNotRead() throws {
        let newer = #"{"format":"zembil-session","version":2,"saved":0,"tabs":[{"layout":{"kind":"shell","folder":"/"}}]}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SavedSession.self, from: Data(newer.utf8)) }
        let foreign = #"{"format":"other","version":1,"saved":0,"tabs":[]}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SavedSession.self, from: Data(foreign.utf8)) }
        let zero = #"{"format":"zembil-session","version":0,"saved":0,"tabs":[]}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SavedSession.self, from: Data(zero.utf8)) }
        let unknownKind = #"{"format":"zembil-session","version":1,"saved":0,"tabs":[{"layout":{"kind":"browser"}}]}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SavedSession.self, from: Data(unknownKind.utf8)) }
    }

    @Test func endlessNestingIsRefusedWithoutCrashing() {
        var json = #"{"kind":"shell","folder":"/"}"#
        for _ in 0 ..< 400 { json = #"{"kind":"split","axis":"stacked","ratio":0.5,"first":\#(json),"second":{"kind":"shell","folder":"/"}}"# }
        let file = #"{"format":"zembil-session","version":1,"saved":0,"tabs":[{"layout":\#(json)}]}"#
        #expect(throws: (any Error).self) { try JSONDecoder().decode(SavedSession.self, from: Data(file.utf8)) }
    }

    @Test func limitsDropWhatTheAppCannotMake() throws {
        let shell = SavedPane.shell(SavedShell(folder: "/tmp"))
        var big = shell
        for _ in 0 ..< 16 { big = .split(.sideBySide, ratio: 0.5, first: big, second: shell) } // 17 panes
        var tabs = (0 ..< 40).map { SavedTab(name: "t\($0)", layout: shell) }
        tabs[1] = SavedTab(layout: big)
        let capped = try #require(Self.session(tabs, selected: 5).capped())
        #expect(capped.tabs.count == SessionLimits.tabs - 1) // 30 read, the one with 17 panes left out
        #expect(capped.tabs.allSatisfy { $0.layout.count <= SessionLimits.panesPerTab })
        // The chosen tab is still the one that was chosen, one place earlier.
        #expect(capped.selected == 4 && capped.tabs[4].name == "t5")
    }

    @Test func ratiosFoldersNamesAndFocusAreBroughtInside() throws {
        let long = String(repeating: "x", count: 500)
        let pane = SavedPane.split(.stacked, ratio: .nan, first: .shell(SavedShell(folder: "relative/path")),
                                   second: .split(.sideBySide, ratio: 7, first: .shell(SavedShell(folder: "/ok", output: "../../etc/passwd")),
                                                  second: .shell(SavedShell(folder: "/" + String(repeating: "a", count: 2000)))))
        let capped = try #require(Self.session([SavedTab(name: long, layout: pane, focus: 9)], selected: 3).capped())
        let tab = capped.tabs[0]
        #expect(tab.name?.count == SessionLimits.nameCharacters)
        // The relative and the too long folder leave; their sibling takes the split's place.
        #expect(tab.layout == .shell(SavedShell(folder: "/ok", output: nil)))
        #expect(tab.focus == 0 && capped.selected == 0)
        let ratios = try #require(Self.session([SavedTab(layout: .split(.stacked, ratio: -3, first: .shell(SavedShell(folder: "/a")),
                                                                         second: .split(.stacked, ratio: .infinity, first: .shell(SavedShell(folder: "/b")),
                                                                                        second: .shell(SavedShell(folder: "/c")))))]).capped())
        guard case let .split(_, outer, _, second) = ratios.tabs[0].layout, case let .split(_, inner, _, _) = second else {
            Issue.record("not a split")
            return
        }
        #expect(outer == 0.001 && inner == 0.5)
    }

    @Test func thereIsOneDashboard() throws {
        let withDashboard = SavedPane.split(.sideBySide, ratio: 0.5, first: .shell(SavedShell(folder: "/a")), second: .dashboard)
        let capped = try #require(Self.session([SavedTab(layout: withDashboard), SavedTab(layout: withDashboard), SavedTab(layout: .dashboard)]).capped())
        #expect(capped.tabs.count == 2)
        #expect(capped.tabs[0].layout == withDashboard)
        #expect(capped.tabs[1].layout == .shell(SavedShell(folder: "/a")))
        // The dashboard alone is no tab.
        #expect(Self.session([SavedTab(layout: .dashboard), SavedTab(layout: .dashboard)]).capped() == nil)
        #expect(Self.session([SavedTab(layout: .shell(SavedShell(folder: "nowhere")))]).capped() == nil)
    }

    @Test func aFolderThatIsGoneFallsBackToItsNearestParentThenHome() {
        let existing: Set<String> = ["/Users/me", "/Users/me/work"]
        let isFolder: (String) -> Bool = { existing.contains($0) }
        #expect(RestoredFolder.nearest("/Users/me/work", home: "/Users/me", isFolder: isFolder) == "/Users/me/work")
        #expect(RestoredFolder.nearest("/Users/me/work/gone/deeper", home: "/Users/me", isFolder: isFolder) == "/Users/me/work")
        #expect(RestoredFolder.nearest("/Volumes/USB/x", home: "/Users/me", isFolder: isFolder) == "/Users/me")
        #expect(RestoredFolder.nearest("/Users/me/work/../work/./", home: "/Users/me", isFolder: isFolder) == "/Users/me/work")
        let real = FileManager.default.temporaryDirectory.appendingPathComponent("restore-folder-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: real, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: real) }
        // On the disk itself, without the launch's time limit (the next test's).
        let onDisk = RestoredFolder.isFolder
        #expect(RestoredFolder.nearest(real.appendingPathComponent("missing").path, home: "/", isFolder: onDisk) == real.standardizedFileURL.path)
        // "/" itself comes back as "/"; a top-level folder that is gone still gives home.
        #expect(RestoredFolder.nearest("/", home: "/Users/me", isFolder: onDisk) == "/")
        #expect(RestoredFolder.nearest("/gone-\(UUID().uuidString)/x", home: "/Users/me", isFolder: onDisk) == "/Users/me")
    }

    @Test func aVolumeThatDoesNotAnswerGivesHomeAndIsAskedOnce() async {
        // A stat that hangs (a network volume gone away) until the test ends: home all the same, nothing more asked on that
        // volume, and the others still asked.
        let gate = DispatchSemaphore(value: 0), asked = Mutex<[String]>([])
        defer { for _ in 0 ..< 8 { gate.signal() } }
        let checker = RestoredFolder.Checker(timeout: 0.05) { path in
            asked.withLock { $0.append(path) }
            if path.hasPrefix("/Volumes/NAS") { gate.wait() }
            return path == "/Users/me"
        }
        #expect(RestoredFolder.nearest("/Volumes/NAS/project/src", home: "/Users/me", isFolder: checker.callAsFunction) == "/Users/me")
        #expect(checker.silent == ["/Volumes/NAS"])
        #expect(RestoredFolder.nearest("/Volumes/NAS/other", home: "/Users/me", isFolder: checker.callAsFunction) == "/Users/me")
        _ = checker("/Users/me/gone")
        await until { asked.withLock { $0.count } >= 2 }
        let paths = asked.withLock { $0 }
        #expect(Set(paths) == ["/Volumes/NAS/project/src", "/Users/me/gone"], "\(paths)")
    }

    /// The launch's own way to ask: an answer that comes, yes or no, is the one used, and the volume is asked again.
    @Test func aVolumeThatAnswersIsBelieved() {
        let checker = RestoredFolder.Checker(timeout: patience) { $0 == "/Users/me/work" }
        #expect(RestoredFolder.nearest("/Users/me/work/gone", home: "/", isFolder: checker.callAsFunction) == "/Users/me/work")
        #expect(checker.silent.isEmpty)
    }
}
