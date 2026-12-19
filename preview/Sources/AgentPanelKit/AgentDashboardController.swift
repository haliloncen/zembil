import AgentKit
import AppKit

/// One dashboard and its monitor. The app says when the dashboard can be seen; only then are files watched and
/// numbers sent, at most once a second. Hidden, nothing runs.
@MainActor
public final class AgentDashboardController {
    public let view: AgentDashboardView
    public let monitor: AgentMonitor

    /// True while the dashboard is on screen: in the current tab of a shown panel.
    public var isVisible = false {
        didSet {
            guard isVisible != oldValue else { return }
            monitor.setActive(isVisible)
        }
    }

    /// The latest numbers, also when they came while hidden (they do not: the monitor is quiet then).
    public var snapshot: AgentSnapshot? { view.snapshot }

    /// `indexURL` nil keeps the index in memory (agent runs and tests); the app passes
    /// `AgentMonitor.Options.standardIndexURL`.
    public init(options: AgentMonitor.Options = AgentMonitor.Options(), theme: AgentPanelTheme = .standard) {
        view = AgentDashboardView(theme: theme)
        monitor = AgentMonitor(options: options)
        monitor.onSnapshot = { [weak self] snapshot in
            guard let self, self.isVisible else { return }
            self.view.show(snapshot)
        }
    }

    /// Reads again what changed (for the control channel).
    public func refresh() { monitor.refresh() }
}
