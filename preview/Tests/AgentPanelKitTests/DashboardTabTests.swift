import AgentKit
@testable import AgentPanelKit
import AppKit
import Foundation
import PanelKit
import SplitKit
import Testing

/// feat/v2-agent-tabs: "Summary" first, one tab per agent with something to show, the last choice kept, keys and VoiceOver
/// as in a tab list, and the strip folding to fit narrow panes.
@MainActor
@Suite struct DashboardTabTests {
    /// One agent's made-up numbers: `daily` tokens a day over the window (none when 0), sessions in the window, `older`
    /// tokens before it (all time only).
    static func tool(_ kind: AgentKind, daily: Int64, sessions: Int, running: Int = 0, older: Int64 = 0, now: Date = Date()) -> AgentSnapshot {
        var s = AgentSnapshot(date: now)
        let calendar = Calendar.current, today = calendar.startOfDay(for: now)
        s.days = (0 ..< AgentSnapshot.windowDays).map { i in
            let t = TokenCounts(input: daily / 4, output: daily / 4, cacheRead: daily / 2, cacheWrite: 0, messages: daily > 0 ? 1 : 0)
            return DayUsage(start: calendar.date(byAdding: .day, value: i - (AgentSnapshot.windowDays - 1), to: today)!, tokens: t, byAgent: daily > 0 ? [kind: t.total] : [:])
        }
        s.today = s.days.last!.tokens
        s.window = s.days.map(\.tokens).reduce(TokenCounts(), +)
        s.allTime = s.window + TokenCounts(input: older / 4, output: older / 4, cacheRead: older / 2, cacheWrite: 0, messages: older > 0 ? 1 : 0)
        s.sessionsToday = daily > 0 ? 1 : 0
        s.sessionsWindow = sessions
        s.sessionsTotal = sessions + 2
        s.activeToday = daily > 0 ? 1800 : 0
        s.activeWindow = Double(sessions) * 3600
        s.activeAllTime = s.activeWindow + 7200
        s.costToday = CostEstimate(dollars: Double(s.today.total) / 1000)
        s.costWindow = CostEstimate(dollars: Double(s.window.total) / 1000)
        s.costAllTime = CostEstimate(dollars: Double(s.allTime.total) / 1000)
        s.running = (0 ..< running).map { RunningSession(kind: kind, pid: Int32(10 + $0), folder: "demo", since: now.addingTimeInterval(-60), tokensToday: 0) }
        s.agents = [AgentPresence(kind: kind, sessions: s.sessionsTotal, windowTokens: s.window.total, running: running, hasTokens: kind != .cursor)]
        return s
    }

    /// Claude Code and Codex with work in the window, OpenCode with only older sessions, Cursor running without counts.
    static func snapshot() -> AgentSnapshot {
        AgentSummarizer.merge([.claude: tool(.claude, daily: 9000, sessions: 4, running: 2, older: 400_000), .codex: tool(.codex, daily: 1000, sessions: 2),
                               .opencode: tool(.opencode, daily: 0, sessions: 0, older: 40_000), .cursor: tool(.cursor, daily: 0, sessions: 0, running: 1)],
                              now: Date())
    }

