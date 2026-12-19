import AccountViewKit
import AppKit
import Observation
import PanelKit
import SwiftUI

/// Sizes of the settings window (docs/v2/settingswindow.md, "Window").
public enum SettingsWindowMetrics {
    /// What it opens at the first time; afterwards at the size it was left at.
    public static let defaultSize = CGSize(width: 820, height: 600)
    /// The sidebar whole, and a pane in which the re-laid-out sections still stand in one column.
    public static let minimumSize = CGSize(width: 660, height: 460)
    /// Wider than this a pane's lines grow too long to read; taller is the screen's business.
    public static let maximumSize = CGSize(width: 1180, height: 1600)

    /// The sidebar's glass card and its margin to the window's edges.
    static let sidebar: CGFloat = 214
    static let inset: CGFloat = 8
    /// The title bar's strip: the window's buttons over the sidebar, the section's name over the pane.
    static let titleBar: CGFloat = 52
    static let panePadding: CGFloat = 28
    /// The page fades out over this much at its top and bottom edges.
    static let fade: CGFloat = 12
    /// A pane wider than this centres its column.
    static let widestColumn: CGFloat = 780
    /// From this content width the re-laid-out sections put two columns side by side.
    static let twoColumns: CGFloat = 520
    /// From this content width the Claude accounts' cards stand two side by side (feat/acct-settings): the pane's width at
    /// the size the window opens at. A card is then 270 pt, room for its longest line in every shipped language (French's
    /// "Semaine · réinitialisation lun. 16:00"); at 520 (255 pt cards) it would be cut.
    static let cardColumns: CGFloat = 550

    /// The pane's content width in a window of this width.
    static func contentWidth(window width: CGFloat) -> CGFloat {
        min(widestColumn, width - sidebar - 2 * panePadding)
    }

    /// Where the pane's room begins: the sidebar's glass card ends `inset` before its strip does.
    static var paneLeading: CGFloat { sidebar - inset }

    /// The left edge of the pane's column in a window of this width, from the window's left edge: centred between the
    /// sidebar card's edge and the window's, as much air on either side (before, centred in the strip after the sidebar,
    /// it stood `inset` further from the card than from the window's edge).
    static func columnLeft(window width: CGFloat) -> CGFloat {
        ((paneLeading + width - contentWidth(window: width)) / 2).rounded(.down)
    }

    /// The column's left edge from the pane's (`paneLeading`). The title, the page and the foot's card all stand there,
    /// whatever the scroll view's clip has: with a mouse (or "Show scroll bars: Always") the page's scroller is a legacy
    /// one, which takes its width (17 pt) from the clip while the page scrolls. It stands in the column's right margin,
    /// never narrower than 32 pt. Centred in the clip instead, the column moved half a scroller left of its title and the
    /// foot's card whenever the page scrolled, and back when it no longer did.
    static func columnInset(window width: CGFloat) -> CGFloat { columnLeft(window: width) - paneLeading }

    /// The pane's top fade after the page has scrolled by `offset`: none at rest, so the first caption is never dimmed;
    /// the whole fade from `fade` points on.
    static func topFade(scrolledBy offset: CGFloat) -> CGFloat { min(fade, max(0, offset.rounded())) }
}

/// What the AppKit side and the SwiftUI side of the window share, beside the surface's own state.
@MainActor
@Observable
final class WindowState {
    var section = SettingsWindowSection.appearance {
        // Told twice, see `SettingsModel.changed`.
        didSet {
            guard section != oldValue else { return }
            _$observationRegistrar.withMutation(of: self, keyPath: \.section) {}
            onSection?(section, !isProgrammatic)
        }
    }

    /// The pane's content is taller than the pane: vertical wheel turns belong to the page.
    var paneScrolls = false
    /// The system's appearance as the window has it (`effectiveAppearance`): the window is dark or light by macOS, not by
    /// the terminal theme (owner, 2026-12-19).
    var dark = true
    /// The section changed; `chosen` when the user chose it (the sidebar, ⌘1–9, the stage's sounds capsule), not when the
    /// app opened the window on a section.
    @ObservationIgnored var onSection: ((SettingsWindowSection, _ chosen: Bool) -> Void)?
    /// While the app sets the section (`SettingsWindowView.section`).
    @ObservationIgnored var isProgrammatic = false
    /// A page the app hosts (About) changed its height: the pane asks it again.
    var pageRevision = 0
    /// How tall the shown section's page is, scrolling or not (tests: what a row's line or button adds).
    @ObservationIgnored var pageHeight: CGFloat = 0
}

