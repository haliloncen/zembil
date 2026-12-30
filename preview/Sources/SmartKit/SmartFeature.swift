// One object for the app: the settings, the router, and the wiring of each tab. The app makes tabs with
// `SmartFeature.makeView` and calls `attach` once per tab; turning the switch off makes every view today's view again.
import AppKit
import EngineKit
import GhosttyTerminalFixed

/// What ⌘-click does with a folder of this Mac ("⌘-click on a folder" in the settings). The raw values are stored and
/// travel in settings files (`smartFolderAction`): never rename them.
public enum SmartFolderAction: String, CaseIterable, Codable, Sendable {
    /// The folder itself opens in a Finder window (the default since 2026-12-18); ⌥⌘-click still shows the card.
    case finder
    /// The card shows what is inside (the behaviour before).
    case card

    /// The default, in one place: the settings, the router and a view without a router all start from it, so that no tip
    /// can say one thing while the click does another.
    public static let standard = SmartFolderAction.finder

    public var label: String {
        switch self {
        case .finder: SmartKitStrings.folderInFinder
        case .card: SmartKitStrings.folderInCard
        }
    }
}

/// The settings ("Smart paths and links", the editor for ⌘O, hints on hover, ⌘-click on a folder), stored by the app with
/// its other settings.
public struct SmartSettings: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var editorID: String
    /// What shows when the pointer rests on a target without ⌘. The underline and the first few tips by default.
    public var hints: SmartHoverHints
    /// ⌘-click on a folder of this Mac: Finder by default, or the card. Folders seen in a remote shell keep the card.
    public var folderAction: SmartFolderAction

    public init(enabled: Bool = true, editorID: String = EditorCatalog.defaultID, hints: SmartHoverHints = .underlineAndTip,
                folderAction: SmartFolderAction = .standard)
    {
        self.enabled = enabled
        self.editorID = editorID
        self.hints = hints
        self.folderAction = folderAction
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        editorID = try c.decodeIfPresent(String.self, forKey: .editorID) ?? EditorCatalog.defaultID
        // A value this version does not know reads as the default.
        hints = (try? c.decodeIfPresent(SmartHoverHints.self, forKey: .hints)) ?? .underlineAndTip
        folderAction = (try? c.decodeIfPresent(SmartFolderAction.self, forKey: .folderAction)) ?? .standard
    }
}

@MainActor
public final class SmartFeature {
    public let router: SmartRouter
    /// How often each kind's tip was read; the app stores it (`HintTipBook.stored(in:)`), agent runs keep it in memory.
    public var tips = HintTipBook() {
        didSet { each { $0.tipBook = tips } }
    }

    public var settings: SmartSettings {
        didSet { apply() }
    }

    private var views: [WeakView] = []
    private var modifierMonitor: Any?

    public init(settings: SmartSettings = SmartSettings(), opener: any SmartOpener = WorkspaceOpener()) {
        self.settings = settings
        router = SmartRouter(opener: opener)
        router.editorID = settings.editorID
        router.folderAction = settings.folderAction
    }

    /// For `EngineTab(…, makeView:)`.
    public static let makeView: @MainActor (NSRect) -> AppTerminalView = { SmartTerminalView(frame: $0) }

    public var theme = SmartTheme.dark {
        didSet { each { $0.theme = theme } }
    }

    /// Connects a tab whose view was made by `makeView`. Safe to call for any tab; does nothing for a plain view.
    public func attach(_ tab: EngineTab, paneID: String) {
        guard let view = tab.view as? SmartTerminalView else { return }
        views.removeAll { $0.view == nil }
        views.append(WeakView(view: view))
        view.paneID = paneID
        view.router = router
        view.theme = theme
        view.isSmartEnabled = settings.enabled
        view.hoverHints = settings.hints
        view.tipBook = tips
        let terminal = tab.pty.masterFD
        view.scope = { [weak tab] in
            guard let tab else { return SmartScope() }
            return ProgramKind.scope(terminal: terminal, shellFolder: tab.workingDirectory, remoteHost: tab.workingDirectoryIsRemote)
        }
        tab.onHoverLink = { [weak view] in view?.engineHoverLinkDidChange($0) }
        tab.onMouseShape = { [weak view] in view?.engineShapeDidChange($0) }
        tab.onOutput = { [weak view] in view?.outputDidArrive() }
        // Also with smart paths switched off: the clipboard is asked about in every pane.
        view.copyAsker.note = { [weak self] line in self?.router.onAction?(line) }
        tab.onProgramCopy = { [weak tab, weak view] request in
            guard let tab, let view else { return request.respond(allow: false) }
            view.copyAsker.take(request, in: view, isOnScreen: tab.isSurfaceVisible)
        }
        view.onMarkChange = { [weak tab] marked in tab?.wantsOutputNotice = marked }
        tab.openURL = { [weak self, weak view] url, _ in
            guard let self, self.settings.enabled else { return Self.todaysOpen(url) }
            return self.router.engineWantsToOpen(url, in: view)
        }
        watchModifiers()
    }

    /// flagsChanged reaches only the view that has the keys; a split pane beside it hears of ⌘, ⇧, ⌥ and ⌃ here, so that
    /// its hint goes too. One local monitor for the app; it never takes or changes the event.
    private func watchModifiers() {
        guard modifierMonitor == nil else { return }
        modifierMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            let flags = event.modifierFlags
            nonisolated(unsafe) let window = event.window
            MainActor.assumeIsolated { self?.modifiersChanged(flags, keysIn: window) }
            return event
        }
    }

    /// Every attached view but the one with the keys, which gets flagsChanged itself. `window`: where the event went, the
    /// key window. The focused pane of the panel is its window's first responder also while another window of ours holds
    /// the keys (the accounts' panel for a rule's slider): flagsChanged goes there then, and the pane hears of it here.
    func modifiersChanged(_ flags: NSEvent.ModifierFlags, keysIn window: NSWindow?) {
        each { view in
            if let window, view.window === window, window.firstResponder === view { return }
            view.modifiersChanged(flags)
        }
    }

    /// Attaches a view without an engine tab (tests).
    func attachForTesting(_ view: SmartTerminalView) {
        views.append(WeakView(view: view))
    }

    isolated deinit {
        if let modifierMonitor { NSEvent.removeMonitor(modifierMonitor) }
    }

    /// The engine's open as it was before (web and mail to the default app), used while the switch is off.
    static func todaysOpen(_ url: String) -> Bool {
        if let parsed = URL(string: url), ["http", "https", "mailto"].contains(parsed.scheme?.lowercased() ?? "") {
            NSWorkspace.shared.open(parsed)
        }
        return true
    }

    private func apply() {
        router.editorID = settings.editorID
        router.folderAction = settings.folderAction
        each {
            $0.isSmartEnabled = settings.enabled
            $0.hoverHints = settings.hints
        }
        if !settings.enabled { router.dismissPopups() }
    }

    private func each(_ body: (SmartTerminalView) -> Void) {
        views.removeAll { $0.view == nil }
        views.compactMap(\.view).forEach(body)
    }
}

private struct WeakView {
    weak var view: SmartTerminalView?
}
