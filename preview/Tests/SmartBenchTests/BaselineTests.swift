// Step 0 of the smart paths plan: today's Zembil, recorded. Every later step is compared with this file.
import AppKit
import Foundation
import SmartBench
import Testing

enum Baseline {
    /// Recorded with today's `AppTerminalView` before any smart code existed (`smart-bench record`).
    static let runs: [BenchRun] = {
        guard let url = Bundle.module.url(forResource: "baseline", withExtension: "json", subdirectory: "Baseline"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([BenchRun].self, from: data)) ?? []
    }()

    static func run(_ name: String) -> BenchRun? { runs.first { $0.scenario == name } }

    /// The installed htop's `--version` line, for the messages of the tests that run it. Only the bench's htop settings
    /// and its baseline run are tied to one version (`BenchWorkspace.htopVersion`); after an upgrade a difference here
    /// points at that, not at the view.
    static func htopNote() -> String {
        let process = Process()
        process.executableURL = URL(filePath: "/opt/homebrew/bin/htop")
        process.arguments = ["--version"]
        process.environment = ["PATH": "/usr/bin:/bin", "HTOPRC": "/dev/null"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return "htop --version did not run" }
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let installed = String(decoding: output, as: UTF8.self).split(separator: "\n").first.map(String.init) ?? "?"
        guard installed != "htop \(BenchWorkspace.htopVersion)" else { return installed }
        return "\(installed), but the bench's settings and baseline are htop \(BenchWorkspace.htopVersion)'s: if htop now "
            + "draws otherwise, record only htop again (smart-bench record FILE htop) and set BenchWorkspace.htopVersion"
    }
}

@Suite("Harm-free bench: today's view", .serialized)
@MainActor
struct TodayTests {
    @Test func theBaselineCoversEveryScenario() {
        #expect(Set(Baseline.runs.map(\.scenario)) == Set(BenchScenario.all.filter(\.available).map(\.name)))
        // Claude fullscreen has the mouse; classic leaves it to the terminal.
        #expect(Baseline.run("claude-fullscreen")?.mouseCaptured == true)
        #expect(Baseline.run("claude-classic")?.mouseCaptured == false)
    }

    @Test(arguments: BenchScenario.all.filter(\.available).map(\.name))
    func todayStillMatchesTheBaseline(_ name: String) throws {
        let scenario = try #require(BenchScenario.all.first { $0.name == name })
        let base = try #require(Baseline.run(name))
        let run = try Bench.run(scenario, variant: "today", workspace: BenchWorkspace.make())
        #expect(Bench.differences(base, run) == [], "\(name == "htop" ? Baseline.htopNote() : "")")
    }

    /// htop's screen has nothing that follows the Mac (`BenchWorkspace.htopSettings`): its header and launchd where the
    /// recording clicked them, the function bar, and nothing else; no meters, no other process. Before 2026-12-18 its
    /// columns moved with the largest thread id on the Mac, and the clicks with them.
    @Test(.enabled(if: BenchScenario.all.contains { $0.name == "htop" && $0.available }))
    func htopShowsNothingLive() throws {
        let scenario = try #require(BenchScenario.all.first { $0.name == "htop" })
        let workspace = try BenchWorkspace.make()
        var screen: [String] = []
        var cells: [String] = []
        _ = try Bench.run(scenario, variant: "today", workspace: workspace, prepare: { host, _ in
            screen = host.screen().map { $0.replacing(#/ +$/#, with: "") }
            cells = scenario.points.compactMap { host.find($0.needle).map { "\($0.column),\($0.row)" } }
        })
        let version = Baseline.htopNote()
        #expect(cells == ["6,2", "6,1"], "launchd, Command: column,row; \(version)")
        let shown = screen.indices.filter { !screen[$0].isEmpty }
        #expect(shown == [1, 2, screen.count - 1], "\(screen); \(version)")
        #expect(screen.last?.hasPrefix("F1Help") == true, "\(version)")
        // Never written back, though the script's click on the header sorted by Command. The bench hangs htop up (SIGHUP),
        // and a hung-up htop writes nothing anyway; read-only is what holds when it quits with q or F10, which writes.
        let htoprc = workspace + "/home/htoprc"
        #expect(try String(contentsOfFile: htoprc, encoding: .utf8) == BenchWorkspace.htopSettings)
        #expect(try FileManager.default.attributesOfItem(atPath: htoprc)[.posixPermissions] as? Int == 0o444)
    }
}