    private func key(_ code: UInt16, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
                         characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code)!
    }

    /// Hears the keys the dashboard passes on (and keeps them from beeping).
    final class Sink: NSResponder {
        var keys: [UInt16] = []
        override func keyDown(with event: NSEvent) { keys.append(event.keyCode) }
    }

    /// feat/v2-agentranges: Today | 30 days | All time. Each choice compares the agents by its own numbers; for all time
    /// an agent whose work is all older than the window (OpenCode here) has a row too, without a link (it has no tab), so
    /// the rows add up to the totals above them.
    @Test func theSwitchHasThreeRangesAndEachComparesItsOwnNumbers() throws {
        let s = Self.snapshot()
        #expect(SummaryRange.allCases == [.today, .window, .allTime])
        #expect(RangeToggle.choices(days: s.days.count) == [AgentPanelKitStrings.today, AgentPanelKitStrings.days(30), AgentPanelKitStrings.allTime])
        #expect(DashboardModel().range == .window)
        #expect(CompareSection.kinds(s, range: .today) == s.tabs && CompareSection.kinds(s, range: .window) == s.tabs)
        #expect(s.tabs == [.claude, .codex, .cursor])
        #expect(CompareSection.kinds(s, range: .allTime) == [.claude, .codex, .opencode, .cursor])
        for range in SummaryRange.allCases {
            let kinds = CompareSection.kinds(s, range: range)
            #expect(kinds.compactMap { s.tools[$0]?.tokens(range) }.reduce(TokenCounts(), +) == s.tokens(range), "\(range)")
            #expect(kinds.compactMap { s.tools[$0]?.sessions(range) }.reduce(0, +) == s.sessions(range), "\(range)")
            #expect(abs(kinds.compactMap { s.tools[$0]?.cost(range).dollars }.reduce(0, +) - s.cost(range).dollars) < 1e-9, "\(range)")
        }
        #expect(s.allTime.total > s.window.total && s.window.total > s.today.total)
        // A row's amount and stats follow the range.
        let format = Format(locale: Locale(identifier: "en"))
        let claude = try #require(s.tools[.claude])
        let amounts = SummaryRange.allCases.map { AgentRow.words(kind: .claude, tool: claude, range: $0, share: 0.5, format: format).amount }
        #expect(amounts == [claude.today.total, claude.window.total, claude.allTime.total].map(format.tokens))
        #expect(AgentRow.stats(tool: claude, range: .allTime, format: format).hasPrefix(AgentPanelKitStrings.sessions(claude.sessionsTotal)))
        let cursor = try #require(s.tools[.cursor])
        #expect(AgentRow.stats(tool: cursor, range: .allTime, format: format).contains(format.hours(cursor.activeAllTime)))
    }

    @Test func onlyAgentsWithSomethingToShowGetATab() {
        let s = Self.snapshot()
        // OpenCode's sessions are all older than the window: no tab. Cursor has no counts but runs now: a tab.
        #expect(DashboardTabs.available(s) == [.summary, .tool(.claude), .tool(.codex), .tool(.cursor)])
        #expect(DashboardTabs.available(nil) == [.summary])
        // Claude Code's tab needs Claude Code's own work: the accounts are no longer in it (feat/acct-settings).
        let codexOnly = AgentSummarizer.merge([.codex: Self.tool(.codex, daily: 5, sessions: 1)], now: Date())
        #expect(DashboardTabs.available(codexOnly) == [.summary, .tool(.codex)])
    }

    @Test func theChoiceStaysWhileItsAgentIsAway() {
        let tabs: [DashboardTab] = [.summary, .tool(.claude)]
        #expect(DashboardTabs.shown(.tool(.claude), among: tabs) == .tool(.claude))
        #expect(DashboardTabs.shown(.tool(.gemini), among: tabs) == .summary)
        let view = AgentDashboardView()
        view.selectedTab = .tool(.gemini)
        view.show(Self.snapshot())
        #expect(view.shownTab == .summary && view.selectedTab == .tool(.gemini))
        // Gemini's work comes back: so does its tab.
        var later = Self.snapshot()
        later = AgentSummarizer.merge(later.tools.merging([.gemini: Self.tool(.gemini, daily: 50, sessions: 1)]) { a, _ in a }, now: Date())
        view.show(later)
        #expect(view.shownTab == .tool(.gemini))
        #expect(view.tabs == [.summary, .tool(.claude), .tool(.codex), .tool(.gemini), .tool(.cursor)])
    }

    @Test func stableNames() {
        #expect(DashboardTab.summary.rawValue == "summary")
        #expect(AgentKind.allCases.map { DashboardTab.tool($0).rawValue } == ["claude", "codex", "opencode", "gemini", "cursor"])
        for tab in [DashboardTab.summary] + AgentKind.allCases.map(DashboardTab.tool) { #expect(DashboardTab(rawValue: tab.rawValue) == tab) }
        #expect(DashboardTab(rawValue: "aider") == nil)
        #expect(DashboardTab.tool(.codex).title == "Codex")
    }

    /// As the panel's own tabs (`TabStripView`): the arrows stop at the ends, they do not go around.
    @Test func arrowsStopAtTheEndsHomeAndEndGoThere() {
        let view = AgentDashboardView()
        let sink = Sink()
        view.nextResponder = sink
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        view.show(Self.snapshot())
        #expect(view.shownTab == .summary)
        view.keyDown(with: key(124)) // →
        #expect(view.shownTab == .tool(.claude))
        view.keyDown(with: key(123)) // ←
        view.keyDown(with: key(123)) // ← at the first: stays
        #expect(view.shownTab == .summary)
        view.keyDown(with: key(119)) // End
        #expect(view.shownTab == .tool(.cursor))
        view.keyDown(with: key(124)) // → at the last: stays
        #expect(view.shownTab == .tool(.cursor))
        view.keyDown(with: key(115)) // Home
        #expect(view.shownTab == .summary)
        #expect(heard == [.tool(.claude), .summary, .tool(.cursor), .summary])
        #expect(DashboardTabs.step(from: .tool(.cursor), by: 1, among: view.tabs) == .tool(.cursor))
        #expect(DashboardTabs.step(from: .summary, by: -1, among: view.tabs) == .summary)
        // Arrows with modifiers belong to the app (⌘⌥ arrows move between panes); other keys pass on as well.
        view.keyDown(with: key(124, .command))
        view.keyDown(with: key(124, [.command, .option]))
        view.keyDown(with: key(0))
        #expect(view.shownTab == .summary && sink.keys == [124, 124, 0])
    }

    @Test func settingTheTabQuietlyChoosingItAloud() {
        let view = AgentDashboardView()
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        view.show(Self.snapshot())
        // As the app restores the stored tab: no echo back to the setting.
        view.selectedTab = .tool(.codex)
        #expect(view.shownTab == .tool(.codex) && heard.isEmpty)
        view.choose(.tool(.claude))
        view.choose(.tool(.claude))
        #expect(heard == [.tool(.claude)])
        // A row of the summary opens its agent's tab ("Details ›").
        view.choose(.summary)
        view.model.onChoose?(.tool(.cursor))
        #expect(view.shownTab == .tool(.cursor) && heard == [.tool(.claude), .summary, .tool(.cursor)])
    }

    /// The snapshot carries every agent's own numbers: a tab switch shows them and reads nothing.
    @Test func switchingTabsReadsNothing() {
        let view = AgentDashboardView()
        let s = Self.snapshot()
        view.show(s)
        for tab in view.tabs {
            view.choose(tab)
            #expect(view.snapshot == s && view.model.snapshot == s)
            if let kind = tab.kind { #expect(view.model.snapshot?.tools[kind] != nil) }
        }
    }

    @Test func theStripIsATabGroupForVoiceOver() throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 420, height: 600)
        view.show(Self.snapshot())
        view.selectedTab = .tool(.codex)
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        #expect(strip.isAccessibilityElement() && strip.accessibilityRole() == .tabGroup)
        let items = try #require(strip.accessibilityTabs() as? [TabItemView])
        #expect(items.map(\.tab) == [.summary, .tool(.claude), .tool(.codex), .tool(.cursor)])
        #expect(items.allSatisfy { $0.accessibilityRole() == .radioButton && $0.accessibilitySubrole() == .tabButtonSubrole })
        #expect(items.map { ($0.accessibilityValue() as? NSNumber)?.intValue } == [0, 0, 1, 0])
        #expect((strip.accessibilityValue() as? TabItemView)?.tab == .tool(.codex))
        // Running sessions are said with the name; the words are those on screen.
        #expect(items[1].accessibilityLabel() == "Claude Code, " + AgentPanelKitStrings.running(2))
        #expect(items[2].accessibilityLabel() == "Codex")
        #expect(items[0].accessibilityLabel() == AgentPanelKitStrings.summary)
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        #expect(items[3].accessibilityPerformPress())
        #expect(view.shownTab == .tool(.cursor) && heard == [.tool(.cursor)])
        #expect(items.map { $0.isAccessibilitySelected() } == [false, false, false, true])
    }

    @Test func tabsFoldBeforeAnyWordIsCut() {
        let labelled: [CGFloat] = [80, 110, 70, 90]
        #expect(TabFit.decide(labelled: labelled, mark: 30, room: 356, inset: 3) == .labels)
        // Words for every tab or for none: no fold keeps only the chosen one's (that one would move the others).
        #expect(TabFit.decide(labelled: labelled, mark: 30, room: 355, inset: 3) == .marks)
        #expect(TabFit.decide(labelled: labelled, mark: 30, room: 126, inset: 3) == .marks)
        #expect(TabFit.decide(labelled: labelled, mark: 30, room: 125, inset: 3) == .scrolls)
    }

    /// The checker's finding: in a fold that gave the chosen tab its words, a click grew that tab and moved the next one
    /// under the pointer. Choosing a tab now never moves any tab, at any width.
    @Test(arguments: [640.0, 440.0, 372.0, 300.0, 200.0])
    func aClickNeverMovesATab(width: Double) throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: width, height: 600)
        view.show(AgentSummarizer.merge(Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, Self.tool($0, daily: 100, sessions: 1)) }), now: Date()))
        view.layoutSubtreeIfNeeded()
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        let before = strip.itemViews.map(\.frame)
        for tab in [DashboardTab.tool(.codex), .tool(.gemini), .summary, .tool(.cursor)] {
            let target = try #require(strip.itemViews.first { $0.tab == tab })
            let pointer = CGPoint(x: target.frame.midX, y: target.frame.midY)
            view.choose(tab)
            view.layoutSubtreeIfNeeded()
            #expect(strip.itemViews.map(\.frame) == before, "\(width) \(tab.rawValue)")
            #expect(strip.itemViews.first { $0.frame.contains(pointer) }?.tab == tab, "\(width) \(tab.rawValue)")
        }
    }

    /// When the strip shows marks only, an agent's tab says whose numbers it shows (its heading); with names in the strip
    /// it does not repeat them.
    @Test func anAgentsTabIsNamedWhenTheStripShowsMarks() {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 372, height: 600)
        view.show(AgentSummarizer.merge(Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, Self.tool($0, daily: 100, sessions: 1)) }), now: Date()))
        view.layoutSubtreeIfNeeded()
        #expect(view.tabFit == "marks" && !view.model.namesInStrip)
        view.frame.size.width = 640
        view.layoutSubtreeIfNeeded()
        #expect(view.tabFit == "labels" && view.model.namesInStrip)
        // Two agents fit with their names at the opening width.
        let two = AgentDashboardView()
        two.frame = CGRect(x: 0, y: 0, width: 372, height: 600)
        two.show(AgentSummarizer.merge([.claude: Self.tool(.claude, daily: 100, sessions: 1), .codex: Self.tool(.codex, daily: 100, sessions: 1)], now: Date()))
        two.layoutSubtreeIfNeeded()
        #expect(two.tabFit == "labels" && two.model.namesInStrip)
    }

    @Test func theStripFitsWideAndNarrowPanes() throws {
        var fits: [String] = []
        for width in [640.0, 420.0, 200.0, 150.0] {
            let view = AgentDashboardView()
            view.frame = CGRect(x: 0, y: 0, width: width, height: 600)
            view.show(AgentSummarizer.merge(Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, Self.tool($0, daily: 100, sessions: 1)) }), now: Date()))
            view.selectedTab = .tool(.opencode)
            view.layoutSubtreeIfNeeded()
            fits.append(view.tabFit)
            let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
            // Never wider than the pane, and the chosen tab is always in sight.
            #expect(strip.capsuleWidth <= width + 0.5)
            let chosen = try #require(strip.itemViews.first { $0.isChosen })
            let seen = chosen.convert(chosen.bounds, to: strip)
            #expect(seen.minX >= -0.5 && seen.maxX <= strip.capsuleWidth + 0.5, "\(width): \(seen)")
            // Words are shown whole or not at all.
            for item in strip.itemViews where item.showsLabel { #expect(item.frame.width >= item.labelledWidth - 0.5) }
        }
        #expect(fits == ["labels", "marks", "marks", "scrolls"])
    }

    /// Scrolling tabs fade at the end where more of them wait; the first and the last tab bring their end into sight.
    @Test func scrollingTabsShowWhereMoreWait() throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 150, height: 600)
        view.show(AgentSummarizer.merge(Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, Self.tool($0, daily: 100, sessions: 1)) }), now: Date()))
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        view.selectedTab = .summary
        view.layoutSubtreeIfNeeded()
        #expect(view.tabFit == "scrolls")
        #expect(strip.fadedEnds == (false, true))
        view.selectedTab = .tool(.cursor)
        view.layoutSubtreeIfNeeded()
        #expect(strip.fadedEnds == (true, false))
        view.frame.size.width = 640
        view.layoutSubtreeIfNeeded()
        #expect(view.tabFit == "labels" && strip.fadedEnds == (false, false))
    }

    /// The split's pane chrome: the close mark takes presses down to 22 pt below the pane's tile top, and fix/v2-pane-chrome
    /// brings the handle and the close mark out while the pointer is within 34 pt of the top (its `zone.bottom`). The
    /// dashboard starts `gridTop − chromeInset − chromeHeight` (8 pt) into the tile. Tabs inside either would make the
    /// chrome pop up while aiming at a tab, with "close pane" 2 pt away. SplitKit's own number since the lanes met (pack9).
    static var paneChromeReach: CGFloat { SplitHostView.paneChromeReach }

    @Test func theTabsAreBelowThePaneChrome() throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 357, height: 600)
        view.show(Self.snapshot())
        view.layoutSubtreeIfNeeded()
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        let bleed = PanelMetrics.gridTop - PanelMetrics.chromeInset - PanelMetrics.chromeHeight
        #expect(bleed == 8)
        // Below the reveal zone, with room to spare.
        #expect(bleed + strip.frame.minY >= Self.paneChromeReach + 2)
        // The default is what the app sets from SplitKit's numbers: a chrome that grows moves the tabs down with it.
        #expect(view.stripTop == AgentDashboardView.stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: bleed))
        #expect(SplitHostView.paneChromeReach >= SplitHostView.paneChromeDepth)
        #expect(view.stripBottom == strip.frame.maxY)
        // The content starts below the tabs.
        let content = try #require(view.subviews.first { !($0 is DashboardTabStrip) })
        #expect(content.frame.minY >= strip.frame.maxY)
    }

    @Test func theLensStandsStillWithoutAMove() throws {
        let view = AgentDashboardView()
        view.reduceMotionOverride = true
        view.frame = CGRect(x: 0, y: 0, width: 420, height: 600)
        view.show(Self.snapshot())
        view.layoutSubtreeIfNeeded()
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        view.choose(.tool(.codex))
        view.layoutSubtreeIfNeeded()
        let chosen = try #require(strip.itemViews.first { $0.isChosen })
        // Reduce Motion: the lens is in its place at once, and nothing ticks.
        #expect(abs(strip.lensFrame.minX - chosen.frame.minX) < 0.5 && abs(strip.lensFrame.width - chosen.frame.width) < 0.5)
        #expect(!strip.isLensMoving)
        // A spring comes to rest: the display link stops there.
        var spring = SpringValue()
        spring.jump(to: 0)
        spring.target = 120
        var steps = 0
        while !spring.isSettled, steps < 600 { spring.step(1.0 / 120); steps += 1 }
        #expect(spring.isSettled && steps < 120, "\(steps) steps")
    }
    /// Reduce Transparency: the capsule and the lens stand without glass (their own bodies), and come back to glass.
    @Test func reduceTransparencyDrawsNoGlass() throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 640, height: 600)
        view.reduceMotionOverride = true
        view.show(Self.snapshot())
        view.selectedTab = .tool(.codex)
        view.layoutSubtreeIfNeeded()
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        let glassBefore = strip.usesGlass
        var theme = view.theme
        theme.reduceTransparency = true
        view.theme = theme
        view.layoutSubtreeIfNeeded()
        #expect(!strip.usesGlass)
        #expect(strip.subviews.filter { $0 is NSGlassEffectView && !$0.isHidden }.isEmpty)
        let chosen = try #require(strip.itemViews.first { $0.isChosen })
        #expect(abs(strip.lensFrame.minX - chosen.frame.minX) < 0.5 && abs(strip.lensFrame.width - chosen.frame.width) < 0.5)
        theme.reduceTransparency = false
        view.theme = theme
        view.layoutSubtreeIfNeeded()
        // The system's own setting may still ask for it.
        #expect(strip.usesGlass == glassBefore)
        if strip.usesGlass { #expect(strip.subviews.contains { $0 is NSGlassEffectView && !$0.isHidden }) }
    }

    /// A session that starts or ends changes only its tab's dot: the tabs stay the same views, the pointer's highlight
    /// stays where it is.
    @Test func aRunningCountKeepsTheTabsAndThePointer() throws {
        let view = AgentDashboardView()
        view.frame = CGRect(x: 0, y: 0, width: 640, height: 600)
        view.show(Self.snapshot())
        view.layoutSubtreeIfNeeded()
        let strip = try #require(view.subviews.compactMap { $0 as? DashboardTabStrip }.first)
        let views = strip.itemViews
        let codex = try #require(views.first { $0.tab == .tool(.codex) })
        strip.pointer(at: codex.convert(CGPoint(x: codex.bounds.midX, y: codex.bounds.midY), to: strip))
        #expect(strip.hovered == views.firstIndex { $0 === codex })
        let later = AgentSummarizer.merge([.claude: Self.tool(.claude, daily: 9000, sessions: 4, running: 1), .codex: Self.tool(.codex, daily: 1000, sessions: 2, running: 1),
                                           .opencode: Self.tool(.opencode, daily: 0, sessions: 0), .cursor: Self.tool(.cursor, daily: 0, sessions: 0, running: 1)],
                                          now: Date())
        view.show(later)
        #expect(strip.itemViews.count == views.count && zip(strip.itemViews, views).allSatisfy { $0 === $1 })
        #expect(strip.hovered == views.firstIndex { $0 === codex })
        #expect(codex.running == 1 && codex.accessibilityLabel() == "Codex, " + AgentPanelKitStrings.running(1))
        // A new agent's tab is a real change: the tabs are made again.
        view.show(AgentSummarizer.merge(later.tools.merging([.gemini: Self.tool(.gemini, daily: 50, sessions: 1)]) { a, _ in a }, now: Date()))
        #expect(strip.itemViews.count == views.count + 1 && strip.hovered == nil)
    }

    /// The stored tab is there from the first frame: while the first scan runs it waits in its place (under the progress
    /// line) instead of the summary showing first and the tab jumping in later; after the scan an agent without anything
    /// to show gives way to the summary, and the choice stays.
    @Test func theStoredTabWaitsForTheFirstScan() {
        let view = AgentDashboardView()
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        view.selectedTab = .tool(.codex)
        #expect(view.shownTab == .tool(.codex) && view.tabs == [.summary, .tool(.codex)])
        let claude = Self.tool(.claude, daily: 900, sessions: 2)
        let reading = AgentSummarizer.merge([.claude: claude], now: Date(), progress: ScanProgress(filesDone: 3, filesTotal: 40))
        view.show(reading)
        #expect(view.shownTab == .tool(.codex) && view.tabs == [.summary, .tool(.claude), .tool(.codex)])
        // Read to the end, no Codex files: the summary, the choice kept.
        view.show(AgentSummarizer.merge([.claude: claude], now: Date()))
        #expect(view.shownTab == .summary && view.selectedTab == .tool(.codex) && view.tabs == [.summary, .tool(.claude)])
        // Codex's files come: its tab again.
        view.show(AgentSummarizer.merge([.claude: claude, .codex: Self.tool(.codex, daily: 10, sessions: 1)], now: Date()))
        #expect(view.shownTab == .tool(.codex))
        #expect(heard.isEmpty)
        // The summary chosen: nothing is kept for it.
        #expect(DashboardTabs.available(nil, keeping: .summary) == [.summary])
        #expect(DashboardTabs.available(reading, keeping: .tool(.gemini)) == [.summary, .tool(.claude), .tool(.gemini)])
    }
}
