import AgentKit
@testable import AgentPanelKit
import AppKit
import Foundation
import Testing

/// pack9: Zembil's menu bar panel (its Agents tile) and the classic menu open the dashboard on the tab chosen last. What the
/// app does with the view (`AppController.showAgents()`, and `agentsTabChanged` when a settings file brings another tab):
/// it sets `selectedTab` before the dashboard shows, which never calls `onTabChange`. (The accounts opened it on Claude
/// Code's tab until feat/acct-settings moved their cards to the settings window.)
@MainActor
@Suite struct OpenOnTabTests {
    private static func reading() -> AgentSnapshot {
        AgentSummarizer.merge([.claude: DashboardTabTests.tool(.claude, daily: 900, sessions: 2),
                               .codex: DashboardTabTests.tool(.codex, daily: 300, sessions: 1)], now: Date())
    }

    /// The tab was left on Codex, the dashboard closed and opened again (by the tile): Codex, not the Summary.
    @Test func theTileOpensTheStoredTab() {
        let view = AgentDashboardView()
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        view.show(Self.reading())
        view.choose(.tool(.codex))
        #expect(heard == [.tool(.codex)])
        // Something else showed meanwhile (a settings file's tab), then the tile opens it with the stored choice.
        view.selectedTab = .tool(.claude)
        view.selectedTab = .tool(.codex)
        #expect(view.shownTab == .tool(.codex))
        #expect(heard == [.tool(.codex)], "opening on a tab is no choice of the user's")
    }

    /// A tab set from outside (a settings file's) shows and stores nothing; the stored Summary stays the tile's.
    @Test func aTabSetFromOutsideIsNotStored() {
        let view = AgentDashboardView()
        var heard: [DashboardTab] = []
        view.onTabChange = { heard.append($0) }
        view.show(Self.reading())
        view.selectedTab = .tool(.claude)
        #expect(view.shownTab == .tool(.claude))
        view.selectedTab = .summary
        #expect(view.shownTab == .summary)
        #expect(heard.isEmpty)
    }
}
