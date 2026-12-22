// Steps 1 to 4 on the bench: the smart view switched off is today's view to the byte; switched on, it differs only
// where the plan says, and there it takes the whole gesture.
import AppKit
import Foundation
import SmartBench
import SmartKit
import Testing

enum Expected {
    /// Points where ⌘ must find a verified target. Everything else must stay unmarked.
    static let targets: [String: Set<String>] = [
        "claude-fullscreen": ["target", "bare"],
        "claude-fullscreen-pane": ["target"],
        "claude-classic": ["target", "link", "bare"],
        "vim": ["target", "link"],
        "less": ["target", "link"],
        "htop": [],
    ]
}

@Suite("Harm-free bench: the smart view", .serialized)
@MainActor
struct SmartViewTests {
    @Test func theBaselineCoversEveryScenario() {
        #expect(Set(Baseline.runs.map(\.scenario)) == Set(BenchScenario.all.filter(\.available).map(\.name)))
        // Claude fullscreen has the mouse; classic leaves it to the terminal.
        #expect(Baseline.run("claude-fullscreen")?.mouseCaptured == true)
        #expect(Baseline.run("claude-classic")?.mouseCaptured == false)
    }

    @Test(arguments: BenchScenario.all.filter(\.available).map(\.name))
    func switchedOffIsToday(_ name: String) throws {
        let scenario = try #require(BenchScenario.all.first { $0.name == name })
        let base = try #require(Baseline.run(name))
        let off = try Bench.runSmart(scenario, enabled: false, workspace: BenchWorkspace.make())
        #expect(Bench.differences(base, off) == [], "\(name == "htop" ? Baseline.htopNote() : "")")
        let acted = off.steps.filter { !$0.actions.isEmpty }.map(\.name)
        #expect(acted == [])
    }

    @Test(arguments: BenchScenario.all.filter(\.available).map(\.name))
    func switchedOnFollowsTheRule(_ name: String) throws {
        let scenario = try #require(BenchScenario.all.first { $0.name == name })
        let base = try #require(Baseline.run(name))
        let targets = try #require(Expected.targets[name])
        let on = try Bench.runSmart(scenario, enabled: true, workspace: BenchWorkspace.make())
        #expect(Bench.smartDifferences(base, on, targets: targets) == [])

        func actions(_ step: String) -> [String] { on.steps.first { $0.name == step }?.actions ?? [] }
        let marked = Set(on.steps.filter { $0.name.hasSuffix(".cmd-move") && $0.actions.contains { $0.hasPrefix("marked ") } }.map { String($0.name.split(separator: ".")[0]) })
        #expect(marked == targets, "⌘ marks exactly the verified targets")
        for point in scenario.points.map(\.name) {
            // Without ⌘ nothing is marked and nothing happens.
            for plain in ["start", "move", "click", "double-click", "drag", "right-click", "wheel", "leave"] {
                #expect(actions("\(point).\(plain)").isEmpty, "\(point).\(plain)")
            }
            guard targets.contains(point) else {
                #expect(actions("\(point).cmd-click").isEmpty)
                continue
            }
            // ⌘-click opens once, also as a double click.
            func opens(_ step: String) -> [String] {
                actions(step).filter { $0.hasPrefix("shown ") || $0.hasPrefix("switched ") || $0.hasPrefix("web ") }
            }
            #expect(opens("\(point).cmd-click").count == 1, "\(point) click: \(opens("\(point).cmd-click"))")
            #expect(opens("\(point).cmd-double-click").count == 1, "\(point) double click: \(opens("\(point).cmd-double-click"))")
            #expect(actions("\(point).cmd-right-click").contains { $0.hasPrefix("menu ") })
        }
    }

    @Test func whatOpensWhere() throws {
        let workspace = try BenchWorkspace.make()
        let classic = try #require(BenchScenario.all.first { $0.name == "claude-classic" })
        let on = try Bench.runSmart(classic, enabled: true, workspace: workspace)
        func actions(_ step: String) -> [String] { on.steps.first { $0.name == step }?.actions ?? [] }
        // A file goes to the card at its line, without keys; a web link opens in the background.
        #expect(actions("target.cmd-click").contains("shown src/a.swift:2 keys=false"))
        #expect(actions("link.cmd-click").contains("web https://example.com/bir/iki?x=1"))
        // ⌘O hands the file to Visual Studio Code at its line; on a link it stays the program's.
        #expect(actions("target.cmd-o").contains("editor vscode://file$WS/src/a.swift:2"))
        #expect(!actions("link.cmd-o").contains { $0.hasPrefix("editor") })
        #expect(actions("target.cmd-right-click").contains("menu preview,editor,finder,copy-path"))
        #expect(actions("link.cmd-right-click").contains("menu browser,copy-link"))
        // ⌘Y lists what is on screen (the answer can arrive one step later).
        #expect((actions("key.cmd-y") + actions("key.cmd-c")).contains { $0.hasPrefix("listed ") })
    }
}
