import AppKit
import EngineKit
import PanelKit
import SessionKit
import SplitKit
import ToolKit

/// One shell with its surface, plus what it has to say outside its grid.
@MainActor
final class Pane {
    /// Stable for life, also when the pane moves to another tab; the island addresses panes by it.
    let id: PaneID
    let engine: EngineTab
    let opened: TimeInterval
    var activity = TabActivity()
    /// What the island last got from us, so it hears only about changes.
    var announced: TabActivity.Display = .quiet
    var announcedName: String?
    /// The tool at work in it (`ToolKit`), fed with the same events.
    var tool = ToolSense()
    var announcedTool: ToolReading?

    init(id: PaneID, engine: EngineTab, opened: TimeInterval) {
        self.id = id
        self.engine = engine
        self.opened = opened
        // Known before the shell says it: the title and the next split need it at once.
        activity.handle(.workingDirectory(host: nil, path: engine.launch.workingDirectory), now: opened, visible: true)
    }

    /// The shell's folder, when it still exists.
    var folder: String? {
        let path = engine.workingDirectory ?? engine.launch.workingDirectory
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue ? path : nil
    }
}

/// A tab: an arrangement of panes and the view that shows it. Every tab has its own view, so a pane that changes tabs
/// moves from one to the other with its shell and scrollback.
@MainActor
final class Tab {
    let id: String
    let host = SplitHostView(frame: CGRect(x: 0, y: 0, width: 800, height: 480))
    var tree: SplitTree {
        didSet { if panes[tree.focused] != nil { lastShell = tree.focused } }
    }
    /// The shell that had the focus last, for while the dashboard has it.
    private var lastShell: PaneID?
    /// Given by the user; wins over every automatic title until the tab closes.
    var name: String?
    private(set) var panes: [PaneID: Pane]
    /// Panes that are not shells: the agents dashboard. In the tree like the others, never counted as shells.
    var extras: [PaneID: NSView] = [:]

    init(id: String, pane: Pane) {
        self.id = id
        tree = SplitTree(pane.id)
        panes = [pane.id: pane]
        lastShell = pane.id
        // The grid starts 8 pt below the tab capsule; the sheet's other margins are its own.
        host.bleed = NSEdgeInsets(top: PanelMetrics.gridTop - PanelMetrics.chromeInset - PanelMetrics.chromeHeight, left: PanelMetrics.sidePad,
                                  bottom: PanelMetrics.gridBottom, right: PanelMetrics.sidePad)
    }

    /// The pane with the keyboard; nil while the dashboard has it.
    var focused: Pane? { panes[tree.focused] }
    /// The shell the tab is about, for its title, its tool, its card and the folder of the next shell: the focused one, and
    /// while the dashboard has the focus, the shell it came from.
    var shell: Pane? { tree.focus(among: Set(panes.keys), last: lastShell).flatMap { panes[$0] } }
    var ordered: [Pane] { tree.panes.compactMap { panes[$0] } }
    /// The panes one can see when this tab is on screen.
    var visible: [Pane] { tree.zoomed.flatMap { panes[$0] }.map { [$0] } ?? ordered }

    func add(_ new: [Pane]) { new.forEach { panes[$0.id] = $0 } }

    @discardableResult
    func take(_ id: PaneID) -> Pane? { panes.removeValue(forKey: id) }

    /// Shows the tree as it is now.
    func show(animated: Bool) { host.show(tree, views: panes.mapValues { $0.engine.view }.merging(extras) { shell, _ in shell }, animated: animated) }

    /// Every pane of the tree: the shells and the extras.
    var paneIDs: Set<PaneID> { Set(panes.keys).union(extras.keys) }

    /// Takes the extras of a tab that joins this one.
    func takeExtras(of other: Tab) {
        extras.merge(other.extras) { mine, _ in mine }
        other.extras = [:]
    }

    /// The state that matters most among the panes.
    var display: TabActivity.Display { ordered.map(\.display).min { $0.rank < $1.rank } ?? .quiet }
    var unread: Bool { ordered.contains { $0.activity.unread } }
}

extension TabActivity.Display {
    var rank: Int {
        switch self {
        case .waiting: 0
        case .failed: 1
        case .busy: 2
        case .done: 3
        case .quiet: 4
        }
    }
}

/// Holds every tab at the full grid size. Hidden tabs stay mounted: they keep their shells, grid sizes and scrollback,
/// and libghostty frees their GPU memory.
final class TabHostView: NSView {
    override func layout() {
        super.layout()
        subviews.forEach { $0.frame = bounds }
    }

    /// Handles and dividers of a tab reach into the sheet's margins, beyond this view.
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview else { return nil }
        let inside = convert(point, from: superview)
        for view in subviews.reversed() where !view.isHidden {
            if let hit = view.hitTest(inside) { return hit }
        }
        return nil
    }

    func add(_ view: NSView) {
        view.frame = bounds
        addSubview(view)
    }
}
