import AgentKit
@testable import AgentPanelKit
import AppKit
import Foundation
import Testing
import TestWaits

@Suite struct StringTests {
    nonisolated(unsafe) private static let catalog: [String: Any] = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Sources/AgentPanelKit/Resources/Localizable.xcstrings")
        let data = (try? Data(contentsOf: url)) ?? Data()
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }()

    private static var strings: [String: [String: Any]] { catalog["strings"] as? [String: [String: Any]] ?? [:] }

    @Test func everyKeyInTheCodeIsInTheCatalog() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../Sources/AgentPanelKit/AgentPanelKitStrings.swift"), encoding: .utf8)
        let regex = try NSRegularExpression(pattern: #"String\(localized: "((?:[^"\\]|\\.)*)", bundle: \.module"#)
        let keys = regex.matches(in: source, range: NSRange(source.startIndex..., in: source)).compactMap { Range($0.range(at: 1), in: source).map { String(source[$0]) } }
        #expect(keys.count == Self.strings.count)
        for key in keys {
            // Interpolations become %lld for whole numbers and %@ for the rest.
            let wanted = key.replacingOccurrences(of: #"\\\((n|done|total|days)\)"#, with: "%lld", options: .regularExpression)
                .replacingOccurrences(of: #"\\\(\w+\)"#, with: "%@", options: .regularExpression)
            #expect(Self.strings[wanted] != nil, "\(wanted) is not in the catalog")
        }
    }
}

@Suite struct FormatTests {
    /// How the figures are rounded; how each language writes them is `HoursFollowTheLanguageTests`.
    @Test func figuresAreShort() {
        let f = Format(locale: Locale(identifier: "en_US"))
        #expect(f.tokens(950) == "950" && f.tokens(4_500) == "4,500")
        #expect(f.tokens(1_234_567) == "1.23M" && f.tokens(30_300_000_000) == "30.3B")
        #expect(f.percent(1) == "100%")
        #expect(f.dollars(77.931) == "$77.93" && f.dollars(935.4) == "$935")
        #expect(f.duration(2 * 3600 + 13 * 60) == "2 hr, 13 min")
    }
}

@MainActor
@Suite struct LayoutTests {
    private static let tileLabels = ["Tokens today", "Cache hits", "Running now"]
    private static let turkishLabels = ["Bugünkü token", "Önbellek isabeti", "Şu an çalışan"]

    private static func longestWord(_ label: String) -> CGFloat {
        label.split(separator: " ").map { DashboardLayout.width(String($0), DashboardLayout.labelFont) }.max() ?? 0
    }

    /// Three tiles in a row only where every label keeps its words whole (the checker saw "Önbellek isa…" at 332 pt).
    @Test func tilesStandInARowOnlyWhereTheLabelsFit() {
        for labels in [Self.tileLabels, Self.turkishLabels] {
            let below = DashboardLayout.compactBelow(labels: labels)
            #expect(below >= DashboardLayout.compactFloor)
            let inner = DashboardLayout.tileInner(width: below)
            for label in labels {
                #expect(Self.longestWord(label) <= inner, "\(label)")
                #expect(DashboardLayout.width(label, DashboardLayout.labelFont) <= 2 * inner, "\(label)")
            }
        }
        // In a column each tile has the pane's whole width: at the smallest pane every label fits on one line.
        for label in Self.turkishLabels + Self.tileLabels {
            #expect(DashboardLayout.width(label, DashboardLayout.labelFont) <= AgentDashboardView.minimumWidth - DashboardLayout.tilePadding, "\(label)")
        }
        // Where a Turkish label takes two lines, all three keep room for two (the numbers stay in one line across).
        #expect(DashboardLayout.labelsWrap(Self.turkishLabels, width: 332))
        #expect(!DashboardLayout.labelsWrap(Self.turkishLabels, width: 382))
        #expect(!DashboardLayout.labelsWrap(Self.tileLabels, width: 340))
        // A language with long words moves the threshold up instead of cutting them.
        let long = DashboardLayout.compactBelow(labels: ["Zwischenspeichertrefferquote heute", "Laufende Sitzungen"])
        #expect(long > DashboardLayout.compactFloor)
        #expect(Self.longestWord("Zwischenspeichertrefferquote heute") <= DashboardLayout.tileInner(width: long))
    }

    @Test func todayIsAlwaysLabelledAndLabelsNeverTouch() {
        // The fortnight it was made for, and the month the chart shows since feat/v2-agentranges.
        for days in [14, AgentSnapshot.windowDays] {
            for plot in stride(from: 120.0, through: 640, by: 20) {
                let today = DashboardLayout.width("Bugün", DashboardLayout.dayFont)
                let axis = DayAxis.plan(days: days, plotWidth: plot, todayWidth: today)
                #expect(axis.labelled.last == days - 1)
                let slot = plot / CGFloat(days)
                let gaps = zip(axis.labelled, axis.labelled.dropFirst()).map { CGFloat($1 - $0) * slot }
                #expect(gaps.allSatisfy { $0 >= 13 + 7 }, "\(days) days, plot \(plot)")
                if axis.todayAsWord, let last = gaps.last { #expect(last >= today / 2 + 13 / 2 + 7, "\(days) days, plot \(plot)") }
                // A month keeps a few dates to read by, even in the narrowest pane.
                #expect(axis.labelled.count >= 3, "\(days) days, plot \(plot)")
            }
        }
        // At the opening width every other day is labelled, today as a word.
        let opening = DayAxis.plan(days: 14, plotWidth: 330, todayWidth: 28)
        #expect(opening.labelled == [1, 3, 5, 7, 9, 11, 13])
        #expect(opening.todayAsWord)
        // A word wider than the room at the right gives way to the day's number.
        #expect(!DayAxis.plan(days: 14, plotWidth: 330, todayWidth: 120).todayAsWord)
    }

    /// The token labels at the right of the charts stand on one line in every language: "200M" keeps the least room,
    /// "200 Mio." and "200 млн" widen it (they wrapped into the title above at the fixed 38 pt).
    @Test func theTokenAxisFitsItsLongestLabel() {
        #expect(DashboardLayout.niceCeiling(190_000_000) == 200_000_000)
        #expect(DashboardLayout.niceCeiling(66_000_000) == 100_000_000)
        #expect(DashboardLayout.niceCeiling(9_000_000) == 10_000_000)
        #expect(DashboardLayout.niceCeiling(0) == 0)
        let peaks: [Int64] = [190_000_000, 9_000_000]
        let english = Format(locale: Locale(identifier: "en"))
        #expect(DashboardLayout.axisWidth(peaks: peaks, label: english.tokens) == DashboardLayout.axisWidth)
        for code in ["de", "ru", "pl", "hi"] {
            let format = Format(locale: Locale(identifier: code))
            let width = DashboardLayout.axisWidth(peaks: peaks, label: format.tokens)
            for n: Int64 in [200_000_000, 100_000_000, 10_000_000, 5_000_000] {
                #expect(DashboardLayout.width(format.tokens(n), DashboardLayout.axisFont) <= width, "\(code) \(format.tokens(n))")
            }
        }
        #expect(DashboardLayout.axisWidth(peaks: peaks, label: Format(locale: Locale(identifier: "de")).tokens) > DashboardLayout.axisWidth)
    }
}

@MainActor
@Suite struct DashboardTests {
    static func snapshot() -> AgentSnapshot {
        var s = AgentSnapshot(date: Date())
        let calendar = Calendar.current, today = calendar.startOfDay(for: s.date)
        s.days = (0 ..< 14).map { i in
            DayUsage(start: calendar.date(byAdding: .day, value: i - 13, to: today)!, tokens: TokenCounts(input: 1000, output: 2000, cacheRead: Int64(i) * 50000, cacheWrite: 400, messages: 3))
        }
        s.today = s.days.last!.tokens
        s.window = s.days.map(\.tokens).reduce(TokenCounts(), +)
        s.agents = [AgentPresence(kind: .claude, sessions: 3, windowTokens: s.window.total, running: 1, hasTokens: true)]
        s.models = [ModelUsage(model: "claude-opus-5-5", agent: .claude, tokens: s.window, cost: 1.5)]
        s.projects = [ProjectUsage(name: "demo", tokens: s.window, sessions: 3, last: s.date, agents: [.claude])]
        s.running = [RunningSession(kind: .claude, pid: 1, folder: "demo", since: s.date.addingTimeInterval(-600), tokensToday: 5000, model: "claude-opus-5-5")]
        s.sessionsTotal = 3
        s.sessionsToday = 1
        s.progress = ScanProgress(filesDone: 3, filesTotal: 3, isFinished: true)
        return s
    }

    @Test func drawsWideAndNarrow() throws {
        for width in [420.0, 240.0] {
            let view = AgentDashboardView()
            view.frame = CGRect(x: 0, y: 0, width: width, height: 700)
            view.show(Self.snapshot())
            view.layoutSubtreeIfNeeded()
            #expect(view.model.isCompact == (width < view.model.compactBelow))
            let picture = try #require(view.picture())
            #expect(picture.pixelsWide > 0)
        }
    }

    @Test func sameSnapshotIsNotShownTwice() {
        let view = AgentDashboardView()
        let s = Self.snapshot()
        view.show(s)
        view.model.snapshot = nil
        view.show(s)
        #expect(view.model.snapshot == nil)
    }
}

@MainActor
@Suite struct ControllerTests {
    @Test func publishesOnlyWhileVisible() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("agentpanel-\(UUID().uuidString)")
        let folder = home.appendingPathComponent(".claude/projects/-tmp-demo")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: home) }
        let stamp = ISO8601DateFormatter().string(from: Date())
        let line = #"{"type":"assistant","sessionId":"s1","cwd":"/tmp/demo","timestamp":"\#(stamp)","requestId":"r1","message":{"id":"m1","model":"claude-opus-5-5","usage":{"input_tokens":10,"output_tokens":20,"cache_read_input_tokens":30,"cache_creation_input_tokens":0}}}"#
        try (line + "\n").write(to: folder.appendingPathComponent("s1.jsonl"), atomically: true, encoding: .utf8)

        let controller = AgentDashboardController(options: AgentMonitor.Options(places: AgentPlaces(home: home.path), watchProcesses: false))
        // Hidden: nothing read, nothing sent. The answer comes after whatever the monitor had to do.
        let hidden = await withCheckedContinuation { (done: CheckedContinuation<AgentSnapshot, Never>) in controller.monitor.current { done.resume(returning: $0) } }
        #expect(hidden.window.isEmpty && controller.snapshot == nil)
        controller.isVisible = true
        await until { controller.snapshot?.progress.isFinished == true }
        let shown = try #require(controller.snapshot)
        #expect(shown.window.total == 60)
        #expect(shown.projects.map(\.name) == ["demo"])
        controller.isVisible = false
    }
}

/// feat/acct-settings (the owner, 2026-12-19): the Claude accounts' cards left the dashboard for the settings window's
/// Claude accounts section. Neither the view nor its model keeps a place for them; that no tab stands for them is
/// `DashboardTabTests.onlyAgentsWithSomethingToShowGetATab`.
@MainActor
@Suite struct NoAccountsTests {
    @Test func theDashboardHasNoAccountsSection() {
        let view = AgentDashboardView()
        let labels = (Mirror(reflecting: view).children.compactMap(\.label) + Mirror(reflecting: view.model).children.compactMap(\.label)).map { $0.lowercased() }
        #expect(!labels.isEmpty && !labels.contains { $0.contains("account") }, "\(labels.filter { $0.contains("account") })")
    }
}
