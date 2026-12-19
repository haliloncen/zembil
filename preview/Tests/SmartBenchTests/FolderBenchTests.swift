// ⌘-click on a folder on the bench (2026-12-18), in both modes of the setting. These scenarios are not in the baseline
// (it is never recorded again): today's view runs live beside the smart view, the same script with ⌥⌘-click added, and
// the program must get the same bytes from both except the ⌘ gestures on a verified target and, in Finder mode only,
// ⌥⌘-click on a folder (the card's way in). In card mode ⌥⌘-click is today's to the byte.
import AppKit
import Foundation
import SmartBench
import SmartKit
import Testing

@Suite("Harm-free bench: ⌘-click on a folder", .serialized)
@MainActor
struct FolderBenchTests {
    /// Verified with ⌘: the folders and the file; the plain words stay unmarked.
    static let targets: Set<String> = ["folder", "nested", "file"]
    static let folders: Set<String> = ["folder", "nested"]

    @Test func theyStayOutOfTheBaseline() {
        let names = Set(BenchScenario.folders.map(\.name))
        #expect(names.isDisjoint(with: Set(BenchScenario.all.map(\.name))))
        #expect(names.isDisjoint(with: Set(Baseline.runs.map(\.scenario))))
        #expect(BenchScenario.all.allSatisfy { !$0.optionClick }, "the baseline's script has no ⌥⌘ step")
    }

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
    func switchedOffIsToday(_ name: String) throws {
        let (scenario, today, workspace) = try run(name)
        let off = try Bench.runSmart(scenario, enabled: false, workspace: workspace, folders: .finder)
        #expect(Bench.differences(today, off) == [])
        #expect(off.steps.filter { !$0.actions.isEmpty }.map(\.name) == [])
    }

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
}
