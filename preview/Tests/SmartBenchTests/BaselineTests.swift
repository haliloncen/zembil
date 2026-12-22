// Step 0 of the smart paths plan: today's Zembil, recorded. Every later step is compared with this file.
import Foundation
import SmartBench

enum Baseline {
    /// Recorded with today's `AppTerminalView` before any smart code existed (`smart-bench record`).
    static let runs: [BenchRun] = {
        guard let url = Bundle.module.url(forResource: "baseline", withExtension: "json", subdirectory: "Baseline"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([BenchRun].self, from: data)) ?? []
    }()

    static func run(_ name: String) -> BenchRun? { runs.first { $0.scenario == name } }

    /// The installed htop's `--version` line, for the message of the test that runs it. Only the bench's htop settings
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
