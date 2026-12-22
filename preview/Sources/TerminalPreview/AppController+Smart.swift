import AppKit
import EngineKit
import GhosttyTerminalFixed
import PanelKit
import SettingsKit
import SmartCardKit
import SmartKit
import SplitKit

/// Smart paths and links: the feature (SmartKit) on every shell pane, the card (SmartCardKit) in the panel.
extension AppController {
    func setUpSmart() {
        let link = SmartCardLink(card: card) { [weak self] in self?.panel.sheet.terminal }
        cardLink = link
        smart.router.presenter = link
        smart.router.onNewTab = { [weak self] folder in self?.newTab(in: folder.path) }
        // Paths and addresses are the user's: only agent runs write them out.
        smart.router.onAction = { line in Log.session("smart: \(line)") }
        // How often each hover tip was read: kept between launches, like the tour's progress; agent runs keep it in memory.
        if !agentRun { smart.tips = HintTipBook.stored(in: .standard) }
        // Whether the card wraps long lines (⌥Z or its toggle): kept between launches in the same way, in memory for agent
        // runs. The size the user gives a card by its edges lasts until the app quits (the presenter keeps it).
        if !agentRun { card.preferences = CardPreferences.stored(in: .standard) }
        // Below the tab strip, inside the sheet's margins, as the terminal's grid.
        card.insets = NSEdgeInsets(top: PanelMetrics.gridTop, left: PanelMetrics.sidePad, bottom: PanelMetrics.gridBottom, right: PanelMetrics.sidePad)
        card.listHost = { [weak self] in self?.panel.sheet.terminal }
        card.paneView = { [weak self] id in self?.shellPane(id)?.engine.view }
        card.clickPassesThrough = { [weak self] view in
            guard let self else { return false }
            return view === chrome || view.isDescendant(of: chrome)
        }
        card.onAction = { [weak self] action, target in self?.cardAction(action, target) }
        card.log = { line in Log.session("card: \(line)") }
        applySmartTheme()
        cardGoesWithPanel(panel)
        // The sheet changed size (an edge pulled, another position): the card and the list find their place again.
        let container = panel.sheet.terminal
        container.postsFrameChangedNotifications = true
        _ = NotificationCenter.default.addObserver(forName: NSView.frameDidChangeNotification, object: container, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.card.isCardOpen || self.card.isListOpen else { return }
                self.card.insets = self.card.insets
            }
        }
    }

    /// The card stays with its edits while the panel is away (nothing asks), but it does not fly with the folding sheet:
    /// it fades before the panel goes and comes back once it stands again.
    func cardGoesWithPanel(_ panel: BodyPanelController) {
        let willHide = panel.onWillHide, willShow = panel.onWillShow, settled = panel.onSettled
        panel.onWillHide = { [weak self] in
            willHide?()
            // A film or a sound never plays on unseen: it waits, paused, for the panel to come back.
            self?.card.stopPlaying()
            self?.showCard(false)
        }
        panel.onWillShow = { [weak self] in
            willShow?()
            self?.showCard(false, animated: false)
        }
        panel.onSettled = { [weak self] shown in
            settled?(shown)
            if shown { self?.showCard(true) }
        }
    }

    /// Fades the card and the list out or in; they keep their place, their contents and their edits.
    private func showCard(_ shown: Bool, animated: Bool = true) {
        let views = [card.cardView, card.listView].compactMap { $0 }
        guard !views.isEmpty else { return }
        if shown { card.insets = card.insets }
        let alpha: CGFloat = shown ? 1 : 0
        guard animated else { return views.forEach { $0.alphaValue = alpha } }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = shown ? 0.16 : 0.1
            views.forEach { $0.animator().alphaValue = alpha }
        }
    }

    /// A shell pane by its id, in any tab.
    func shellPane(_ id: String) -> Pane? {
        let pane = PaneID(id)
        return tabs.lazy.compactMap { $0.panes[pane] }.first
    }

    /// The terminal palette after its contrast fix, and the terminal's font: a file looks like the shell beside it.
    var cardTheme: CardTheme {
        let model = settings.model, palette = model.theme
        return CardTheme(background: palette.background, foreground: palette.foreground, cursor: palette.cursor, ansi: palette.readable,
                         isDark: palette.isDark, fontFamily: model.fontFamily, fontSize: CGFloat(model.fontSize),
                         rowHeight: CGFloat((model.fontSize * model.lineHeight).rounded()))
    }

    /// Live, with every theme and font change: the marks and chips, and the card's colours.
    func applySmartTheme() {
        smart.theme = settings.model.theme.isDark ? .dark : .light
        card.theme = cardTheme
    }

    func smartSettingsChanged() {
        smart.settings = settings.smart
        // Switched off, nothing of the feature stays on screen; the note asks first about unsaved edits.
        if !smart.settings.enabled { card.close() }
    }

    private func cardAction(_ action: SmartCardAction, _ target: SmartTarget) {
        switch action {
        case .openInEditor: smart.router.openInEditor(target)
        case .openInBrowser: smart.router.openInBrowser(target.url)
        case .openInPreview: smart.router.openInPreview(target.url)
        case .revealInFinder: smart.router.revealInFinder(target.url)
        }
    }

    // MARK: - Closing and quitting

    /// Before panes go: when the card shows a file from one of them with unsaved edits, its note asks (Save, Discard,
    /// Cancel) and `then` runs only on Save or Discard. Edits from a pane that stays are none of this close's business.
    func settleCard(_ reason: UnsavedReason, closing panes: [PaneID], then: @escaping @MainActor () -> Void) {
        let ids = panes.map(\.raw)
        // The question is in the card's note: the panel shows it when it is away (a close from the island or the menu).
        if card.isShowingUnsaved, card.sourcePaneID.map(ids.contains) == true, !panel.wantShown { panel.show() }
        card.confirmUnsaved(reason, closing: ids) { go in if go { then() } }
    }

    /// The pane the card came from is gone: the card goes with it. Unsaved edits are never dropped here; the note asks.
    func paneEnded(_ id: PaneID) {
        if card.sourcePaneID == id.raw { card.close() }
    }

    /// Another tab came to the front: the card's mention is no longer on screen, so the card and the list close (the note
    /// asks first when something is unsaved).
    func cardFollowsTab(to tab: Tab) {
        guard card.isCardOpen || card.isListOpen else { return }
        card.stopPlaying()
        if let source = card.sourcePaneID, tab.panes[PaneID(source)] != nil { return }
        card.close()
    }

    /// `applicationShouldTerminate` with unsaved edits in the card: the panel shows the note, and the answer decides.
    func settleCardBeforeQuit() -> NSApplication.TerminateReply {
        if !panel.wantShown { panel.show() }
        card.confirmUnsaved(.quit) { [weak self] go in
            guard let self else { return NSApp.reply(toApplicationShouldTerminate: false) }
            guard go else {
                // A quit cancelled on the way: one that Restart Now started must not leave the next quit unasked.
                updates?.quitCancelled()
                return NSApp.reply(toApplicationShouldTerminate: false)
            }
            cardSettledForQuit = true
            let reply = applicationShouldTerminate(NSApp)
            cardSettledForQuit = false
            NSApp.reply(toApplicationShouldTerminate: reply == .terminateNow)
        }
        return .terminateLater
    }

    // MARK: - ctl

    /// `ctl preview smart state | click TEXT | open PATH | press NAME | list | close`. `click` finds TEXT on the focused pane's
    /// screen and gives that view a synthetic ⌘-click on it, as the bench does; `press` works a button of the card by its name
    /// (play, mute, source, load, close, …). Nothing reaches the window server.
    func smartCommand(_ arg: String) {
        let words = arg.split(separator: " ", maxSplits: 1).map(String.init)
        let view = current?.focused?.engine.view as? SmartTerminalView
        switch words.first {
        case "click":
            guard let view, words.count == 2 else { return Log.life("smart click: no pane or no text") }
            guard let point = smartPoint(of: words[1], in: view) else { return Log.life("smart click: text not on screen") }
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                guard let event = NSEvent.mouseEvent(with: type, location: view.convert(point, to: nil), modifierFlags: .command,
                                                     timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: panel.panel.windowNumber,
                                                     context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1) else { return }
                if type == .leftMouseDown { view.mouseDown(with: event) } else { view.mouseUp(with: event) }
            }
            Log.life("smart click: \(smartState)")
        case "open":
            guard let view, words.count == 2 else { return Log.life("smart open: no pane or no path") }
            if smart.settings.enabled { _ = smart.router.engineWantsToOpen(words[1], in: view) }
            Log.life("smart open: \(smartState)")
        case "press":
            let taken = words.count == 2 && card.press(words[1])
            Log.life("smart press: taken=\(taken) \(smartState)")
        case "list":
            guard let view, let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime,
                                                         windowNumber: panel.panel.windowNumber, context: nil, characters: "y", charactersIgnoringModifiers: "y",
                                                         isARepeat: false, keyCode: 16) else { return }
            if panel.panel.firstResponder !== view { panel.panel.makeFirstResponder(view) }
            Log.life("smart list: taken=\(view.performKeyEquivalent(with: event))")
        case "close":
            card.close()
            Log.life("smart close: \(smartState)")
        default:
            Log.life("smart state: \(smartState)")
        }
    }

    /// Counts and kinds only: no path.
    var smartState: String {
        "enabled=\(smart.settings.enabled) card=\(card.isCardOpen) list=\(card.isListOpen) unsaved=\(card.isShowingUnsaved) keys=\(card.hasKeys)"
            + " source=\(card.sourcePaneID ?? "-") host=\(card.host.map { $0 === panel?.sheet.terminal ? "panel" : "\(type(of: $0))" } ?? "-")"
            + " frame=\(card.cardView.map { "\(Int($0.frame.minX)),\(Int($0.frame.minY)),\(Int($0.frame.width)),\(Int($0.frame.height))" } ?? "-")"
            + " editor=\(smart.settings.editorID)" + (card.bodyState.map { " body=[\($0)]" } ?? "")
    }

    /// The middle of the first cell of `text` on the view's screen.
    private func smartPoint(of text: String, in view: SmartTerminalView) -> NSPoint? {
        guard let rows = view.gridMetrics.map({ Int($0.rows) }) else { return nil }
        for row in 0 ..< rows {
            let line = view.text(row: row)
            guard let range = line.range(of: text) else { continue }
            let column = line.distance(from: line.startIndex, to: range.lowerBound) + 1
            guard let frame = view.frame(of: TerminalCell(column: column, row: row), columns: 1) else { return nil }
            return NSPoint(x: frame.midX, y: frame.midY)
        }
        return nil
    }
}