extension EnvironmentValues {
    /// `WindowState.pageRevision`, for the hosted page's pane.
    @Entry var pageRevision = 0
}

/// The window's colours as a page hosted in it should take them (About, AboutKit's): its appearance, its palette and the
/// theme's accent as the window shows it.
public struct SettingsPageColors: Equatable, Sendable {
    public var isDark: Bool
    public var background: UInt32
    public var foreground: UInt32
    public var accent: UInt32
    public var accent2: UInt32

    public init(isDark: Bool, background: UInt32, foreground: UInt32, accent: UInt32, accent2: UInt32) {
        self.isDark = isDark
        self.background = background
        self.foreground = foreground
        self.accent = accent
        self.accent2 = accent2
    }

    init(_ look: Look) {
        self.init(isDark: look.dark, background: look.base.background, foreground: look.base.foreground, accent: look.accentHex,
                  accent2: look.tone(look.dark ? 6 : 5))
    }
}

/// The settings in a window of their own (feat/v2-settings-window): a sidebar of sections on the left, the chosen section on
/// the right. The prototype of docs/v2/settingswindow.md: Appearance and Notch are laid out for the wider pane, the others
/// are the surface's sections in their own column. The same model, context and controls the panel's surface had (retired
/// with feat/v2-settings-window); nothing here knows the window it is in (`SettingsWindowController` makes one).
public final class SettingsWindowView: NSView, SettingsControlHost {
    public let model: SettingsModel
    let state = SurfaceState()
    let nav = WindowState()
    let transfer: TransferState
    let host: FirstMouseHostingView<SettingsWindowRoot>
    private let dragStrip = TitleDragStrip()

