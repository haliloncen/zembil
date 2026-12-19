// What the bench plays: Claude Code in its fullscreen and classic views from recorded bytes, and vim, less and htop live.
// The Claude bytes are the smart-text spike's sessions (Claude Code 2.1.352, Haiku, an empty scratch repo), with the user,
// host, job id, plan and usage figures replaced by text of the same length, so the layout is byte for byte the same.
import AppKit
import Foundation
import GhosttyTerminalFixed

public struct BenchScenario: Sendable {
    public enum Source: Sendable {
        /// A recorded session, fed up to a byte offset.
        case replay(String, upTo: Int?)
        case program(executable: String, arguments: [String])
    }

    public var name: String
    public var columns: Int
    public var rows: Int
    public var source: Source
    public var points: [BenchPoint]
    /// The script also has ⌥⌘-click (`cmd-option-click`) on every point: the folder card in Finder mode.
    public var optionClick = false
    /// Text the program draws on the grid's last row only once its screen has the grid's size (htop's function bar). The
    /// script waits for it as for the points: the view resizes the program's terminal while it starts, and a first screen
    /// drawn at a passing size can already show the points.
    public var lastRow: String?
    public var isLive: Bool {
        if case .program = source { true } else { false }
    }

    public static let all: [BenchScenario] = [
        // Claude's fullscreen view while it answers: mouse captured (1000/1002/1003/1006), kitty keys, OSC 8 web links.
        BenchScenario(name: "claude-fullscreen", columns: 122, rows: 40, source: .replay("claude-fullscreen", upTo: nil), points: [
            BenchPoint("target", "src/a.swift", offset: 4), BenchPoint("bare", "README.md", offset: 3),
            BenchPoint("text", "plain sentences", offset: 3), BenchPoint("missing", "CokUzun", offset: 2),
        ]),
        // The same session later, with Claude's own file pane beside the conversation.
        BenchScenario(name: "claude-fullscreen-pane", columns: 122, rows: 40, source: .replay("claude-fullscreen", upTo: 30755), points: [
            BenchPoint("target", "ornek dosya.txt", offset: 3), BenchPoint("broken", "unumDenetleyicisi", offset: 4),
            BenchPoint("back", "← back", offset: 3),
        ]),
        // Classic view: the mouse stays the terminal's, the answer is in the main screen with scrollback.
        BenchScenario(name: "claude-classic", columns: 122, rows: 40, source: .replay("claude-classic", upTo: nil), points: [
            BenchPoint("target", "src/a.swift", offset: 4), BenchPoint("link", "example.com", offset: 3),
            BenchPoint("bare", "README.md", offset: 3), BenchPoint("text", "Resume", offset: 2),
        ]),
        BenchScenario(name: "vim", columns: 100, rows: 30, source: .program(executable: "/usr/bin/vim", arguments: [
            "-u", "NONE", "-i", "NONE", "-N", "-n", "-c", "set mouse=a ttymouse=sgr nowrap", "notes.txt",
        ]), points: [
            BenchPoint("target", "src/a.swift", offset: 4), BenchPoint("link", "example.com", offset: 3),
            BenchPoint("missing", "/yok/olan", offset: 3), BenchPoint("text", "Plain words", offset: 2),
        ]),
        BenchScenario(name: "less", columns: 100, rows: 30, source: .program(executable: "/usr/bin/less", arguments: ["--mouse", "-R", "notes.txt"]), points: [
            BenchPoint("target", "src/a.swift", offset: 4), BenchPoint("link", "example.com", offset: 3),
            BenchPoint("missing", "/yok/olan", offset: 3), BenchPoint("text", "Plain words", offset: 2),
        ]),
        // Only launchd, so the rows stay put and nobody's processes are on the bench. With the bench's own settings
        // (`BenchWorkspace.htopSettings`): its columns are only PID and Command, which no live figure widens, and no meters.
        BenchScenario(name: "htop", columns: 120, rows: 30, source: .program(executable: "/opt/homebrew/bin/htop", arguments: [
            "-p", "1", "-d", "100", "--no-color", "--readonly",
        ]), points: [
            BenchPoint("text", "launchd", offset: 3), BenchPoint("header", "Command", offset: 2),
        ], lastRow: "F10Quit"),
    ]

