import Foundation
@testable import AgentKit
import Testing

/// The dashboard's tabs (feat/v2-agent-tabs): each agent alone, and the summary that is their sum. Hand-made ledgers only.
@Suite struct ToolSnapshotTests {
    private func ledger(_ agent: AgentKind, _ events: [UsageEvent], marks: [(String, Double, Double)] = [], project: String? = nil) -> FileLedger {
        var ledger = FileLedger(path: "/x/\(UUID().uuidString)", agent: agent)
        events.forEach { ledger.add($0) }
        for (session, first, last) in marks {
            ledger.mark(session: session, at: first, project: project)
            ledger.mark(session: session, at: last, project: project)
        }
        return ledger
    }

    private func event(_ hoursAgo: Double, _ session: String, model: String = "claude-opus-5-5", project: String? = "/Users/me/site",
                       input: Int64 = 1000, output: Int64 = 200, read: Int64 = 9000, write: Int64 = 500) -> UsageEvent {
        UsageEvent(time: When.now.timeIntervalSince1970 - hoursAgo * 3600, session: session, model: model, project: project,
                   tokens: TokenCounts(input: input, output: output, cacheRead: read, cacheWrite: write, messages: 1))
    }

    private func seconds(hoursAgo: Double) -> Double { When.now.timeIntervalSince1970 - hoursAgo * 3600 }

    /// Five agents: Claude Code and Codex today and before, Gemini last week, Cursor (sessions without counts) today, and
    /// OpenCode only six weeks ago (before the chart's 30 days).
    private func fiveAgents() -> AgentSnapshot {
        let claude = ledger(.claude, [event(1, "c1"), event(2, "c1", read: 40_000), event(30, "c2", project: "/Users/me/zembil"),
                                      event(3, "c3", model: "claude-haiku-5-5", project: "/Users/me/zembil")])
        let codex = ledger(.codex, [event(0.5, "x1", model: "gpt-5-codex", input: 3000, read: 1000, write: 0),
                                    event(50, "x2", model: "gpt-5-codex", project: "/Users/me/api", write: 0)])
        let gemini = ledger(.gemini, [event(24 * 6, "g1", model: "gemini-2.5-pro", project: "/Users/me/garden", write: 0)])
        let cursor = ledger(.cursor, [], marks: [("k1", seconds(hoursAgo: 2), seconds(hoursAgo: 1.5)), ("k2", seconds(hoursAgo: 24 * 4), seconds(hoursAgo: 24 * 4 - 1))])
        let opencode = ledger(.opencode, [event(24 * 42, "o1", model: "claude-sonnet-5-5"), event(24 * 42 - 2, "o1", model: "claude-sonnet-5-5")])
        let running = [RunningProcess(kind: .claude, pid: 10, parent: 1, cwd: "/Users/me/site", started: When.now.addingTimeInterval(-900)),
                       RunningProcess(kind: .codex, pid: 11, parent: 1, cwd: "/Users/me/site", started: When.now.addingTimeInterval(-300)),
                       RunningProcess(kind: .gemini, pid: 12, parent: 1, cwd: nil, started: When.now.addingTimeInterval(-60))]
        return AgentSummarizer.snapshot([claude, codex, gemini, cursor, opencode], running: running, now: When.now, calendar: When.calendar)
    }