    public init(model: SettingsModel, context: SettingsContext) {
        self.model = model
        transfer = TransferState(model: model, context: context)
        host = FirstMouseHostingView(rootView: SettingsWindowRoot(model: model, context: context, state: state, nav: nav, transfer: transfer))
        super.init(frame: CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize))
        host.sizingOptions = []
        host.frame = bounds
        host.autoresizingMask = [.width, .height]
        addSubview(host)
        dragStrip.frame = CGRect(x: 0, y: bounds.height - SettingsWindowMetrics.titleBar, width: bounds.width, height: SettingsWindowMetrics.titleBar)
        dragStrip.autoresizingMask = [.width, .minYMargin]
        dragStrip.isOpen = { [weak self] in self?.state.popUp != nil }
        addSubview(dragStrip)
        state.onPopUp = { [weak self] in self?.watchClicksOutside($0) }
        state.onClose = { [weak self] in self?.onClose?() }
        nav.onSection = { [weak self] section, chosen in
            self?.onSectionShown?(section)
            if chosen { self?.onSectionChange?(section) }
        }
        nav.dark = Self.isDark(effectiveAppearance)
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError() }

    var controlState: SurfaceState { state }

    /// ⌘W, or Escape when nothing inside takes it.
    public var onClose: (() -> Void)?
    /// The user chose a section (the sidebar, ⌘1–9, the Notch stage's sounds capsule): the controller remembers it for the
    /// next opening. Not told when the app opens the window on a section (`section`).
    public var onSectionChange: ((SettingsWindowSection) -> Void)?
    /// The pane shows another section, whoever chose it: the window's title follows.
    public var onSectionShown: ((SettingsWindowSection) -> Void)?

    /// The section shown. Set by the app (a notice, a menu, "Settings" of the accounts): shown, not remembered as the
    /// user's choice (`onSectionChange` is not told).
    public var section: SettingsWindowSection {
        get { nav.section }
        set {
            nav.isProgrammatic = true
            defer { nav.isProgrammatic = false }
            nav.section = newValue
        }
    }

    /// The window is drawn dark (the system's appearance, not the theme's).
    public var isDark: Bool { nav.dark }

    /// A page the app hosts in a section (About) changed its own height (its update rows, the thanks' list): the pane asks
    /// it again. On the run loop's next turn (as the keyboard's way back on close): the page may say so while the pane is
    /// asking it. A `Task` or a block on the main queue waited, under a test, for the test to end.
    public func pageChanged() {
        RunLoop.main.perform { [weak self] in MainActor.assumeIsolated { self?.nav.pageRevision += 1 } }
    }

    /// A shortcut is being recorded, a number typed or a list is open: Escape and ⌘ keys belong to that control.
    public var wantsEveryKey: Bool { state.keyHolders > 0 }

    /// For tests and pictures; nil follows the system.
    public var reduceMotionOverride: Bool? { didSet { state.reduceMotion = reduceMotionOverride } }
    public var increaseContrastOverride: Bool? { didSet { state.increaseContrast = increaseContrastOverride } }
    public var reduceTransparencyOverride: Bool? { didSet { state.reduceTransparency = reduceTransparencyOverride } }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        let dark = Self.isDark(effectiveAppearance)
        if nav.dark != dark { nav.dark = dark }
    }

    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.darkAqua, .aqua, .accessibilityHighContrastDarkAqua, .accessibilityHighContrastAqua])
            .map { $0 == .darkAqua || $0 == .accessibilityHighContrastDarkAqua } ?? true
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        state.isShown = window != nil
        if window == nil {
            transfer.surfaceClosed()
            state.popUp = nil
        }
    }

    public override func layout() {
        super.layout()
        // What the pane has room for: the foot's card and an open list are held inside it.
        let pane = CGSize(width: bounds.width - SettingsWindowMetrics.sidebar, height: bounds.height)
        if state.available != pane { state.available = pane }
    }

    // MARK: keys

    /// ⌘1 … ⌘9 choose a section, ⌘W closes, ⌘M minimises, ⌘, brings the window forward (`onComma`; it never closes it).
    /// Not while a control holds every key (a shortcut being recorded). An agent app has no menu bar of its own, so these
    /// are the window's. The digits go by the key's place, as the panel's ⌘1–9 do (`NumberRow`): on AZERTY the row types
    /// & é " … without ⇧, and on Turkish Q some of it needs ⌥. The letters go by what the key types (`Self.isKey`).
    public override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard !wantsEveryKey, event.type == .keyDown else { return super.performKeyEquivalent(with: event) }
        let mods = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard mods == .command else { return super.performKeyEquivalent(with: event) }
        if Self.isKey(event, "w", keyCode: 13) {
            if !event.isARepeat { onClose?() }
            return true
        }
        if Self.isKey(event, "m", keyCode: 46), let window, window.styleMask.contains(.miniaturizable) {
            if !event.isARepeat { window.performMiniaturize(nil) }
            return true
        }
        if Self.isKey(event, ",", keyCode: 43), let onComma {
            if !event.isARepeat { onComma() }
            return true
        }
        if let digit = NumberRow.digit(keyCode: event.keyCode), let next = SettingsWindowSection(number: digit) {
            if !event.isARepeat { show(next) }
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    /// ⌘, inside the window: the app's door (it brings the window forward with the ring on the sidebar).
    public var onComma: (() -> Void)?

    /// The key types `character` with ⌘, as a menu's key equivalent would match it: what it types with ⌘ (a layout's
    /// own ⌘ map gives the Latin letter: ⌘ц on Russian is ⌘W), else what it types alone (Dvorak's ⌘W is where QWERTY has
    /// the comma). A layout that types no Latin letter at all (Russian, Ukrainian, Greek without a ⌘ map) goes by the
    /// key's place on the ANSI keyboard, so ⌘W and ⌘, are never lost there.
    static func isKey(_ event: NSEvent, _ character: Character, keyCode: UInt16) -> Bool {
        let typed = [event.characters, event.charactersIgnoringModifiers].compactMap { $0?.lowercased() }
        if typed.contains(String(character)) { return true }
        let latin = typed.contains { $0.unicodeScalars.contains { $0.isASCII && $0.properties.isAlphabetic || ",.;/".unicodeScalars.contains($0) } }
        return !latin && event.keyCode == keyCode
    }

    /// As the surface: Esc closes, once per press, when nothing inside took it first.
    public override func cancelOperation(_: Any?) {
        escape(isARepeat: NSApp.currentEvent.map { $0.type == .keyDown && $0.isARepeat } ?? false)
    }

    public override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            escape(isARepeat: event.isARepeat)
        } else {
            super.keyDown(with: event)
        }
    }

    /// Escape reached the window, from a control that had no use for it or from the window itself when nothing is focused
    /// (`SettingsWindow`): close, once per press, unless a control holds every key (it would have taken it first).
    func escape(isARepeat: Bool) {
        guard !isARepeat, !wantsEveryKey else { return }
        onClose?()
    }

    /// Choose a section as the sidebar does (the pane's content changes at once; Reduce Motion or not, it only fades).
    public func show(_ next: SettingsWindowSection) {
        withAnimation(Look(reduceMotion: state.reduceMotion ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion).fade) { nav.section = next }
    }


    // MARK: an open list

    private var clicksOutside: Any?

    /// While a list is open, a click in another window of ours closes it without a change (inside the window `PopUpLayer`
    /// catches it).
    private func watchClicksOutside(_ isOpen: Bool) {
        if let clicksOutside { NSEvent.removeMonitor(clicksOutside) }
        clicksOutside = nil
        guard isOpen else { return }
        clicksOutside = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] event in
            let window = event.window
            MainActor.assumeIsolated {
                guard let self, window !== self.window else { return }
                self.clickedInAnotherWindow()
            }
            return event
        }
    }

    /// A click in another window of ours (the panel, the accounts' menu bar item or panel, the island): the list closes
    /// without a change, as on any click outside it.
    func clickedInAnotherWindow() {
        state.popUp?.dismiss()
    }

    /// The monitor is there only while a list is open (tests).
    var watchesClicksOutside: Bool { clicksOutside != nil }

    isolated deinit { if let clicksOutside { NSEvent.removeMonitor(clicksOutside) } }

    // MARK: controls

    func surfaces(in view: NSView) -> [PointerSurfaceView] {
        view.subviews.flatMap { ($0 as? PointerSurfaceView).map { [$0] } ?? surfaces(in: $0) }
    }

    /// The window's own controls in Tab's order (`keyOrder` without the stops of what it hosts).
    func focusOrder() -> [PointerSurfaceView] { keyOrder().compactMap { $0 as? PointerSurfaceView } }

    func blocks(in view: NSView) -> [any SettingsKeyBlock] {
        view.subviews.flatMap { ($0 as? any SettingsKeyBlock).map { [$0] } ?? blocks(in: $0) }
    }

    /// The sidebar first, then the pane in reading order, then the sidebar's foot. The pane reads group by group
    /// (`ReadingGroup`: what spans the pane, the left column, the right column, what spans it below them, the foot's card),
    /// each top to bottom and a line left to right, so that two columns are read one after the other, not across. An AppKit
    /// block the pane hosts (the account cards, feat/acct-settings) stands where its frame is, as one place, and gives its
    /// own stops there in its own order (the cards row by row).
    ///
    /// `extra`, when it is no stop now (it hid or went dim while it had the keyboard), is put where it reads: among its
    /// block's stops by its place (row by row, left to right, as the cards read), or as a place of its own. Tab and
    /// Shift-Tab then go on from there (`moveFocus`).
    func keyOrder(placing extra: NSView?) -> [NSView] {
        let shown = surfaces(in: host).filter { $0.surface.isFocusable && !$0.isHiddenOrHasHiddenAncestor && $0.bounds.width > 0 }
        var placed: [(views: [NSView], frame: CGRect, sidebar: Bool, group: ReadingGroup)] = shown.map {
            ([$0], $0.convert($0.bounds, to: host), $0.surface.voice.role == .tabGroup, $0.readingGroup)
        }
        var extraPlaced = extra.map { extra in shown.contains { $0 === extra } } ?? true
        for block in blocks(in: host) where !block.isHiddenOrHasHiddenAncestor && block.bounds.width > 0 {
            var stops = block.keyViews
            if let extra, !extraPlaced, extra.isDescendant(of: block) {
                extraPlaced = true
                if !stops.contains(where: { $0 === extra }) { stops.insert(extra, at: Self.readingIndex(of: extra, among: stops, in: block)) }
            }
            if !stops.isEmpty { placed.append((stops, block.convert(block.bounds, to: host), false, block.readingGroup)) }
        }
        if let extra, !extraPlaced, extra !== host, extra.isDescendant(of: host) {
            let surface = extra as? PointerSurfaceView
            placed.append(([extra], extra.convert(extra.bounds, to: host), surface?.surface.voice.role == .tabGroup, surface?.readingGroup ?? .pane))
        }
        return placed.sorted { a, b in
            if a.sidebar != b.sidebar { return a.sidebar }
            if a.group != b.group { return a.group < b.group }
            return abs(a.frame.midY - b.frame.midY) > 8 ? a.frame.midY < b.frame.midY : a.frame.minX < b.frame.minX
        }.flatMap(\.views)
    }

    /// Where `view` reads among a block's stops: before the first stop below its line, or on its line to its right.
    private static func readingIndex(of view: NSView, among stops: [NSView], in block: NSView) -> Int {
        let at = view.convert(view.bounds, to: block)
        return stops.firstIndex { stop in
            let frame = stop.convert(stop.bounds, to: block)
            return abs(frame.midY - at.midY) > 8 ? frame.midY > at.midY : frame.minX > at.minX
        } ?? stops.count
    }

    /// The account cards' section while Claude accounts shows them (feat/acct-settings); nil on another section, or while
    /// the feature is off. For `ctl … accounts state` and tests.
    public var accountCards: AccountsSectionView? { (blocks(in: host).first { $0 is AccountCardsView } as? AccountCardsView)?.section }

    /// The list of the open pop-up control, as VoiceOver sees it (role list); nil while none is open. A list that is
    /// fading out after closing is not open, even while another opens beside it.
    func openList() -> PointerSurfaceView? {
        guard let open = state.popUp else { return nil }
        return surfaces(in: host).first { $0.surface.voice.role == .list && $0.surface.owner === open }
    }

    func openListForTesting() -> PointerSurfaceView? { openList() }

    /// The sidebar, when the window opens from the keyboard (⌘,).
    public func focusSidebar() {
        layoutSubtreeIfNeeded()
        if let first = focusOrder().first { return first.takeFocus(byKeyboard: true) }
        // The first opening: the page is drawn on the run loop's next turn, and its controls with it.
        RunLoop.main.perform { [weak self] in MainActor.assumeIsolated { self?.focusOrder().first?.takeFocus(byKeyboard: true) } }
    }

    /// What VoiceOver can reach, one line per control, frames from the window's top left.
    public func describeForTesting() -> String {
        focusOrder().map { view in
            let frame = view.convert(view.bounds, to: host)
            let choices = (view.accessibilityChildren() ?? []).compactMap { ($0 as? NSAccessibilityElement)?.accessibilityLabel() }
            return "\(view.accessibilityRole()?.rawValue ?? "-") \"\(view.accessibilityLabel() ?? "")\" = \(view.accessibilityValue() ?? "-")"
                + " @\(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))x\(Int(frame.height))"
                + (choices.isEmpty ? "" : " [\(choices.joined(separator: ", "))]")
        }.joined(separator: "\n")
    }

    /// Frames of the controls, by VoiceOver name, from the window's top left; for the tests' budgets.
    func framesForTesting() -> [String: CGRect] {
        Dictionary(focusOrder().map { ($0.accessibilityLabel() ?? "", $0.convert($0.bounds, to: host)) }, uniquingKeysWith: { a, _ in a })
    }

    /// The words the pane shows that are not a control and tell where they stand (`tellsWhere`: a note, a sentence),
    /// with their frames from the window's top left; for the tests' budgets.
    func textFramesForTesting() -> [String: CGRect] { state.textFrames }

    // MARK: settings files, for ctl (the app's agent runs): the same doors as the sidebar's Export and Import

    /// Writes every setting to `url`, as Export does after its panel. false when the file could not be written.
    public func exportSettings(to url: URL) -> Bool { transfer.export(to: url) }
    /// Reads a file and shows at the pane's foot what it would change, as Import or a drop does. Nothing changes yet.
    public func importSettings(from url: URL) { transfer.read(url) }
    /// Apply, Cancel and Undo of the foot's card.
    public func applyImport() { transfer.apply() }
    public func cancelImport() { transfer.cancel() }
    public func undoImport() { transfer.undo() }
    /// What the foot's card shows, in one line: idle, preview …, applied …, message …, problem ….
    public var transferSummary: String { transfer.summary }

    /// What an open list shows; "closed" when none is.
    public var popUpSummary: String { state.popUp?.summary ?? "closed" }

    /// The shown section's pop-up button pressed as VoiceOver does (no keyboard, no click); false when it has none.
    public func pressPopUpForTesting() -> Bool {
        guard let button = surfaces(in: host).first(where: { $0.surface.voice.role == .popUpButton && !$0.isHiddenOrHasHiddenAncestor }) else { return false }
        return button.accessibilityPerformPress()
    }

    /// Hover at a point in the window's coordinates, for ctl: tracking areas do not see injected moves.
    public func hoverForTesting(atWindowPoint point: CGPoint?) {
        let all = surfaces(in: host)
        let hit = point.flatMap { point in all.last { $0.bounds.contains($0.convert(point, from: nil)) } }
        for surface in all where surface !== hit { surface.surface.onHover?(nil) }
        if let hit, let point { hit.surface.onHover?(hit.convert(point, from: nil)) }
    }

    /// The title strip, which moves and zooms the window (tests).
    var titleStrip: TitleDragStrip { dragStrip }
}