    /// ⌘-click on a folder (2026-12-18). Not in `all`: the baseline stays as it was recorded, never again. These are
    /// compared with today's view run live beside them, the same script, the same program. `less` with the mouse is the
    /// program that gets every click (⌥⌘ ones too); without it, the clicks are the terminal's own (selection) and nothing
    /// reaches the program.
    public static let folders: [BenchScenario] = [
        BenchScenario(name: "less-folders", columns: 100, rows: 30, source: .program(executable: "/usr/bin/less", arguments: ["--mouse", "-R", "klasorler.txt"]),
                      points: folderPoints, optionClick: true),
        BenchScenario(name: "less-folders-nomouse", columns: 100, rows: 30, source: .program(executable: "/usr/bin/less", arguments: ["-R", "klasorler.txt"]),
                      points: folderPoints, optionClick: true),
    ]

    static let folderPoints = [
        BenchPoint("folder", "çalışma/", offset: 3), BenchPoint("nested", "src/bilesenler/", offset: 6),
        BenchPoint("file", "src/a.swift", offset: 4), BenchPoint("text", "Plain words", offset: 2),
    ]

    public var available: Bool {
        if case let .program(executable, _) = source { return FileManager.default.isExecutableFile(atPath: executable) }
        return true
    }
}

/// The folder the paths on screen refer to: the Claude sessions' scratch repo and the live programs' notes.
public enum BenchWorkspace {
    public static let files: [String: String] = [
        "README.md": "# Bench\n\nA README for the bench.\n",
        "yollar.txt": "src/a.swift:2\nREADME.md\nbosluklu klasor/ornek dosya.txt\n",
        "src/a.swift": "let a = 1\nlet b = 2\nprint(a + b)\n",
        "bosluklu klasor/ornek dosya.txt": "örnek\n",
        "çalışma/ışık.md": "# Işık\n",
        "src/bilesenler/cok/uzun/bir/klasor/adi/altinda/CokUzunBirDosyaAdiGorunumDenetleyicisi.swift": "struct Gorunum {}\n",
        // Only the folder scenarios open it.
        "klasorler.txt": """
        Folder: çalışma/ holds the notes.
        Deeper: src/bilesenler/ has the views.
        File: src/a.swift is a file.
        Plain words only here, nothing to find.

        """,
        "notes.txt": """
        See src/a.swift:2 and README.md for details.
        Web: https://example.com/docs?x=1 is a link.
        Missing: /yok/olan/dosya.txt is not there.
        Plain words only here, nothing to find.
        bosluklu klasor/ornek dosya.txt has spaces.

        """,
    ]

    /// Creates the folder once per process; returns its path.
    public static func make() throws -> String {
        let root = FileManager.default.temporaryDirectory.appending(path: "zembil-bench-\(getpid())", directoryHint: .isDirectory)
        for (path, text) in files {
            let url = root.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: url.path) { try Data(text.utf8).write(to: url) }
        }
        try FileManager.default.createDirectory(at: root.appending(path: "home"), withIntermediateDirectories: true)
        // Rewritten when it is not this build's or not read-only: a folder left by an earlier process with the same pid is
        // used again, and its file may have been changed by hand or left half written.
        let htoprc = root.appending(path: "home/htoprc")
        let mode = (try? FileManager.default.attributesOfItem(atPath: htoprc.path))?[.posixPermissions] as? Int
        if mode != 0o444 || (try? Data(contentsOf: htoprc)) != Data(htopSettings.utf8) {
            try? FileManager.default.removeItem(at: htoprc)
            try Data(htopSettings.utf8).write(to: htoprc)
            // Read-only: htop then never writes its settings back when it quits with q or F10 (a click on a column header
            // sorts by it). The bench hangs it up, and a hung-up htop writes nothing anyway.
            try FileManager.default.setAttributes([.posixPermissions: 0o444], ofItemAtPath: htoprc.path)
        }
        return root.standardizedFileURL.resolvingSymlinksInPath().path
    }

    /// The htop the settings below were written for, and the baseline's htop run recorded with (2026-12-18), as
    /// `htop --version` says it (Homebrew's build repeats the number). Another htop may draw otherwise; then only htop is
    /// recorded again: `smart-bench record FILE htop`.
    public static let htopVersion = "3.5.3-3.5.3"

    /// htop's settings in the bench (`HTOPRC`), so that no cell of its screen follows live data. Its own defaults size
    /// columns by what every process on the Mac shows, not only the one on screen: PID by the largest thread id (a counter
    /// that only grows; it passed 10 000 000 and every column after PID moved one cell, 2026-12-18), CPU% by the busiest
    /// process; the CPU meters' height follows the number of cores. So: threads hidden (PID is then 5 digits, the
    /// system's largest pid), the columns PID and Command only, one blank meter, no tabs, sorted by PID, the program's
    /// name without its folder, every refresh ten seconds apart, the mouse on.
    public static let htopSettings = """
    htop_version=\(htopVersion)
    config_reader_min_version=3
    hide_kernel_threads=1
    hide_userland_threads=1
    show_thread_names=0
    show_program_path=0
    show_merged_command=0
    highlight_changes=0
    header_margin=0
    screen_tabs=0
    color_scheme=0
    enable_mouse=1
    delay=100
    hide_function_bar=0
    header_layout=one_100
    column_meters_0=Blank
    column_meter_modes_0=2
    tree_view=0
    screen:Main=PID Command
    .sort_key=PID
    .sort_direction=1
    .tree_view=0
    .tree_sort_key=PID
    .tree_sort_direction=1
    .all_branches_collapsed=0

    """

    public static func fixture(_ name: String) -> Data? {
        Bundle.module.url(forResource: name, withExtension: "bin", subdirectory: "Fixtures").flatMap { try? Data(contentsOf: $0) }
    }
}

