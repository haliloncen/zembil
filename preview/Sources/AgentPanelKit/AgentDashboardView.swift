import AgentKit
import AppKit
import SwiftUI

/// The agents dashboard: a pane of the split layout, like a terminal. It shows what it is given; `AgentMonitor`
/// computes the numbers. Transparent: the sheet's theme background is its ground, glass only on the tab strip.
@MainActor
public final class AgentDashboardView: NSView {
    let model = DashboardModel()
    private let host: NSHostingView<DashboardContent>
    let strip = DashboardTabStrip()
    /// Room between the tabs and what scrolls under them.
    static let stripGap: CGFloat = 12
    /// Room above the tabs for the split's pane chrome. The dashboard starts 8 pt into its tile (`PanelMetrics.gridTop` −
    /// the tab capsule). The close mark takes presses down to 22 pt below the tile's top, and fix/v2-pane-chrome's reveal
    /// zone (where the pointer brings out the handle and the close mark) ends at 34 pt; the tabs start at 8 + 28 = 36 pt,
    /// clear of both, so aiming at a tab neither brings the chrome out nor lands on "close pane". The app sets it from
    /// SplitKit's numbers (`stripTop(belowChromeReaching: SplitHostView.paneChromeReach, from: host.paneContentInset)`); 28
    /// is that for the app's split, for a dashboard made without one (pictures), and `DashboardTabTests` holds it to SplitKit.
    public var stripTop: CGFloat = 28 { didSet { needsLayout = true } }

    /// Room between the pane chrome's reach and the tabs.
    public static let chromeClearance: CGFloat = 2

    /// Where the tabs start in a pane whose chrome reaches `reach` below its tile's top, when the dashboard's view starts
    /// `inset` below that top: `chromeClearance` under the chrome's reach.
    public static func stripTop(belowChromeReaching reach: CGFloat, from inset: CGFloat) -> CGFloat {
        max(0, reach + chromeClearance - inset)
    }

    /// Where the tabs end, from the dashboard's top (pictures of the strip alone).
    public var stripBottom: CGFloat { stripTop + DashboardTabStrip.height }

    /// Smallest useful width; the split's own minimum (20 columns) is near it.
    public static let minimumWidth: CGFloat = 190

    /// The terminal theme's colours; Increase Contrast and Reduce Transparency of the system are added here.
    public var theme: AgentPanelTheme {
        get { given }
        set {
            given = newValue
            readAccessibility()
        }
    }

    private var given = AgentPanelTheme.standard

    /// Marks for the agents from elsewhere (tool marks); nil or a nil image keeps the dashboard's own.
    public var markImage: ((AgentKind) -> NSImage?)? {
        didSet {
            model.markImage = markImage
            strip.markImage = markImage
        }
    }

    /// nil follows the system.
    public var reduceMotionOverride: Bool? { didSet { readAccessibility() } }

    // MARK: Tabs

    /// The tab somebody chose last; the app keeps it between launches. While its agent has nothing to show the summary is
    /// shown instead, and the choice stays, so the tab comes back with the agent. Setting it does not call `onTabChange`.
    public var selectedTab: DashboardTab {
        get { model.chosen }
        set { choose(newValue, notify: false) }
    }

    /// The tab on screen now.
    public var shownTab: DashboardTab { model.shown }

    /// Summary first, then each agent with something to show.
    public var tabs: [DashboardTab] { model.tabs }

    /// Somebody chose a tab (click, keys, VoiceOver, a row of the summary).
    public var onTabChange: ((DashboardTab) -> Void)?

    /// The summary compares the agents by today instead of the chart's days (pictures, `ctl`).
    public var summaryRangeIsToday: Bool {
        get { model.range == .today }
        set { model.range = newValue ? .today : .window }
    }

    /// The summary compares the agents by all time (for pictures).
    public var summaryRangeIsAllTime: Bool {
        get { model.range == .allTime }
        set { model.range = newValue ? .allTime : .window }
    }

    /// How the tabs fit the strip now: "labels", "marks" or "scrolls" (pictures, `ctl`).
    public var tabFit: String {
        strip.layoutSubtreeIfNeeded()
        return "\(strip.fit)"
    }

    /// Chooses a tab as a person would: it is shown and `onTabChange` hears of it.
    public func choose(_ tab: DashboardTab) { choose(tab, notify: true) }

    private func choose(_ tab: DashboardTab, notify: Bool) {
        let changed = tab != model.chosen
        model.chosen = tab
        refreshTabs()
        if changed, notify { onTabChange?(tab) }
    }

    private func refreshTabs() {
        let tabs = DashboardTabs.available(model.snapshot, keeping: model.chosen)
        if tabs != model.tabs { model.tabs = tabs }
        let running = Dictionary(grouping: model.snapshot?.running ?? [], by: \.kind).mapValues(\.count)
        strip.items = model.tabs.map { DashboardTabStrip.Item(tab: $0, running: $0.kind.flatMap { running[$0] } ?? 0) }
        strip.selected = model.shown
        updateNames()
    }

