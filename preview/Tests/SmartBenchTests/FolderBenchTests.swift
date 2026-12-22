// ⌘-click on a folder on the bench (2026-12-18), in both modes of the setting. These scenarios are not in the baseline
// (it is never recorded again): today's view runs live beside the smart view, the same script with ⌥⌘-click added, and
// the program must get the same bytes from both except the ⌘ gestures on a verified target and, in Finder mode only,
// ⌥⌘-click on a folder (the card's way in). In card mode ⌥⌘-click is today's to the byte.
import AppKit
import Foundation
import GhosttyTerminalFixed
import SmartBench
import SmartKit
import Testing
import TestWaits

@Suite("Harm-free bench: ⌘-click on a folder", .serialized)
@MainActor
struct FolderBenchTests {
    /// Verified with ⌘: the folders and the file; the plain words stay unmarked.
    static let targets: Set<String> = ["folder", "nested", "file"]
    static let folders: Set<String> = ["folder", "nested"]

    /// Today's view once per scenario (a live run takes seconds); the suite is serialized.
    static var todays: [String: BenchRun] = [:]

    func run(_ name: String) throws -> (scenario: BenchScenario, today: BenchRun, workspace: String) {
        let scenario = try #require(BenchScenario.folders.first { $0.name == name })
        let workspace = try BenchWorkspace.make()
        let today = try Self.todays[name] ?? Bench.run(scenario, variant: "today", workspace: workspace)
        Self.todays[name] = today
        #expect(today.steps.contains { $0.name == "folder.cmd-option-click" })
        #expect(!today.steps.contains { $0.name.hasSuffix(".missing") }, "every point is on screen")
        return (scenario, today, workspace)
    }

    func actions(_ run: BenchRun, _ step: String) -> [String] { run.steps.first { $0.name == step }?.actions ?? [] }
    /// The card shown, or switched to while it is open.
    func cards(_ actions: [String]) -> [String] { actions.filter { $0.hasPrefix("shown ") || $0.hasPrefix("switched ") } }

    @Test(arguments: BenchScenario.folders.filter(\.available).map(\.name))
    func inFinderModeAFolderOpensInFinder(_ name: String) throws {
        let (scenario, today, workspace) = try run(name)
        let on = try Bench.runSmart(scenario, enabled: true, workspace: workspace, folders: .finder)
        let optionClicks = Set(Self.folders.map { "\($0).cmd-option-click" })
        #expect(Bench.smartDifferences(today, on, targets: Self.targets, alsoTaken: optionClicks) == [])

        #expect(actions(on, "folder.cmd-click") == ["marked çalışma", "cursor hand", "finder $WS/çalışma"])
        #expect(actions(on, "nested.cmd-click").contains("finder $WS/src/bilesenler"))
        for folder in Self.folders {
            // Once, also as a double click; never the card; ⌥⌘ shows the card instead, without keys.
            let finder = { (step: String) in self.actions(on, step).filter { $0.hasPrefix("finder ") } }
            #expect(finder("\(folder).cmd-click").count == 1)
            #expect(finder("\(folder).cmd-double-click").count == 1)
            #expect(cards(actions(on, "\(folder).cmd-click")).isEmpty)
            let card = actions(on, "\(folder).cmd-option-click")
            #expect(cards(card).count == 1, "\(folder): \(card)")
            #expect(!card.contains { $0.hasPrefix("finder ") })
            // ⌘-right-click keeps both: Quick Look and Finder.
            #expect(actions(on, "\(folder).cmd-right-click").contains("menu preview,open-finder,copy-path"))
        }
        #expect(actions(on, "folder.cmd-option-click").contains("shown çalışma keys=false"))
        // A file is not a folder: the card (open already, so it switches), and ⌥⌘-click is today's.
        #expect(actions(on, "file.cmd-click").contains("switched src/a.swift"))
        #expect(actions(on, "file.cmd-option-click").isEmpty)
        #expect(actions(on, "text.cmd-option-click").isEmpty)
    }

    @Test(arguments: BenchScenario.folders.filter(\.available).map(\.name))
    func inCardModeItIsTheCardAsBefore(_ name: String) throws {
        let (scenario, today, workspace) = try run(name)
        let on = try Bench.runSmart(scenario, enabled: true, workspace: workspace, folders: .card)
        // No ⌥⌘ step is taken: it reaches the program exactly as in today's view.
        #expect(Bench.smartDifferences(today, on, targets: Self.targets) == [])
        #expect(actions(on, "folder.cmd-click").contains("shown çalışma keys=false"))
        for folder in Self.folders {
            #expect(!actions(on, "\(folder).cmd-click").contains { $0.hasPrefix("finder ") })
            #expect(actions(on, "\(folder).cmd-option-click").isEmpty)
        }
    }

    /// The feature switched off, Finder mode still set: ⌥⌘-click on a folder is the program's, whole. The baseline's script
    /// has no ⌥⌘ step. The same click with the feature on is the card's first, so the folder is under the pointer.
    @Test func switchedOffOptionCommandClickIsThePrograms() throws {
        let host = try BenchHost(columns: 60, rows: 10, makeView: { SmartTerminalView(frame: $0) })
        defer { host.close() }
        // A program with the mouse, as `less --mouse`.
        host.feed(Data("\u{1b}[?1000h\u{1b}[?1006hFolder: çalışma/ holds the notes.".utf8))
        let rig = BenchRig(host: host, program: .other("less"), workspace: try BenchWorkspace.make(), enabled: true, folders: .finder)
        let folder = host.center(try #require(host.find("çalışma/", offset: 3)))
        func click() throws {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = try #require(NSEvent.mouseEvent(with: type, location: host.view.convert(folder, to: nil), modifierFlags: [.command, .option],
                                                            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: host.window.windowNumber,
                                                            context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1))
                if type == .leftMouseDown { host.view.mouseDown(with: event) } else { host.view.mouseUp(with: event) }
            }
        }
        try click()
        #expect(rig.take().contains("shown çalışma keys=false"))
        rig.view.isSmartEnabled = false
        try click()
        #expect(rig.take() == [])
        // One press and one release: nothing of the first click is before them.
        var bytes: [UInt8] = []
        runLoopUntil {
            bytes += host.toProgram.take()
            return bytes.last == UInt8(ascii: "m")
        }
        let written = BenchDriver.escaped(bytes)
        #expect(written.wholeMatch(of: /ESC\[<\d+;\d+;\d+MESC\[<\d+;\d+;\d+m/) != nil, "\(written)")
    }
}
