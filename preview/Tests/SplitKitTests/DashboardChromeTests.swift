import AgentKit
@testable import AgentPanelKit
import AppKit
import Testing
@testable import PanelKit
@testable import SplitKit

/// pack9's seam between feat/v2-agent-tabs and fix/v2-pane-chrome: the real dashboard, with its tabs, as a pane of a real
/// split. No tab meets the chrome's strip (where a press takes the pane in hand or closes it), and none lies in the zone
/// that brings the chrome out, wherever the dashboard sits: the top row (8 pt of bleed above its view), a lower row (the
/// padding), and beside a divider.
@MainActor
@Suite("Agents dashboard below the pane chrome", .serialized)
struct DashboardChromeTests {
    /// One agent's made-up numbers over the chart's days.
    static func tool(_ kind: AgentKind, daily: Int64, sessions: Int, running: Int = 0, now: Date = Date()) -> AgentSnapshot {
        var s = AgentSnapshot(date: now)
        let calendar = Calendar.current, today = calendar.startOfDay(for: now)
        s.days = (0 ..< AgentSnapshot.windowDays).map { i in
            let t = TokenCounts(input: daily / 4, output: daily / 4, cacheRead: daily / 2, cacheWrite: 0, messages: daily > 0 ? 1 : 0)
            return DayUsage(start: calendar.date(byAdding: .day, value: i - (AgentSnapshot.windowDays - 1), to: today)!, tokens: t, byAgent: daily > 0 ? [kind: t.total] : [:])
        }
        s.today = s.days.last!.tokens
        s.window = s.days.map(\.tokens).reduce(TokenCounts(), +)
        s.sessionsWindow = sessions
        s.sessionsTotal = sessions + 2
        s.running = (0 ..< running).map { RunningSession(kind: kind, pid: Int32(10 + $0), folder: "demo", since: now.addingTimeInterval(-60), tokensToday: 0) }
        s.agents = [AgentPresence(kind: kind, sessions: s.sessionsTotal, windowTokens: s.window.total, running: running, hasTokens: kind != .cursor)]
        return s
    }

    /// Every agent with work, so the strip has all six tabs.
    static func snapshot() -> AgentSnapshot {
        AgentSummarizer.merge(Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, tool($0, daily: 1000, sessions: 2, running: $0 == .claude ? 1 : 0)) }),
                              now: Date())
    }

    /// The layouts and the dashboard's place in each: right of a pane (top row), under one (lower row), the lower right of three.
    nonisolated static let places: [(PaneRig.Layout, String)] = [(.pair, "b"), (.stacked, "b"), (.trio, "b"), (.trio, "c")]

    private func check(_ rig: PaneRig, _ pane: PaneID, _ dashboard: AgentDashboardView, _ label: String) throws {
        rig.root.layoutSubtreeIfNeeded()
        rig.host.layoutSubtreeIfNeeded()
        dashboard.layoutSubtreeIfNeeded()
        let geometry = try #require(rig.host.controls.geometry(of: pane), "\(label): no chrome")
        let tabs = dashboard.strip.itemViews
        #expect(tabs.count == 1 + AgentKind.allCases.count, "\(label): \(tabs.count) tabs")
        for tab in tabs {
            let frame = tab.convert(tab.bounds, to: rig.host)
            #expect(frame.width > 0 && frame.height > 0, "\(label): \(tab.tab) is not shown")
            // Not one point of a tab under the strip that takes presses.
            #expect(!frame.intersects(geometry.strip), "\(label): \(tab.tab) \(frame) meets the chrome's strip \(geometry.strip)")
            // And below the zone that brings the chrome out: aiming at a tab leaves the chrome closed.
            #expect(frame.minY >= geometry.zone.maxY, "\(label): \(tab.tab) \(frame) starts in the chrome's zone \(geometry.zone)")
            // The pointer over a tab is the dashboard's: the split claims nothing there, and a press goes to the tab.
            let middle = rig.host.convert(CGPoint(x: frame.midX, y: frame.midY), to: nil)
            #expect(!rig.host.claimsPointer(atWindowPoint: middle), "\(label): the chrome claims \(tab.tab)")
            #expect(rig.pointer.hit(at: middle).map { $0.isDescendant(of: dashboard) } == true, "\(label): a press on \(tab.tab) misses the dashboard")
        }
    }

    /// As the app opens it: the tabs' place from SplitKit's numbers and the host's inset.
    @Test(arguments: 0 ..< places.count) func asTheAppPlacesIt(_ index: Int) throws {
        let (layout, name) = Self.places[index]
        let pane = PaneID(name)
        let dashboard = AgentDashboardView()
        dashboard.reduceMotionOverride = true
        let rig = PaneRig(layout, contents: [pane: dashboard])
        dashboard.stripTop = AgentDashboardView.stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: rig.host.paneContentInset)
        dashboard.show(Self.snapshot())
        try check(rig, pane, dashboard, "\(layout.rawValue)/\(pane.raw)")
    }

    /// A dashboard left at its default (pictures, demos) is clear of the chrome too.
    @Test func theDefaultIsClearToo() throws {
        let dashboard = AgentDashboardView()
        dashboard.reduceMotionOverride = true
        let rig = PaneRig(.pair, contents: [PaneID("b"): dashboard])
        dashboard.show(Self.snapshot())
        try check(rig, PaneID("b"), dashboard, "default")
    }

    /// The pointer resting on a tab of the top-row dashboard never brings its chrome out.
    @Test func aimingAtATabLeavesTheChromeClosed() throws {
        let dashboard = AgentDashboardView()
        dashboard.reduceMotionOverride = true
        let rig = PaneRig(.pair, contents: [PaneID("b"): dashboard])
        dashboard.stripTop = AgentDashboardView.stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: rig.host.paneContentInset)
        dashboard.show(Self.snapshot())
        rig.root.layoutSubtreeIfNeeded()
        dashboard.layoutSubtreeIfNeeded()
        // The tab nearest the middle, where the chrome is.
        let mid = rig.tile(rig.b).midX
        let tab = try #require(dashboard.strip.itemViews.min { abs($0.convert($0.bounds, to: rig.host).midX - mid) < abs($1.convert($1.bounds, to: rig.host).midX - mid) })
        let frame = tab.convert(tab.bounds, to: rig.host)
        rig.pointer.move(to: rig.host.convert(CGPoint(x: frame.midX, y: frame.minY + 1), to: nil))
        rig.step(0.6)
        #expect(rig.chrome(rig.b) == (0, 0))
    }
}