/// What a double click on a window's title bar does, as the user chose it in System Settings → Desktop & Dock
/// ("Double-click a window's title bar to"): `AppleActionOnDoubleClick` in the global domain. Zoom, minimise or nothing;
/// "Fill" (window tiling) has no public call, and zoom is the nearest a window of ours has. Older systems kept only
/// `AppleMiniaturizeOnDoubleClick`.
public enum TitleBarDoubleClick: Equatable, Sendable {
    case zoom, minimize, none

    public static func from(action: String?, legacyMinimize: Bool) -> Self {
        switch action {
        case "Minimize": .minimize
        case "None": .none
        case "Maximize", "Fill", "Zoom": .zoom
        default: legacyMinimize ? .minimize : .zoom
        }
    }

    /// The user's choice now (read at each double click: System Settings may change it while the window is open).
    public static func current(_ defaults: UserDefaults = .standard) -> Self {
        from(action: defaults.string(forKey: "AppleActionOnDoubleClick"), legacyMinimize: defaults.bool(forKey: "AppleMiniaturizeOnDoubleClick"))
    }
}

/// The strip under the title bar: dragging it moves the window, a double click does what the user chose for title bars
/// (zoom, minimise or nothing; `TitleBarDoubleClick`). Everything else in the window is a control or the page; the
/// hosting view under it does not move the window.
final class TitleDragStrip: NSView {
    /// A list hangs over the strip: its rows take the clicks.
    var isOpen: () -> Bool = { false }
    /// The user's choice for a double click on a title bar; tests give their own.
    var doubleClick: () -> TitleBarDoubleClick = { TitleBarDoubleClick.current() }
    /// What a double click does to the window; tests record it instead.
    lazy var perform: (TitleBarDoubleClick) -> Void = { [weak self] action in
        switch action {
        case .zoom: self?.window?.performZoom(nil)
        case .minimize: self?.window?.performMiniaturize(nil)
        case .none: break
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? { isOpen() ? nil : super.hitTest(point) }
    override var mouseDownCanMoveWindow: Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            perform(doubleClick())
        } else {
            window?.performDrag(with: event)
        }
    }

    override func isAccessibilityElement() -> Bool { false }
}