    /// The summary is the sum of the tabs, number for number.
    @Test func theToolsAddUpToTheSummary() throws {
        let s = fiveAgents()
        let tools = AgentKind.allCases.compactMap { s.tools[$0] }
        #expect(tools.count == 5)
        #expect(tools.map(\.today).reduce(TokenCounts(), +) == s.today)
        #expect(tools.map(\.window).reduce(TokenCounts(), +) == s.window)
        #expect(tools.map(\.sessionsToday).reduce(0, +) == s.sessionsToday)
        #expect(tools.map(\.sessionsWindow).reduce(0, +) == s.sessionsWindow)
        #expect(tools.map(\.sessionsTotal).reduce(0, +) == s.sessionsTotal)
        #expect(tools.map(\.activeToday).reduce(0, +) == s.activeToday)
        #expect(tools.map(\.activeWindow).reduce(0, +) == s.activeWindow)
        #expect(tools.map(\.running.count).reduce(0, +) == s.running.count)
        #expect(abs(tools.map(\.costToday.dollars).reduce(0, +) - s.costToday.dollars) < 1e-9)
        #expect(abs(tools.map(\.costWindow.dollars).reduce(0, +) - s.costWindow.dollars) < 1e-9)
        #expect(tools.map(\.costWindow.unpricedTokens).reduce(0, +) == s.costWindow.unpricedTokens)
        #expect(tools.map(\.costToday.unpricedTokens).reduce(0, +) == s.costToday.unpricedTokens)
        #expect(tools.map(\.allTime).reduce(TokenCounts(), +) == s.allTime)
        #expect(tools.map(\.activeAllTime).reduce(0, +) == s.activeAllTime)
        #expect(abs(tools.map(\.costAllTime.dollars).reduce(0, +) - s.costAllTime.dollars) < 1e-9)
        #expect(tools.map(\.costAllTime.unpricedTokens).reduce(0, +) == s.costAllTime.unpricedTokens)
        for (i, day) in s.days.enumerated() {
            #expect(tools.map { $0.days[i].tokens }.reduce(TokenCounts(), +) == day.tokens, "day \(i)")
            for kind in AgentKind.allCases { #expect(s.tools[kind]?.days[i].byAgent[kind] == day.byAgent[kind], "day \(i) \(kind)") }
        }
        #expect(Set(tools.flatMap(\.models).map(\.id)) == Set(s.models.map(\.id)))
        #expect(s.models.map(\.tokens.total) == s.models.map(\.tokens.total).sorted(by: >))
        // A folder both agents worked in is one project with both marks; its numbers are the two agents' together.
        let site = try #require(s.projects.first { $0.name == "site" })
        #expect(site.agents == [.claude, .codex])
        #expect(site.tokens == (s.tools[.claude]?.projects.first { $0.name == "site" }?.tokens ?? TokenCounts()) + (s.tools[.codex]?.projects.first { $0.name == "site" }?.tokens ?? TokenCounts()))
        #expect(site.sessions == 2)
        // The longest of all are the longest of each.
        #expect(s.longest.allSatisfy { digest in s.tools[digest.kind]?.longest.contains(digest) == true })
    }

    /// The summary made from the agents' own snapshots equals one pass over every ledger together (`single`), field for
    /// field: a check that does not lean on `merge` itself, so a mistake shared by the two ways (projects, the longest
    /// sessions, cost) would show. Two Claude Code files, a session over Istanbul's midnight, Cursor with marks only, Gemini
    /// last week, OpenCode with only old data but a process running now.
    @Test func theSummaryIsOnePassOverEveryLedger() throws {
        let ledgers = [
            ledger(.claude, [event(1, "c1"), event(15.5, "c1"), event(14.5, "c1"), event(30, "c2", project: "/Users/me/zembil"),
                             event(3, "c3", model: "claude-haiku-5-5", project: "/Users/me/zembil"), event(24 * 40, "c4")]),
            ledger(.claude, [event(2, "c1", read: 4), event(24 * 13.5, "c5", project: "/Users/me/api")]),
            ledger(.codex, [event(0.5, "x1", model: "gpt-5-codex", input: 3000), event(15.2, "x1", model: "gpt-5-codex"),
                            event(50, "x2", model: "gpt-5-codex", project: "/Users/me/api", write: 0)]),
            ledger(.gemini, [event(24 * 6, "g1", model: "gemini-2.5-pro", project: "/Users/me/site", write: 0)]),
            ledger(.cursor, [], marks: [("k1", seconds(hoursAgo: 2), seconds(hoursAgo: 1.5)), ("k2", seconds(hoursAgo: 16), seconds(hoursAgo: 14))],
                   project: "/Users/me/site"),
            ledger(.opencode, [event(24 * 42, "o1", model: "claude-sonnet-5-5")]),
        ]
        let running = [RunningProcess(kind: .claude, pid: 10, parent: 1, cwd: "/Users/me/site", started: When.now.addingTimeInterval(-900)),
                       RunningProcess(kind: .codex, pid: 11, parent: 1, cwd: "/Users/me/site", started: When.now.addingTimeInterval(-900)),
                       RunningProcess(kind: .opencode, pid: 12, parent: 1, cwd: nil, started: When.now.addingTimeInterval(-60))]
        let summed = AgentSummarizer.snapshot(ledgers, running: running, now: When.now, calendar: When.calendar)
        let once = AgentSummarizer.single(ledgers, running: running, now: When.now, calendar: When.calendar)
        #expect(summed.today == once.today && summed.window == once.window && summed.days == once.days)
        #expect(summed.models == once.models)
        #expect(summed.projects.map(\.name).sorted() == once.projects.map(\.name).sorted())
        for project in once.projects {
            let other = try #require(summed.projects.first { $0.name == project.name }, "\(project.name)")
            #expect(other.tokens == project.tokens && other.sessions == project.sessions && other.last == project.last && other.agents == project.agents, "\(project.name)")
        }
        #expect(summed.sessionsTotal == once.sessionsTotal && summed.sessionsToday == once.sessionsToday && summed.sessionsWindow == once.sessionsWindow)
        #expect(abs(summed.activeToday - once.activeToday) < 1e-6 && abs(summed.activeWindow - once.activeWindow) < 1e-6)
        #expect(summed.running == once.running && summed.longest == once.longest && summed.agents == once.agents)
        #expect(abs(summed.costToday.dollars - once.costToday.dollars) < 1e-9 && summed.costToday.unpricedTokens == once.costToday.unpricedTokens)
        #expect(summed.allTime == once.allTime && abs(summed.activeAllTime - once.activeAllTime) < 1e-6)
        #expect(abs(summed.costAllTime.dollars - once.costAllTime.dollars) < 1e-9 && summed.costAllTime.unpricedTokens == once.costAllTime.unpricedTokens)
        #expect(abs(summed.costWindow.dollars - once.costWindow.dollars) < 1e-9 && summed.costWindow.unpricedTokens == once.costWindow.unpricedTokens)
        // The fixture reaches what it means to: work on both sides of midnight, and OpenCode's tab from its process alone.
        #expect(once.sessionsToday >= 3 && once.activeToday > 0 && once.days[once.days.count - 2].tokens.total > 0)
        #expect(summed.tabs == [.claude, .codex, .opencode, .gemini, .cursor])
        #expect(summed.tools[.opencode]?.window.isEmpty == true && summed.tools[.opencode]?.running.count == 1)
    }

    /// All time holds the chart's days, which hold today: for every agent and for the summary, number by number. The
    /// difference is the work before the window (OpenCode's six-week-old session), read from the same ledgers.
    @Test func allTimeHoldsTheWindowAndToday() throws {
        let s = fiveAgents()
        for (name, x) in [("summary", s)] + AgentKind.allCases.compactMap({ k in s.tools[k].map { (k.rawValue, $0) } }) {
            for part in [\TokenCounts.input, \.output, \.cacheRead, \.cacheWrite, \.messages, \.total] {
                #expect(x.allTime[keyPath: part] >= x.window[keyPath: part] && x.window[keyPath: part] >= x.today[keyPath: part], "\(name)")
            }
            #expect(x.sessionsTotal >= x.sessionsWindow && x.sessionsWindow >= x.sessionsToday, "\(name)")
            #expect(x.activeAllTime >= x.activeWindow && x.activeWindow >= x.activeToday, "\(name)")
            #expect(x.costAllTime.dollars >= x.costWindow.dollars && x.costWindow.dollars >= x.costToday.dollars, "\(name)")
            #expect(x.costAllTime.unpricedTokens >= x.costWindow.unpricedTokens, "\(name)")
        }
        // OpenCode worked only before the window: two answers two hours apart, six weeks ago.
        let old = try #require(s.tools[.opencode])
        #expect(old.window.isEmpty && old.allTime.total == 2 * (1000 + 200 + 9000 + 500) && old.allTime.messages == 2)
        #expect(old.sessionsTotal == 1 && old.sessionsWindow == 0 && old.activeWindow == 0 && old.activeAllTime == 7200)
        let sonnet = try #require(PriceTable.standard.cost(old.allTime, model: "claude-sonnet-5-5"))
        #expect(old.costWindow.dollars == 0 && abs(old.costAllTime.dollars - sonnet) < 1e-12 && sonnet > 0)
        // Everything else is in the window, so the summary's all time is its window and OpenCode's old work.
        #expect(s.allTime == s.window + old.allTime)
        #expect(abs(s.activeAllTime - s.activeWindow - 7200) < 1e-6)
        #expect(s.sessionsTotal == s.sessionsWindow + 1)
    }

    /// Every agent with something in the window has a tab, in a fixed order; OpenCode's sessions are six weeks old.
    @Test func onlyAgentsWithRecentWorkGetATab() {
        let s = fiveAgents()
        #expect(s.tabs == [.claude, .codex, .gemini, .cursor])
        let old = s.tools[.opencode]
        #expect(old != nil && old?.sessionsWindow == 0 && old?.window.isEmpty == true && old?.today.isEmpty == true)
        #expect(old?.days.allSatisfy { $0.tokens.isEmpty } == true)
        // Each agent's own snapshot holds only itself.
        for kind in AgentKind.allCases {
            let tool = s.tools[kind]
            #expect(tool?.agents.map(\.kind) == [kind])
            #expect(tool?.models.allSatisfy { $0.agent == kind } == true)
            #expect(tool?.running.allSatisfy { $0.kind == kind } == true)
            #expect(tool?.tools.isEmpty == true)
        }
        // Cursor keeps no token counts: sessions and time, no tokens.
        #expect(s.tools[.cursor]?.sessionsToday == 1 && s.tools[.cursor]?.window.isEmpty == true)
        #expect(s.tools[.cursor]?.activeToday == 1800)
        #expect(s.tools[.cursor]?.tokensPerSession == nil)
    }

    /// An agent with nothing on this Mac has no snapshot, no tab and adds nothing; one agent alone is its own summary.
    @Test func anAgentWithoutDataIsNowhere() {
        let claude = ledger(.claude, [event(1, "c1"), event(26, "c2")])
        let s = AgentSummarizer.snapshot([claude], running: [], now: When.now, calendar: When.calendar)
        #expect(Array(s.tools.keys) == [.claude])
        #expect(s.tabs == [.claude])
        let tool = s.tools[.claude]
        #expect(tool?.today == s.today && tool?.window == s.window && tool?.days == s.days && tool?.models == s.models)
        #expect(tool?.projects == s.projects && tool?.longest == s.longest && tool?.costWindow == s.costWindow)
        #expect(tool?.sessionsWindow == 2 && s.sessionsWindow == 2 && s.tokensPerSession == s.window.total / 2)
        // An agent whose process runs but never wrote anything yet: a tab, no numbers.
        let started = AgentSummarizer.snapshot([], running: [RunningProcess(kind: .gemini, pid: 5, parent: 1, cwd: nil, started: When.now)], now: When.now, calendar: When.calendar)
        #expect(started.tabs == [.gemini] && started.window.isEmpty && started.running.count == 1)
        // Nothing at all.
        let none = AgentSummarizer.snapshot([], running: [], now: When.now, calendar: When.calendar)
        #expect(none.tools.isEmpty && none.tabs.isEmpty && none.days.count == AgentSnapshot.windowDays && none.window.isEmpty)
    }

    /// Midnight in Istanbul (21:00 UTC): an answer at 23:30 belongs to yesterday in every tab and in the summary, one at
    /// 00:30 to today; the time at work today starts at midnight.
    @Test func theDayBoundaryIsTheSameEverywhere() {
        // When.now is 15:00 in Istanbul; midnight was 15 hours ago.
        let before = 15.5, after = 14.5
        let claude = ledger(.claude, [event(before, "c1"), event(after, "c1", input: 7)])
        let codex = ledger(.codex, [event(before, "x1", model: "gpt-5-codex", input: 11), event(after, "x1", model: "gpt-5-codex", input: 13)])
        let s = AgentSummarizer.snapshot([claude, codex], running: [], now: When.now, calendar: When.calendar)
        #expect(s.tools[.claude]?.today.input == 7)
        #expect(s.tools[.codex]?.today.input == 13)
        #expect(s.today.input == 20)
        #expect(s.days[s.days.count - 2].tokens.input == 1011)
        #expect(s.tools[.claude]?.sessionsToday == 1 && s.sessionsToday == 2)
        // One hour of answers, of which half an hour after midnight: 30 minutes today, an hour... at most the span (1 h) in the window.
        #expect(s.tools[.claude]?.activeToday == 1800)
        #expect(s.tools[.claude]?.activeWindow == 3600)
        #expect(s.activeToday == 3600 && s.activeWindow == 7200)
        #expect(When.calendar.component(.hour, from: s.days.last!.start) == 0)
    }

    /// The time at work counts hours with answers, never the hours a session lay open.
    @Test func activeTimeIsHoursWithAnswers() {
        // Answers at 9:00 and 14:00 today (local): five hours apart, two hours with answers.
        let claude = ledger(.claude, [event(6, "c1"), event(1, "c1")])
        let s = AgentSummarizer.snapshot([claude], running: [], now: When.now, calendar: When.calendar)
        #expect(s.activeToday == 7200)
        // Two sessions side by side add up.
        let two = ledger(.claude, [event(1.2, "a"), event(1, "a"), event(1.2, "b"), event(1, "b")])
        let t = AgentSummarizer.snapshot([two], running: [], now: When.now, calendar: When.calendar)
        #expect(abs(t.activeToday - 2 * 720) < 0.001)
    }
}
