import AgentKit
import AppKit

/// A tab of the dashboard: every agent together, or one agent alone.
public enum DashboardTab: Hashable, Sendable {
    case summary
    case tool(AgentKind)

    /// Stable names for the stored setting and settings files: "summary", or the agent's own ("claude", "codex" …).
    public var rawValue: String {
        switch self {
        // Stored names, never shown. l10n-scan: off
        case .summary: "summary"
        // l10n-scan: on
        case let .tool(kind): kind.rawValue
        }
    }

    public init?(rawValue: String) {
        if rawValue == DashboardTab.summary.rawValue {
            self = .summary
        } else if let kind = AgentKind(rawValue: rawValue) {
            self = .tool(kind)
        } else {
            return nil
        }
    }

    public var kind: AgentKind? {
        if case let .tool(kind) = self { kind } else { nil }
    }

    /// The words on the tab: "Summary", or the agent's product name.
    public var title: String {
        switch self {
        case .summary: AgentPanelKitStrings.summary
        case let .tool(kind): kind.name
        }
    }
}

/// Which tabs there are and how a key moves between them.
public enum DashboardTabs {
    /// "Summary" first, then each agent with something in the window or running now, in `AgentKind` order. While the first
    /// scan runs (or before the first numbers), the chosen agent's tab is kept in its place even before its files are read,
    /// so the dashboard opens on the stored tab instead of showing the summary first and jumping later; `scanning` says so.
    /// (Claude Code's tab no longer stands for the accounts: their cards are in the settings window, feat/acct-settings.)
    public static func available(_ snapshot: AgentSnapshot?, keeping chosen: DashboardTab = .summary) -> [DashboardTab] {
        var kinds = snapshot?.tabs ?? []
        if let kind = chosen.kind, scanning(snapshot), !kinds.contains(kind) { kinds.append(kind) }
        let order = AgentKind.allCases
        kinds.sort { (order.firstIndex(of: $0) ?? 0) < (order.firstIndex(of: $1) ?? 0) }
        return [.summary] + kinds.map(DashboardTab.tool)
    }

    /// Before the first numbers, or while the first scan reads the files.
    public static func scanning(_ snapshot: AgentSnapshot?) -> Bool {
        snapshot.map { !$0.progress.isFinished } ?? true
    }

    /// The tab that is shown: the one chosen while it exists, else the summary. The choice itself is kept, so the tab comes
    /// back when its agent does.
    public static func shown(_ chosen: DashboardTab, among tabs: [DashboardTab]) -> DashboardTab {
        tabs.contains(chosen) ? chosen : .summary
    }

    /// One step left or right; it stops at the ends, as the panel's own tabs do (`TabStripView`).
    public static func step(from tab: DashboardTab, by delta: Int, among tabs: [DashboardTab]) -> DashboardTab {
        guard !tabs.isEmpty else { return .summary }
        let at = tabs.firstIndex(of: tab) ?? 0
        return tabs[min(tabs.count - 1, max(0, at + delta))]
    }
}

/// How the tabs fit the strip: every tab with its words, marks only, or marks that scroll. Decided from measured widths,
/// so that no word is cut in any language. The fold depends on the tabs and the width only, never on which tab is chosen:
/// choosing a tab never moves another one (under the pointer).
enum TabFit: Equatable {
    case labels, marks, scrolls

    /// - Parameters:
    ///   - labelled: the width of each tab with its words; `mark`: the width of a tab with its mark only.
    ///   - room: the strip's width; `inset`: room inside the capsule at each end.
    static func decide(labelled: [CGFloat], mark: CGFloat, room: CGFloat, inset: CGFloat) -> TabFit {
        let inner = room - 2 * inset
        if labelled.reduce(0, +) <= inner { return .labels }
        if mark * CGFloat(labelled.count) <= inner { return .marks }
        return .scrolls
    }
}
