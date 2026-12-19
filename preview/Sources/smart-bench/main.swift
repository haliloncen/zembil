// The harm-free bench from the command line, and pictures drawn without a screen. Headless: no window is ever shown.
//   smart-bench screen SCENARIO          the scenario's screen as text
//   smart-bench record FILE [NAME…]      today's view through every scenario, written as the baseline; with names, only
//                                        those scenarios again, the file's other runs kept as they were
//   smart-bench compare FILE             today's view, the smart view off and on, against the baseline
//   smart-bench snap DIR                 marks.png, menu.png, chip-ssh.png, chip-local.png, narrow-*.png
//   smart-bench hints DIR                hints on hover: underline, tip and pointer over a folder, a file, a link (Hints.swift)
//   smart-bench cost                     what one look at rest costs in this build
import AppKit
import Foundation
import SmartBench

setvbuf(stdout, nil, _IOLBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

@MainActor func main() throws {
    let arguments = Array(CommandLine.arguments.dropFirst())
    let workspace = try BenchWorkspace.make()
    switch arguments.first {
    case "screen":
        guard let scenario = BenchScenario.all.first(where: { $0.name == arguments[1] }) else { return print("no such scenario") }
        _ = try Bench.run(scenario, variant: "today", workspace: workspace, prepare: { host, _ in
            if arguments.count > 2, let wait = Double(arguments[2]) { host.pump(wait) }
            print("grid \(host.grid) captured \(host.view.isMouseCaptured)")
            for (i, row) in host.screen().enumerated() { print(String(format: "%2d|", i) + row.replacing(#/ +$/#, with: "")) }
        })
    case "record":
        // With scenario names after the file, only those are recorded again. Every other run in the file stays as it was,
        // in its place, also one whose program is not on this Mac (it is not run, so it is not dropped either).
        let only = Set(arguments.dropFirst(2))
        if let unknown = only.first(where: { name in !BenchScenario.all.contains { $0.name == name && $0.available } }) {
            print("no such scenario: \(unknown)")
            exit(1)
        }
        func record(_ scenario: BenchScenario) throws -> BenchRun {
            let run = try Bench.run(scenario, variant: "today", workspace: workspace)
            print("\(scenario.name): \(run.steps.count) steps, captured \(run.mouseCaptured), \(run.steps.filter { !$0.bytes.isEmpty }.count) with bytes")
            return run
        }
        var runs: [BenchRun] = []
        if only.isEmpty {
            for scenario in BenchScenario.all where scenario.available { try runs.append(record(scenario)) }
        } else {
            let kept = try JSONDecoder().decode([BenchRun].self, from: Data(contentsOf: URL(filePath: arguments[1])))
            // Checked before anything runs: a scenario this Mac has, neither named nor in the file, would stay missing.
            if let missing = BenchScenario.all.first(where: { scenario in
                scenario.available && !only.contains(scenario.name) && !kept.contains { $0.scenario == scenario.name }
            }) {
                print("\(missing.name): not in \(arguments[1]), name it to record it")
                exit(1)
            }
            for old in kept {
                if only.contains(old.scenario), let scenario = BenchScenario.all.first(where: { $0.name == old.scenario }) {
                    try runs.append(record(scenario))
                } else {
                    runs.append(old)
                }
            }
            // Named scenarios the file does not have yet come last, in `all`'s order.
            for scenario in BenchScenario.all where only.contains(scenario.name) && !kept.contains(where: { $0.scenario == scenario.name }) {
                try runs.append(record(scenario))
            }
        }
        try Bench.encode(runs).write(to: URL(filePath: arguments[1]))
        print("written \(arguments[1])")
    case "compare":
        try compare(baseline: URL(filePath: arguments[1]), workspace: workspace)
    case "snap":
        try snap(into: URL(filePath: arguments[1], directoryHint: .isDirectory), workspace: workspace)
    case "hints":
        try hints(into: URL(filePath: arguments[1], directoryHint: .isDirectory), workspace: workspace)
    case "cost":
        try cost(workspace: workspace)
    default:
        print("smart-bench screen|record|compare|snap|hints|cost")
    }
}

try MainActor.assumeIsolated { try main() }