    /// Whether the strip shows the tabs' names at this width; when it does not, the agent's tab names its agent over the
    /// numbers.
    private func updateNames() {
        let shown = strip.fit(forWidth: bounds.width) == .labels
        if model.namesInStrip != shown { model.namesInStrip = shown }
    }

    /// ← and → move between the tabs while the dashboard has the keyboard (as in a tab list) and stop at the ends, as the
    /// panel's own tabs do; Home and End go to the first and the last.
    public override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
        guard flags.isEmpty, let tab = tab(forKey: event.keyCode) else { return super.keyDown(with: event) }
        strip.showsFocus = true
        if tab != model.shown { choose(tab) }
    }

    func tab(forKey code: UInt16) -> DashboardTab? {
        let tabs = model.tabs
        switch code {
        case 123: return DashboardTabs.step(from: model.shown, by: -1, among: tabs)
        case 124: return DashboardTabs.step(from: model.shown, by: 1, among: tabs)
        case 115: return tabs.first
        case 119: return tabs.last
        default: return nil
        }
    }

    public override func resignFirstResponder() -> Bool {
        strip.showsFocus = false
        return super.resignFirstResponder()
    }

    /// For pictures and tests (numbers and dates alike); otherwise numbers in the shown language's way (`AppLocale.numbers`)
    /// and dates with the user's region (`AppLocale.current`).
    public var locale: Locale {
        get { model.locale }
        set {
            model.locale = newValue
            model.dateLocale = newValue
        }
    }

    public private(set) var snapshot: AgentSnapshot?

    public init(theme: AgentPanelTheme = .standard) {
        given = theme
        model.theme = theme
        host = NSHostingView(rootView: DashboardContent(model: model))
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        wantsLayer = true
        host.sizingOptions = []
        host.safeAreaRegions = []
        addSubview(host)
        addSubview(strip)
        strip.theme = theme
        strip.onSelect = { [weak self] tab in
            guard let self else { return }
            if window?.firstResponder !== self { window?.makeFirstResponder(self) }
            choose(tab)
        }
        model.onChoose = { [weak self] tab in self?.choose(tab) }
        refreshTabs()
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AgentPanelKitStrings.accessibilityLabel)
        readAccessibility()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(accessibilityChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        let click = NSClickGestureRecognizer(target: self, action: #selector(clicked))
        click.delaysPrimaryMouseButtonEvents = false
        addGestureRecognizer(click)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    public override var isFlipped: Bool { true }

    public override func layout() {
        super.layout()
        strip.frame = CGRect(x: 0, y: stripTop, width: bounds.width, height: DashboardTabStrip.height)
        let top = stripTop + DashboardTabStrip.height + Self.stripGap
        host.frame = CGRect(x: 0, y: top, width: bounds.width, height: max(0, bounds.height - top))
        if model.width != bounds.width { model.width = bounds.width }
        updateNames()
    }

    /// The numbers to show. The monitor sends at most one per second, and none while hidden. Switching tabs reads nothing:
    /// every tab is in the snapshot.
    public func show(_ snapshot: AgentSnapshot) {
        guard snapshot != self.snapshot else { return }
        self.snapshot = snapshot
        model.snapshot = snapshot
        refreshTabs()
    }

    // MARK: Focus

    /// A pane takes the keyboard when clicked, so ⌘W closes it and the split shows it as the focused one.
    public override var acceptsFirstResponder: Bool { true }

    @objc private func clicked() {
        if window?.firstResponder !== self { window?.makeFirstResponder(self) }
        strip.showsFocus = false
    }

    /// The split dims panes without the focus; this one keeps more of its colour, it is read, not typed into.
    public override var alphaValue: CGFloat {
        get { asked }
        set {
            asked = newValue
            super.alphaValue = 1 - (1 - newValue) * 0.45
        }
    }

    private var asked: CGFloat = 1

    // MARK: Accessibility settings

    @objc private func accessibilityChanged() { readAccessibility() }

    private func readAccessibility() {
        let workspace = NSWorkspace.shared
        model.reduceMotion = reduceMotionOverride ?? workspace.accessibilityDisplayShouldReduceMotion
        var theme = given
        theme.increaseContrast = given.increaseContrast || workspace.accessibilityDisplayShouldIncreaseContrast
        theme.reduceTransparency = given.reduceTransparency || workspace.accessibilityDisplayShouldReduceTransparency
        if theme != model.theme { model.theme = theme }
        strip.theme = theme
        strip.reduceMotion = model.reduceMotion
    }

    // MARK: Pictures

    /// The view drawn into a bitmap without the window server (works off screen). Glass is not drawn this way.
    public func picture() -> NSBitmapImageRep? {
        layoutSubtreeIfNeeded()
        guard let rep = bitmapImageRepForCachingDisplay(in: bounds) else { return nil }
        cacheDisplay(in: bounds, to: rep)
        return rep
    }
}
