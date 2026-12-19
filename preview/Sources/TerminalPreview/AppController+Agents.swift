import AgentKit
import AgentPanelKit
import AppKit
import SettingsKit
import SplitKit
import ToolKit
import ToolMarks

/// The agents dashboard: one for the app, a pane at the right of the tab on screen. It moves to another tab when it is
/// opened there, and goes with the tab it is in.
enum AgentPane {
    static let id = PaneID("agents")
    /// Width it asks for when it opens; the divider changes it like any other.
    static let width: CGFloat = 372
}

extension AppController {
    /// The tab that holds the dashboard.
    var agentsTab: Tab? { tabs.first { $0.extras[AgentPane.id] != nil } }

    /// Made the first time it is opened; before that nothing reads the agents' files.
    private var dashboard: AgentDashboardController {
        if let agents { return agents }
        // Agent runs keep the index in memory: nothing of theirs is left on disk.
        let made = AgentDashboardController(options: AgentMonitor.Options(indexURL: agentRun ? nil : AgentMonitor.Options.standardIndexURL),
                                            theme: agentsTheme)
        made.monitor.onLog = { line in Task { @MainActor in Log.life("agents: \(line)") } }
        made.view.markImage = Self.agentMark
        // The tab chosen last, kept in the settings (`agentsTab`); choosing another one stores it.
        made.view.selectedTab = storedAgentsTab
        made.view.onTabChange = { [weak self] tab in
            guard let self, let stored = SettingsAgentsTab(rawValue: tab.rawValue) else { return }
            Log.life("agents: tab \(tab.rawValue)")
            settings.model.agentsTab = stored
        }
        agents = made
        return made
    }

    /// `ctl preview agents tab:NAME`: as a click on the tab.
    func chooseAgentsTab(_ name: String) {
        guard let view = agents?.view, let tab = DashboardTab(rawValue: name) else { return Log.life("agents: no tab \(name)") }
        view.choose(tab)
    }

    /// `ctl preview agents next|previous`: as → and ← in the dashboard.
    func stepAgentsTab(_ delta: Int) {
        guard let view = agents?.view else { return }
        view.choose(DashboardTabs.step(from: view.shownTab, by: delta, among: view.tabs))
    }

    /// The stored tab changed from elsewhere (a settings file): the dashboard follows, if it was made.
    func agentsTabChanged() {
        guard let view = agents?.view, view.selectedTab != storedAgentsTab else { return }
        view.selectedTab = storedAgentsTab
    }

    /// The tools lane's mark for each agent (`ToolMarks`), the same the tabs, the island and the capsule show; a template,
    /// tinted by the dashboard. Every `AgentKind` has a `ToolMark` of the same name (`AgentToolMarkTests`).
    static func agentMark(_ kind: AgentKind) -> NSImage? {
        ToolMark(rawValue: kind.rawValue).map { ToolMarkImage.make($0, size: 16) }
    }

    var agentsTheme: AgentPanelTheme {
        let theme = settings.model.theme
        return AgentPanelTheme(background: theme.background, foreground: theme.foreground, ansi: theme.ansi, isDark: theme.isDark,
                               increaseContrast: panel.sheet.increaseContrast)
    }

    func setUpAgents() {
        chrome.onAgents = { [weak self] in self?.toggleAgents() }
        chrome.agentsLabel = AgentPanelKitStrings.title
    }

    /// ⇧⌘A and the button: open in the tab on screen, or close it there.
    func toggleAgents() { setAgents(open: agentsTab == nil || agentsTab !== current) }

    /// Zembil's menu bar panel (its Agents tile) and the classic menu's Show Agents: the panel comes with it, and the
    /// dashboard opens on the tab chosen last (`agentsTab`), also when the view was made before a settings file brought
    /// another one. (The accounts no longer open it: their cards are in the settings window, feat/acct-settings.)
    func showAgents() {
        if !panel.wantShown { panel.show() }
        dashboard.view.selectedTab = storedAgentsTab
        setAgents(open: true)
    }

    /// The dashboard's tab as the settings keep it.
    var storedAgentsTab: DashboardTab { DashboardTab(rawValue: settings.model.agentsTab.rawValue) ?? .summary }

    func setAgents(open: Bool) {
        if open {
            guard let tab = current, tab.extras[AgentPane.id] == nil else { return }
            var trial = tab.tree
            trial.insert(AgentPane.id, at: .root(.right))
            let width = Double(max(1, tab.host.bounds.width))
            trial.setRatio(min(0.75, max(0.4, 1 - Double(AgentPane.width) / width)), at: .root)
            trial.focus(tab.tree.focused)
            guard tab.host.hasRoom(for: trial) else {
                Log.life("agents: no room in \(tab.id)")
                return NSSound.beep()
            }
            if let other = agentsTab { takeAgents(from: other) }
            // Its tabs start below the split's pane chrome, from SplitKit's own numbers.
            dashboard.view.stripTop = AgentDashboardView.stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: tab.host.paneContentInset)
            tab.extras[AgentPane.id] = dashboard.view
            editTree { $0 = trial }
            Log.life("agents: open in \(tab.id)")
        } else if let tab = agentsTab {
            takeAgents(from: tab)
            Log.life("agents: closed")
        }
        updateAgentsVisibility(panelOnScreen: isPanelOnScreen)
    }

    /// The dashboard of a restored tab, where it was (AppController+Restore): its view, ready for the tab's extras.
    func dashboardForRestore(in tab: Tab) -> NSView {
        dashboard.view.stripTop = AgentDashboardView.stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: tab.host.paneContentInset)
        return dashboard.view
    }

    private func takeAgents(from tab: Tab) {
        tab.extras[AgentPane.id] = nil
        if tab === current {
            editTree { $0.remove(AgentPane.id) }
        } else {
            tab.tree.remove(AgentPane.id)
            tab.show(animated: false)
        }
    }

    /// Watches the agents only while the dashboard can be seen: the panel on screen, its tab chosen, not zoomed away.
    func updateAgentsVisibility(panelOnScreen: Bool) {
        let tab = agentsTab
        let seen = panelOnScreen && tab != nil && tab === current && (tab?.tree.zoomed == nil || tab?.tree.zoomed == AgentPane.id)
        agents?.isVisible = seen
        if chrome.isAgentsOpen != (tab != nil && tab === current) { chrome.isAgentsOpen = tab != nil && tab === current }
    }

    func agentsThemeChanged() {
        agents?.view.theme = agentsTheme
    }

    /// For `ctl preview agents state`: counts only, never names.
    var agentsState: String {
        let s = agents?.snapshot
        return "open=\(agentsTab?.id ?? "-") visible=\(agents?.isVisible ?? false) agents=\(s?.agents.count ?? 0) sessions=\(s?.sessionsTotal ?? 0)"
            + " today=\(s?.sessionsToday ?? 0) running=\(s?.running.count ?? 0) days=\(s?.days.count ?? 0) models=\(s?.models.count ?? 0)"
            + " projects=\(s?.projects.count ?? 0) files=\(s?.progress.filesDone ?? 0)/\(s?.progress.filesTotal ?? 0) done=\(s?.progress.isFinished ?? false)"
            + " width=\(Int(agents?.view.frame.width ?? 0)) focused=\(current?.tree.focused.raw ?? "-")"
            + " tabs=\(agents?.view.tabs.map(\.rawValue).joined(separator: ",") ?? "-") tab=\(agents?.view.shownTab.rawValue ?? "-") chosen=\(settings.model.agentsTab.rawValue)"
            + " fit=\(agents?.view.tabFit ?? "-")"
    }
}
