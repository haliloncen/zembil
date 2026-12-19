// smart-bench compare: today's view from the baseline file against the smart view switched off and on.
import AppKit
import Foundation
import SmartBench

@MainActor func compare(baseline: URL, workspace: String) throws {
    let runs = try JSONDecoder().decode([BenchRun].self, from: Data(contentsOf: baseline))
    var bad = 0
    for scenario in BenchScenario.all where scenario.available {
        guard let base = runs.first(where: { $0.scenario == scenario.name }) else { print("\(scenario.name): not in the baseline"); continue }
        let off = try Bench.runSmart(scenario, enabled: false, workspace: workspace)
        let offDiff = Bench.differences(base, off)
        let on = try Bench.runSmart(scenario, enabled: true, workspace: workspace)
        // Targets: points where the smart view marked something on ⌘.
        let targets = Set(on.steps.filter { $0.name.hasSuffix(".cmd-move") && $0.actions.contains { $0.hasPrefix("marked ") } }.map { String($0.name.split(separator: ".")[0]) })
        let onDiff = Bench.smartDifferences(base, on, targets: targets)
        bad += offDiff.count + onDiff.count
        print("\(scenario.name): off \(offDiff.isEmpty ? "= today" : "\(offDiff.count) differences"), on \(onDiff.isEmpty ? "= rule" : "\(onDiff.count) differences"), targets \(targets.sorted())")
        for line in offDiff + onDiff { print("  " + line) }
        for step in on.steps where !step.actions.isEmpty {
            print(String(format: "  %-28@ %@", step.name as NSString, step.actions.joined(separator: " | ") as NSString))
        }
    }
    print(bad == 0 ? "compare: no harm" : "compare: \(bad) differences")
    if bad > 0 { exit(1) }
}