@MainActor
public enum Bench {
    /// One scenario with one kind of view. `prepare` gets the host before the script runs (the smart view is set up there).
    public static func run(_ scenario: BenchScenario, variant: String, workspace: String, rests: Bool = false,
                           makeView: @escaping (NSRect) -> AppTerminalView = { AppTerminalView(frame: $0) },
                           prepare: (BenchHost, BenchDriver) -> Void = { _, _ in }) throws -> BenchRun
    {
        let program: BenchProgram? = switch scenario.source {
        case .replay: nil
        case let .program(executable, arguments):
            BenchProgram(executable: executable, arguments: arguments, folder: workspace, environment: BenchProgram.environment(home: workspace + "/home"))
        }
        let host = try BenchHost(columns: scenario.columns, rows: scenario.rows, program: program, makeView: makeView)
        defer { host.close() }
        if case let .replay(name, upTo) = scenario.source {
            guard let data = BenchWorkspace.fixture(name) else { throw BenchHost.BenchError.noSurface }
            host.feed(data.prefix(upTo ?? data.count))
        } else {
            host.settle(quiet: 0.3, limit: 5)
            // On a busy machine a program's first screen can be partial (htop fills its columns at the next refresh, ten
            // seconds later): wait for every point's text and the last row's (`lastRow`), at most twelve seconds.
            func ready() -> Bool {
                !scenario.points.contains { host.find($0.needle, offset: $0.offset) == nil }
                    && (scenario.lastRow.map { host.row(host.grid.rows - 1).contains($0) } ?? true)
            }
            let started = Date()
            while !ready(), Date().timeIntervalSince(started) < 12 { host.pump(0.1) }
            host.settle(quiet: 0.3, limit: 2)
        }
        let driver = BenchDriver(host: host, hashesScreens: !scenario.isLive)
        prepare(host, driver)
        driver.reset()
        let blank = TerminalCell(column: scenario.columns - 2, row: scenario.rows - 2)
        return driver.run(points: scenario.points, blank: blank, scenario: scenario.name, variant: variant, rests: rests, optionClick: scenario.optionClick)
    }

    /// The steps that are only time (the rests of the `rests` script): without them a run is the plain script's.
    public static func withoutRests(_ run: BenchRun) -> BenchRun {
        var out = run
        out.steps.removeAll { $0.name.hasSuffix(".rest") || $0.name.hasSuffix(".rest-cmd") }
        return out
    }

    /// Differences between two runs. Steps named in `allowed` may differ in bytes and engine opens (smart gestures on a
    /// verified target); everything else must be identical, screens too where they were hashed.
    public static func differences(_ base: BenchRun, _ other: BenchRun, allowed: (BenchStep, BenchStep) -> Bool = { _, _ in false }) -> [String] {
        var out: [String] = []
        if base.columns != other.columns || base.rows != other.rows { out.append("grid \(base.columns)x\(base.rows) vs \(other.columns)x\(other.rows)") }
        if base.mouseCaptured != other.mouseCaptured { out.append("mouse captured \(base.mouseCaptured) vs \(other.mouseCaptured)") }
        if base.steps.map(\.name) != other.steps.map(\.name) {
            out.append("steps \(base.steps.map(\.name).joined(separator: ",")) vs \(other.steps.map(\.name).joined(separator: ","))")
            return out
        }
        for (a, b) in zip(base.steps, other.steps) {
            if allowed(a, b) { continue }
            if a.bytes != b.bytes { out.append("\(a.name): bytes '\(a.bytes)' vs '\(b.bytes)'") }
            if a.engineOpens != b.engineOpens { out.append("\(a.name): engine opens \(a.engineOpens) vs \(b.engineOpens)") }
            if let x = a.screen, let y = b.screen, x != y { out.append("\(a.name): screen \(x) vs \(y)") }
        }
        return out
    }

    public static func encode(_ runs: [BenchRun]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(runs)
    }
}
