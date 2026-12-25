import AppKit
import PanelKit
import SmartKit

/// What the card asks the app to do with a target; SmartKit carries it out (VS Code hand-off, links, Preview, Finder).
public enum SmartCardAction: String, Sendable {
    /// VS Code at the line and column of the target (⌘O).
    case openInEditor
    case openInBrowser
    /// Pictures and PDF in Preview, by its bundle id, never the default app.
    case openInPreview
    case revealInFinder
}

/// Why the app wants the card's unsaved edits settled.
public enum UnsavedReason: Sendable, Equatable { case closePane, closeTab, hidePanel, quit }

/// The card and the ⌘Y list. Views inside the panel (never windows), on top of the terminal, which they never resize.
///
/// Keys: without a click into the card (or a keyboard opening) every key stays with the program. With the keys, Space
/// and Esc close the card, Return and letters close it and go to the program, ⌘W closes the card first, ↑ ↓ scroll. On a
/// film or a sound Space plays and pauses (`MediaBody`). After a click into a web page every key but Esc and the card's ⌘
/// keys is the page's (`CardBody.takesTyping`). ⌥⌘R shows the file in Finder.
/// A plain click outside closes it and is swallowed whole; a ⌘-click is left to SmartKit (`switchTo`).
@MainActor
public final class SmartCardPresenter: NSObject, SmartPresenter {
    public var theme: CardTheme { didSet { if theme != oldValue { restyle() } } }
    /// Room the card and the list keep from the host's edges (the chrome above the terminal, for instance).
    public var insets = NSEdgeInsets(top: 12, left: 14, bottom: 12, right: 14) { didSet { relayout() } }
    /// Where the list appears when no card is open.
    public var listHost: (() -> NSView?)?
    /// The terminal view of a pane, to give the keys back when nothing else is known.
    public var paneView: ((String) -> NSView?)?
    /// A plain click on this view (inside the host) is not the terminal's: the card stays and the click goes on.
    public var clickPassesThrough: ((NSView) -> Bool)?
    public var onAction: ((SmartCardAction, SmartTarget) -> Void)?
    /// The list's selection, so SmartKit can mark its place on screen; nil when the list closes.
    public var onSelect: ((SmartTarget?) -> Void)?
    /// Card and list are both gone.
    public var onClosed: (() -> Void)?
    /// A body is ready: its kind and the milliseconds from `show` (the code view's text laid out at its line).
    public var onReady: ((String, Double) -> Void)?
    public var log: ((String) -> Void)?
    /// What the card keeps from one card to the next: whether long lines wrap. The app stores it
    /// (`CardPreferences.stored(in:)`); agent runs and tests keep it in memory.
    public var preferences = CardPreferences() { didSet { applyWrap() } }
    /// The width and the height the user last gave a text or code card by its edges, each on its own (an edge pulled
    /// sideways chooses the width only): the next text and code cards take them, fitted to the room, until the app quits
    /// (kept in memory only). Nil: the rule's (the width from the file's lines, 560 pt high). Other kinds keep their sizes.
    public private(set) var chosenWidth: CGFloat?
    public private(set) var chosenHeight: CGFloat?
    /// The smallest a card gets by its edges (smaller only when the host is); wider where its header needs more
    /// (`CardHeader.leastWidth`).
    public static let smallest = CGSize(width: 360, height: 200)
    /// Pictures made without a screen: drawn stand-ins for the glass and for Quick Look.
    public var stillGlass = false { didSet { card?.still = stillGlass; list?.still = stillGlass; card?.body?.showStill(stillGlass) } }
    /// For tests: another player and another clock for films and sounds.
    var mediaPlayer: @MainActor (MediaFile) -> any MediaPlaying = { SystemMediaPlayer($0) }
    var mediaClock = MediaClock.system

    public private(set) weak var host: NSView?
    private(set) var card: SmartCardView?
    private(set) var list: SmartListView?
    public private(set) var target: SmartTarget?
    private(set) var facts: FileFacts?
    private var mention: CGRect?
    /// Where the user put the open card, top-left coordinates in the host: moved by its header (its corner only; the rule
    /// still sizes it for each file it shows) or resized by its edges (the whole frame). Nil while the rule places it.
    private enum Placement { case moved(CGPoint), resized(CGRect) }
    private var placed: Placement?
    /// How wide the open text or code wants the card (its first lines, the gutter, the margins); nil for other kinds.
    private var contentWidth: CGFloat?
    private var dragStart: (point: CGPoint, frame: CGRect, least: CGSize)?
    private weak var returnFocus: NSResponder?
    private var keyMonitor: Any?, mouseMonitor: Any?
    private var swallowing = false
    /// The Esc being held was the card's or the list's (it left editing, cancelled the question, closed the card or the
    /// list): the key watch stays until that press ends (released, or another key pressed) and swallows its repeats, also
    /// after the card and the list are gone. The program never saw the press begin and gets none of its tail.
    private var escapeHeld = false
    private var showSource = false
    /// "Load" was pressed on this card's page: it may use the network, until the card shows something else.
    private var pageIsOnline = false
    /// The words of the note that a preview cannot be scrolled, until a key is pressed.
    private var passingNote: String?
    /// The part of the page a link named (`#…`).
    private var pageAnchor: String?
    /// Edit was asked for before the text was read: the line, once it is.
    private var editWhenReady: Int??
    private var focusObservation: NSKeyValueObservation?
    private var opened = CACurrentMediaTime()
    /// What the unsaved note is asking for. `confirm` is the app's question (`confirmUnsaved`): every caller gets an answer.
    private enum Intent { case close, leaveEditing, confirm([@MainActor (Bool) -> Void]), switchTo(SmartTarget), follow }
    private var intent: Intent?

    public init(theme: CardTheme = .wombat) {
        self.theme = theme
        super.init()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(accessibilityChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    private var style: CardStyle { CardStyle(theme) }

    @objc private func accessibilityChanged() { restyle() }

    /// Draws again with the current accessibility settings (for overrides set in tests).
    public func refreshStyle() { restyle() }

    /// Time the main thread spent in the last `show` (reading and colouring run elsewhere).
    public private(set) var lastShowMs = 0.0
    /// Time the main thread spent putting the last code file into its view.
    public private(set) var lastLoadMs = 0.0

    private func restyle() {
        let s = style
        card?.apply(s)
        list?.apply(s)
        if let card { fillHeader(card) }
    }

    // MARK: state

    public var isCardOpen: Bool { card != nil }
    public var isListOpen: Bool { list != nil }
    public var isShowingUnsaved: Bool { codeBody?.hasUnsavedText ?? false }
    public var isEditing: Bool { codeBody?.isEditing ?? false }
    /// The pane whose mention the card shows.
    public var sourcePaneID: String? { target?.sourcePaneID }
    /// The card or the list holds the keyboard focus.
    public var hasKeys: Bool { cardHasKeys || listHasKeys }
    var codeBody: CodeBody? { card?.body as? CodeBody }

    private var window: NSWindow? { host?.window }
    private func inside(_ responder: NSResponder?, _ view: NSView?) -> Bool {
        guard let view, let v = responder as? NSView else { return false }
        return v === view || v.isDescendant(of: view)
    }
    private var cardHasKeys: Bool { inside(window?.firstResponder, card) }
    private var listHasKeys: Bool { inside(window?.firstResponder, list) }

    // MARK: SmartPresenter

    public func show(target: SmartTarget, from rect: CGRect, in view: NSView, keysToCard: Bool) {
        let started = CACurrentMediaTime()
        defer { lastShowMs = (CACurrentMediaTime() - started) * 1000 }
        if card != nil, host === view {
            switchTo(target: target, rect: rect)
            if keysToCard { takeKeys(card) }
            return
        }
        if let card {
            remove(card, animated: false)
            self.card = nil
            // Its edits went with it: a question of the app's about them is settled.
            if case let .confirm(answers)? = intent { answers.forEach { $0(true) } }
            intent = nil
        }
        if let list, host !== view { list.removeFromSuperview(); self.list = nil }
        host = view
        mention = rect
        self.target = target
        startOver(for: target)
        placed = nil
        let card = SmartCardView(style: style)
        card.still = stillGlass
        card.onKey = { [weak self] in self?.handle(key: $0) ?? false }
        card.grips.onDrag = { [weak self] in self?.drag($0, $1, $2) }
        card.grips.allowsOutside = { [weak self, weak card] in self?.rimReaches($0, of: card) ?? false }
        card.header.onDrag = { [weak self] in self?.drag($0, $1, $2) }
        self.card = card
        build(card, for: target)
        card.frame = frame(for: card)
        view.addSubview(card)
        card.layoutSubtreeIfNeeded()
        CardMotion.grow(card, from: rect)
        install()
        if keysToCard { takeKeys(card) }
        refreshKeys()
        log?("card: \(facts?.kind ?? .other) \(target.url.lastPathComponent) line=\(target.line.map(String.init) ?? "-") keys=\(keysToCard)")
    }

    public func switchTo(target: SmartTarget) {
        guard let host, card != nil else { return }
        var rect: CGRect?
        if target.screenRect != .zero, let window = host.window {
            rect = host.convert(window.convertFromScreen(target.screenRect), from: nil)
        }
        switchTo(target: target, rect: rect)
    }

    private func switchTo(target new: SmartTarget, rect: CGRect?, anchor: String? = nil) {
        guard let card else { return }
        if isShowingUnsaved {
            askUnsaved(for: .switchTo(new))
            return
        }
        let old = card.frame
        target = new
        mention = rect ?? mention
        startOver(for: new)
        pageAnchor = anchor
        build(card, for: new)
        card.frame = frame(for: card)
        card.layoutSubtreeIfNeeded()
        CardMotion.glide(card, from: old)
        CardMotion.crossFade(card.bodyHost)
        refreshKeys()
        log?("card: switched to \(new.url.lastPathComponent)")
    }

    /// Another file: rendered, not as source, except a page that was named with a line; and the network closed again.
    private func startOver(for target: SmartTarget) {
        showSource = target.line != nil && FileFacts.look(target.url).kind == .page
        pageIsOnline = false
        pageAnchor = nil
    }

    public func showList(targets: [SmartTarget]) {
        if list != nil { closeList(); return }
        guard let view = host ?? listHost?() else { log?("list: no host"); return }
        host = view
        let list = SmartListView(style: style)
        list.still = stillGlass
        list.onKey = { [weak self] in self?.handle(key: $0) ?? false }
        list.onSelect = { [weak self] _ in self?.listSelectionChanged() }
        list.onOpen = { [weak self] i in self?.list?.select(i, notify: false); self?.togglePreview() }
        let items = ListItem.make(targets)
        let current = target.flatMap { t in items.firstIndex { $0.target.url == t.url } } ?? 0
        list.set(items, selected: current)
        self.list = list
        list.frame = listFrame(list)
        view.addSubview(list)
        list.layoutSubtreeIfNeeded()
        CardMotion.grow(list, from: CGRect(x: list.frame.maxX - 40, y: list.frame.minY, width: 40, height: 30))
        install()
        takeKeys(list)
        if let card {
            let old = card.frame
            card.frame = frame(for: card)
            CardMotion.glide(card, from: old)
            fillHeader(card)
        }
        onSelect?(list.selectedItem?.target)
        log?("list: \(items.count) items")
    }

    /// Closes the list and the card. Unsaved edits are never dropped here: the note asks first, as for ✕ or ⌘W.
    /// `discardAndClose()` drops them.
    public func close() {
        if list != nil { closeList() } else { attemptClose() }
    }

    /// After the app asked (`confirmUnsaved`) or decided: the edits go, the card closes.
    public func discardAndClose() {
        codeBody?.discard()
        _ = closeCard()
    }

    /// Settles unsaved edits before the app closes the pane or the tab, hides the panel or quits. `then(true)`: go on.
    /// Hiding keeps the card and its edits as they are, so it never asks. The note offers Save, Discard and Cancel.
    public func confirmUnsaved(_ reason: UnsavedReason, then: @escaping @MainActor (Bool) -> Void) {
        guard isShowingUnsaved, reason != .hidePanel else { return then(true) }
        askUnsaved(for: .confirm([then]))
        takeKeys(card)
    }

    /// The same, when only some panes close: edits of a file from another pane are none of this close's business, and
    /// `then(true)` comes at once. Quitting asks whatever pane the file came from.
    public func confirmUnsaved(_ reason: UnsavedReason, closing panes: [String], then: @escaping @MainActor (Bool) -> Void) {
        guard reason == .quit || sourcePaneID.map(panes.contains) == true else { return then(true) }
        confirmUnsaved(reason, then: then)
    }

    // MARK: building the card

    private func build(_ card: SmartCardView, for target: SmartTarget) {
        let facts = FileFacts.look(target.url)
        self.facts = facts
        let s = style
        let body: any CardBody
        opened = CACurrentMediaTime()
        card.hideNote()
        contentWidth = nil
        editWhenReady = nil
        let hadKeys = cardHasKeys
        switch facts.kind {
        case .web:
            body = WebBody(url: target.url, style: s)
        case .missing:
            body = NoteBody(text: Strings.missing, symbol: "questionmark.folder", style: s)
        case .unreadable:
            body = NoteBody(text: Strings.unreadable, symbol: "lock", style: s)
        case .folder:
            let folder = FolderBody(style: s)
            folder.show(target.url)
            folder.onOpen = { [weak self] url in
                guard let self, let t = self.target else { return }
                self.switchTo(target: SmartTarget(url: url, screenRect: .zero, sourcePaneID: t.sourcePaneID), rect: nil)
            }
            body = folder
        case .code, .bigText:
            body = codeBody(target, big: facts.kind == .bigText)
        case .markdown:
            if showSource { body = codeBody(target, big: facts.size > TextFile.editLimit) } else { body = page(target, as: .markdown) }
        case .table:
            if showSource {
                body = codeBody(target, big: facts.size > TextFile.editLimit)
            } else {
                let table = TableBody(style: s)
                table.show(target.url)
                body = table
            }
        case .page:
            if showSource { body = codeBody(target, big: facts.size > TextFile.editLimit) } else { body = page(target) }
        case .media:
            body = media(target)
        case .pdf:
            body = pdf(target)
        case .image, .other, .package:
            body = quickLook(target)
        }
        card.set(body: body)
        // They were in the body that went (a click in a page, the text while editing): they stay the card's.
        if hadKeys, !cardHasKeys { window?.makeFirstResponder(card) }
        if body is CodeBody {
            let font = s.codeFont
            contentWidth = CodeWidth.measure(target.url, size: facts.size, font: font).map { CodeWidth.cardWidth(text: $0.width, lastLine: $0.lastLine, font: font) }
        }
        card.setAccessibilityLabel(Strings.preview(of: target.isWeb ? target.url.absoluteString : target.url.lastPathComponent))
        fillHeader(card)
        if !body.opensLater { onReady?("\(facts.kind)", (CACurrentMediaTime() - opened) * 1000) }
    }

    private func codeBody(_ target: SmartTarget, big: Bool) -> CodeBody {
        let body = CodeBody(style: style)
        body.onEvent = { [weak self] in self?.codeEvent($0) }
        body.pane.code.onDoubleClick = { [weak self] line in self?.edit(atLine: line) }
        body.pane.wraps = preferences.wrapsLines
        body.open(target.url, line: target.line, column: target.column, big: big)
        return body
    }

    private func quickLook(_ target: SmartTarget) -> QuickLookBody {
        let body = QuickLookBody()
        body.show(target.url)
        if stillGlass { body.showStill(true) }
        // A picture is there whole.
        if let kind = facts?.kind, kind != .image {
            body.onLostWheel = { [weak self, weak body] in
                guard let self, let body, let card = self.card, card.body === body, card.noteText == nil else { return }
                let words = Strings.cannotScroll(kind == .pdf ? Strings.openInPreview : Strings.showInFinder)
                card.note(words, for: 5)
                self.passingNote = words
                NSAccessibility.post(element: card, notification: .announcementRequested, userInfo: [.announcement: words, .priority: NSAccessibilityPriorityLevel.medium.rawValue])
            }
        }
        return body
    }

    private func media(_ target: SmartTarget) -> MediaBody {
        let body = MediaBody(url: target.url, style: style, clock: mediaClock, makePlayer: mediaPlayer)
        if stillGlass { body.showStill(true) }
        // The file is read off the main thread; the card opens with the usual shape and takes the film's own then.
        body.onLoaded = { [weak self, weak body] in
            guard let self, let body, let card = self.card, card.body === body else { return }
            self.settleFrame(card)
            self.bodyReady()
        }
        body.onUnplayable = { [weak self, weak body] in
            guard let self, let body, let card = self.card, card.body === body else { return }
            self.quickLookInstead(card, for: target) { await MediaFile.load(target.url) != nil }
        }
        return body
    }

    private func pdf(_ target: SmartTarget) -> PDFBody {
        let body = PDFBody(url: target.url, style: style)
        if stillGlass { body.showStill(true) }
        body.onReady = { [weak self, weak body] in if let body, self?.card?.body === body { self?.bodyReady() } }
        body.onBrowser = { [weak self] in self?.browse($0) }
        body.onUnreadable = { [weak self, weak body] in
            guard let self, let body, let card = self.card, card.body === body else { return }
            self.quickLookInstead(card, for: target) { await PDFBody.read(target.url) != nil }
        }
        body.onUnlocked = { [weak self, weak body] in
            // The field went with the keys: they fell to the window, or are still in what is left of it.
            guard let self, let body, let card = self.card, card.body === body, self.window?.firstResponder === self.window || body.takesTyping else { return }
            self.window?.makeFirstResponder(card)
            self.refreshKeys()
        }
        return body
    }

    private func page(_ target: SmartTarget, as source: PageBody.Source = .html) -> PageBody {
        let body = PageBody(url: target.url, as: source, anchor: pageAnchor, networkIsOpen: pageIsOnline, style: style)
        if stillGlass { body.showStill(true) }
        let mine = { [weak self] (body: PageBody?) -> SmartCardView? in
            guard let body, let card = self?.card, card.body === body else { return nil }
            return card
        }
        body.onReady = { [weak self, weak body] in if mine(body) != nil { self?.bodyReady() } }
        body.onInternet = { [weak self, weak body] refers in
            guard let self, let body, let card = mine(body) else { return }
            self.offerInternet(refers, body, card)
        }
        body.onFile = { [weak self, weak body] url, anchor in
            guard let self, let target = self.target, mine(body) != nil else { return }
            self.switchTo(target: SmartTarget(url: url, screenRect: .zero, sourcePaneID: target.sourcePaneID), rect: nil, anchor: anchor)
        }
        body.onBrowser = { [weak self] in self?.browse($0) }
        body.onGone = { [weak body] in mine(body)?.note(Strings.gone) }
        body.onFailure = { [weak self, weak body] in if mine(body) != nil { self?.setSource(true) } }
        body.onNoText = { [weak self, weak body] in
            guard let self, let card = mine(body) else { return }
            // As any file of a kind nobody here knows: there is no source to see and nothing to edit.
            self.facts?.kind = .other
            self.quickLookInstead(card, for: target) { (try? TextFile.read(target.url)) != nil }
        }
        body.onStuck = { [weak self, weak body] in
            guard let self, let card = mine(body), let target = self.target else { return }
            self.build(card, for: target)
        }
        return body
    }

    /// The note of a page that wants the network, over a strip the page leaves free for it.
    private func offerInternet(_ refers: Bool, _ body: PageBody, _ card: SmartCardView) {
        guard refers else {
            if body.footRoom > 0 { card.hideNote() }
            body.footRoom = 0
            return
        }
        let load = PillButton("load", title: Strings.load, primary: true)
        load.style = style
        load.action = { [weak self, weak body, weak card] in
            self?.pageIsOnline = true
            card?.hideNote()
            body?.footRoom = 0
            body?.openNetwork()
        }
        body.footRoom = 50
        card.note(Strings.internet, buttons: [load])
    }

    /// A web link that was clicked inside the card.
    private func browse(_ url: URL) {
        act(.openInBrowser, SmartTarget(url: url, screenRect: .zero, sourcePaneID: target?.sourcePaneID ?? ""))
    }

    /// What AVFoundation cannot play or PDFKit cannot read is Quick Look's, as every kind it knows, and so is a Markdown file
    /// that is no text. A file still being written is tried again at each change (`isWhole`).
    private func quickLookInstead(_ card: SmartCardView, for target: SmartTarget, until isWhole: @escaping @Sendable () async -> Bool) {
        let body = quickLook(target)
        var trying: Task<Void, Never>?
        body.onRefresh = { [weak self, weak body] in
            trying?.cancel()
            trying = Task {
                guard await isWhole(), !Task.isCancelled, let self, let body, let card = self.card, card.body === body else { return }
                self.build(card, for: target)
            }
        }
        card.set(body: body)
        CardMotion.crossFade(card.bodyHost)
        fillHeader(card)
        settleFrame(card)
        log?("card: this \(target.url.pathExtension) is Quick Look's")
        bodyReady()
    }

    private func bodyReady() {
        onReady?(facts.map { "\($0.kind)" } ?? "media", (CACurrentMediaTime() - opened) * 1000)
    }

    /// The body knows its shape now: the card glides to it, unless the pointer holds it.
    private func settleFrame(_ card: SmartCardView) {
        guard dragStart == nil else { return }
        let old = card.frame, new = frame(for: card)
        guard new != old else { return }
        card.frame = new
        card.layoutSubtreeIfNeeded()
        CardMotion.glide(card, from: old)
    }

    /// Before the app takes the card out of sight without closing it (the panel hides, another tab comes): a film or a
    /// sound stops where it is and waits, paused.
    public func stopPlaying() { card?.body?.stopPlaying() }

    private func fillHeader(_ card: SmartCardView) {
        guard let target, let facts else { return }
        let h = card.header
        if target.isWeb {
            h.set(symbol: "globe", name: target.url.host(percentEncoded: false) ?? target.url.absoluteString, folder: target.url.path(percentEncoded: false))
        } else {
            h.set(symbol: CardPaths.symbol(for: facts.kind), name: target.url.lastPathComponent, folder: CardPaths.folder(of: target.url))
        }
        let editing = isEditing
        h.isDirty = isShowingUnsaved
        if let line = editing ? codeBody?.pane.code.caretLine : target.line, !target.isWeb, facts.kind != .folder {
            h.line = editing ? "\(line)" : target.column.map { "\(line):\($0)" } ?? "\(line)"
        } else {
            h.line = nil
        }
        if let list, let i = list.items.firstIndex(where: { $0.target.url == target.url }) {
            h.status = Strings.position(i + 1, of: list.items.count)
        } else if editing {
            h.status = nil
        } else {
            h.status = keysLine
        }
        h.pill.setAccessibilityLabel(h.status)
        let s = style
        func pill(_ name: String, _ title: String, _ symbol: String, key: String? = nil, primary: Bool = false, _ act: @escaping () -> Void) -> PillButton {
            let b = PillButton(name, title: title, key: key, primary: primary)
            b.symbol = symbol
            b.style = s
            b.action = act
            return b
        }
        let close = IconButton("close", symbol: "xmark", label: Strings.close)
        close.style = s
        close.action = { [weak self] in self?.attemptClose() }
        func editor(primary: Bool = false) -> PillButton {
            pill("editor", Strings.vsCode, "chevron.left.forwardslash.chevron.right", key: "⌘O", primary: primary) { [weak self] in self?.perform(.openInEditor) }
        }
        var actions: [NSView] = []
        if editing {
            let save = pill("save", Strings.save, "square.and.arrow.down", key: "⌘S", primary: true) { [weak self] in self?.codeBody?.save() }
            save.isEnabled = isShowingUnsaved
            actions = [save, editor()]
        } else {
            switch facts.kind {
            case .code:
                actions = [pill("edit", Strings.edit, "pencil", primary: true) { [weak self] in self?.edit(atLine: nil) }, editor()]
            case .markdown, .table, .page:
                let seg = SegmentPill("mode", titles: [Strings.view, Strings.source], symbols: ["eye", "curlybraces"])
                seg.selected = showSource ? 1 : 0
                seg.style = s
                seg.onChange = { [weak self] i in self?.setSource(i == 1) }
                actions = [seg]
                if facts.kind == .page, !showSource {
                    actions.append(pill("browser", Strings.openInBrowser, "safari", primary: true) { [weak self] in self?.perform(.openInBrowser) })
                    break
                }
                if facts.size <= TextFile.editLimit { actions.append(pill("edit", Strings.edit, "pencil", primary: true) { [weak self] in self?.edit(atLine: nil) }) }
                actions.append(editor())
            case .bigText:
                actions = [editor(primary: true)]
            case .image, .pdf:
                actions = [pill("preview", Strings.openInPreview, "photo", primary: true) { [weak self] in self?.perform(.openInPreview) }]
            case .folder, .package, .media, .other, .unreadable:
                let finder = pill("finder", Strings.showInFinder, "folder", primary: true) { [weak self] in self?.perform(.revealInFinder) }
                finder.tipKey = Self.finderKey
                actions = [finder]
            case .web:
                actions = [pill("browser", Strings.openInBrowser, "safari", primary: true) { [weak self] in self?.perform(.openInBrowser) }]
            case .missing:
                actions = []
            }
        }
        // Text and code: wrapping long lines or not (⌥Z), before ✕.
        if codeBody != nil {
            let wrap = IconButton("wrap", symbol: "arrow.turn.down.left", label: Strings.wrapLines)
            wrap.style = s
            wrap.action = { [weak self] in self?.toggleWrap() }
            paintWrap(wrap)
            actions.append(wrap)
        }
        // Every file on this Mac can be shown in Finder: the kinds whose bright pill does something else get a round button.
        if showsInFinder, !actions.contains(where: { ($0 as? PillButton)?.name == "finder" }) {
            let finder = IconButton("finder", symbol: "folder", label: Strings.showInFinder)
            finder.set(label: Strings.showInFinder, key: Self.finderKey)
            finder.style = s
            finder.action = { [weak self] in self?.perform(.revealInFinder) }
            actions.append(finder)
        }
        h.set(actions: actions + [close])
        card.needsLayout = true
        // A card made narrow by its edges grows back to what its header needs now (Save, the Source segment), so the name
        // never goes under the buttons.
        if case .resized? = placed, dragStart == nil, self.card === card, card.frame.width < min(room.width, leastSize(card).width) {
            card.frame = frame(for: card)
        }
    }

    /// The key of "Reveal in Finder" in VS Code: Option-Command-R.
    static let finderKey = "⌥⌘R"
    private var showsInFinder: Bool {
        switch facts?.kind {
        case .web, .missing, nil: false
        default: true
        }
    }

    private func paintWrap(_ button: IconButton) {
        let wraps = preferences.wrapsLines
        button.isOn = wraps
        // What a press does.
        button.set(label: wraps ? Strings.dontWrapLines : Strings.wrapLines, key: "⌥Z")
    }

    /// The header's toggle and ⌥Z: long lines wrap or run off to the right; the next cards keep the choice.
    func toggleWrap() {
        preferences.wrapsLines.toggle()
        applyWrap()
        log?("card: lines \(preferences.wrapsLines ? "wrap" : "do not wrap")")
    }

    private func applyWrap() {
        codeBody?.pane.wraps = preferences.wrapsLines
        if let wrap = card?.header.actions.compactMap({ $0 as? IconButton }).first(where: { $0.name == "wrap" }) { paintWrap(wrap) }
    }

    /// The narrowest a card gets to stay clear of the mention, and the least height above or below it.
    static let narrowest: CGFloat = 380
    static let lowest: CGFloat = 180

    /// Card frame in the host. A card the user resized stays as it was put; one moved by its header keeps its corner and
    /// takes the rule's size for what it shows (a folder after a long file is as tall as the folder needs). Both inside
    /// the room.
    private func frame(for card: SmartCardView) -> CGRect {
        guard host != nil else { return .zero }
        switch placed {
        case let .resized(r)?:
            return fromTopLeft(Self.fit(r, in: room, least: leastSize(card)))
        case let .moved(corner)?:
            return fromTopLeft(Self.fit(CGRect(origin: corner, size: ruleFrame(for: card).size), in: room, least: .zero))
        case nil:
            return ruleFrame(for: card)
        }
    }

    /// The least size the edges leave a card: `smallest`, wider where its header's buttons need it.
    private func leastSize(_ card: SmartCardView) -> CGSize {
        CGSize(width: max(Self.smallest.width, ceil(card.header.leastWidth)), height: Self.smallest.height)
    }

    /// Whether a point just beyond the card (window coordinates) may take its rim: inside the room only, so the tab strip
    /// and the margins keep their clicks.
    private func rimReaches(_ point: NSPoint, of card: SmartCardView?) -> Bool {
        guard let host, let card, card === self.card else { return false }
        return fromTopLeft(room).contains(host.convert(point, from: nil))
    }

    /// The rule's frame: beside the mention (or left of the list), never over the mention. Where the side the rule picks
    /// is too narrow, the other side, then a narrower card, then above or below the mention.
    private func ruleFrame(for card: SmartCardView) -> CGRect {
        guard let host else { return .zero }
        let b = host.bounds
        let room = self.room
        // The width before 2026-12-19, the least a card gets where there is room for it.
        let base = min(room.width, min(660, max(520, b.width * 0.4)))
        var ideal = base
        // Text and code: as wide as their first lines need, up to three quarters of the host.
        if let contentWidth { ideal = max(base, min(contentWidth, room.width, b.width * 0.75)) }
        var tallest: CGFloat = 560
        // Text and code: the width and the height the user gave the last such card by its edges, each on its own.
        let text = card.body is CodeBody
        let chosenW = text ? chosenWidth : nil
        if let chosenW { ideal = min(room.width, max(min(leastSize(card).width, room.width), chosenW)) }
        if text, let chosenHeight { tallest = max(Self.smallest.height, chosenHeight) }
        func height(_ w: CGFloat, _ full: CGFloat) -> CGFloat {
            switch facts?.kind {
            case .folder: min(full, SmartCardView.headerHeight + ((card.body as? FolderBody)?.preferredHeight ?? 200) + SmartCardView.inset)
            case .web: min(full, 250)
            case .missing, .unreadable: min(full, 220)
            case .image: imageHeight(width: w).map { min(full, $0) } ?? full
            case .media:
                (card.body as? MediaBody).map {
                    min(full, max(200, SmartCardView.headerHeight + $0.wantedHeight(width: w - 2 * SmartCardView.inset) + SmartCardView.inset))
                } ?? full
            case .table where card.body is TableBody:
                min(full, max(200, SmartCardView.headerHeight + ((card.body as? TableBody)?.preferredHeight ?? 300) + SmartCardView.inset))
            default: full
            }
        }
        let full = min(tallest, room.height)
        if let list {
            let l = topLeft(list.frame)
            // Left of the list: wider than before only where there is room for it there.
            let w = min(ideal, max(base, l.minX - 12 - room.minX))
            let h = height(w, full)
            return fromTopLeft(CGRect(x: max(room.minX, l.minX - 12 - w), y: l.minY, width: w, height: h))
        }
        let m = mention.map(topLeft) ?? CGRect(x: 0, y: room.minY, width: 1, height: 1)
        let gap: CGFloat = 12
        // Room beside the mention, on the side the rule picks first.
        let right = (true, room.maxX - (m.maxX + gap)), left = (false, m.minX - gap - room.minX)
        let sides = m.midX < b.width * 0.52 ? [right, left] : [left, right]
        let below = room.maxY - (m.maxY + gap), above = m.minY - gap - room.minY
        // Above or below, at full width, centred on the mention.
        func vertical() -> CGRect {
            let x = min(max(room.minX, m.midX - ideal / 2), room.maxX - ideal)
            let h = height(ideal, min(full, max(below, above)))
            let y = below >= above ? m.maxY + gap : m.minY - gap - h
            return fromTopLeft(CGRect(x: x, y: y, width: ideal, height: h))
        }
        // A width the user chose is kept whole above or below the mention before it is narrowed beside it.
        let wholeAboveOrBelow = chosenW != nil && max(below, above) >= height(ideal, full)
        let beside: (right: Bool, width: CGFloat)? = if let s = sides.first(where: { $0.1 >= ideal }) {
            (s.0, ideal)
        } else if !wholeAboveOrBelow, let s = sides.max(by: { $0.1 < $1.1 }), s.1 >= min(Self.narrowest, ideal) {
            (s.0, min(ideal, floor(s.1)))
        } else {
            nil
        }
        if let beside {
            let w = beside.width, h = height(w, full)
            let x = beside.right ? room.maxX - w : room.minX
            let y = min(max(room.minY, m.minY - h * 0.32), room.maxY - h)
            return fromTopLeft(CGRect(x: x, y: y, width: w, height: h))
        }
        // Too narrow beside it: above or below.
        if max(below, above) >= Self.lowest { return vertical() }
        // Nowhere clear of it: the side with more room.
        let h = height(ideal, full)
        return fromTopLeft(CGRect(x: right.1 >= left.1 ? room.maxX - ideal : room.minX, y: min(max(room.minY, m.minY - h * 0.32), room.maxY - h), width: ideal, height: h))
    }

    /// Where cards and the list may be: the host inside `insets`, top-left coordinates.
    private var room: CGRect {
        guard let host else { return .zero }
        let b = host.bounds
        return CGRect(x: insets.left, y: insets.top, width: max(200, b.width - insets.left - insets.right), height: max(120, b.height - insets.top - insets.bottom))
    }

    /// A frame the user chose, inside the room: no larger than it, no smaller than `least`, moved in where it sticks out.
    static func fit(_ r: CGRect, in room: CGRect, least: CGSize = smallest) -> CGRect {
        let w = min(room.width, max(min(least.width, room.width), r.width))
        let h = min(room.height, max(min(least.height, room.height), r.height))
        return CGRect(x: max(room.minX, min(r.minX, room.maxX - w)), y: max(room.minY, min(r.minY, room.maxY - h)), width: w, height: h)
    }

    /// `f` (top-left coordinates) taken by `grip` and pulled by `d`: the edges it holds follow the pointer, no further than
    /// the room and no closer together than `least`; the header moves the whole card, inside the room.
    static func dragged(_ f: CGRect, _ grip: CardGrip, by d: CGVector, in room: CGRect, least: CGSize = smallest) -> CGRect {
        if grip == .move {
            return CGRect(x: max(room.minX, min(f.minX + d.dx, room.maxX - f.width)), y: max(room.minY, min(f.minY + d.dy, room.maxY - f.height)),
                          width: f.width, height: f.height)
        }
        let minW = min(least.width, room.width), minH = min(least.height, room.height)
        var minX = f.minX, maxX = f.maxX, minY = f.minY, maxY = f.maxY
        if grip.movesLeft { minX = min(max(room.minX, f.minX + d.dx), f.maxX - minW) }
        if grip.movesRight { maxX = max(min(room.maxX, f.maxX + d.dx), f.minX + minW) }
        if grip.movesTop { minY = min(max(room.minY, f.minY + d.dy), f.maxY - minH) }
        if grip.movesBottom { maxY = max(min(room.maxY, f.maxY + d.dy), f.minY + minH) }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// The card's edges and header, while the pointer holds them: the frame follows at once (no spring), and the text is laid
    /// out again at every step. A text or code card's new width or height is remembered for the next such cards (only the
    /// axis its edge moved); a move only for this card.
    private func drag(_ grip: CardGrip, _ phase: CardDragPhase, _ point: NSPoint) {
        guard let host, let card else { return }
        let local = host.convert(point, from: nil)
        let p = host.isFlipped ? local : CGPoint(x: local.x, y: host.bounds.height - local.y)
        switch phase {
        case .began:
            card.layer?.removeAllAnimations()
            dragStart = (p, topLeft(card.frame), leastSize(card))
        case .changed, .ended:
            guard let start = dragStart else { return }
            let r = Self.dragged(start.frame, grip, by: CGVector(dx: p.x - start.point.x, dy: p.y - start.point.y), in: room, least: start.least)
            if r != topLeft(card.frame) {
                card.frame = fromTopLeft(r)
                card.layoutSubtreeIfNeeded()
            }
            if r != start.frame {
                // An edge pins the whole frame; the header only the corner, unless the user had sized this card already.
                if grip != .move { placed = .resized(r) } else if case .resized? = placed { placed = .resized(r) } else { placed = .moved(r.origin) }
            }
            guard phase == .ended else { return }
            dragStart = nil
            guard r != start.frame else { return }
            if grip != .move, card.body is CodeBody {
                if grip.movesLeft || grip.movesRight { chosenWidth = r.width }
                if grip.movesTop || grip.movesBottom { chosenHeight = r.height }
            }
            log?("card: \(grip == .move ? "moved" : "resized") to \(Int(r.minX)),\(Int(r.minY)) \(Int(r.width))x\(Int(r.height))")
        }
    }

    /// As tall as the picture needs at this width, so it is not lost in an empty frame.
    private func imageHeight(width w: CGFloat) -> CGFloat? {
        guard let target, let ratio = CardPaths.aspect(ofImage: target.url) else { return nil }
        let pad: CGFloat = 14
        let body = (w - 2 * SmartCardView.inset - 2 * pad) * ratio + 2 * pad
        return max(240, SmartCardView.headerHeight + body + SmartCardView.inset)
    }

    private func listFrame(_ list: SmartListView) -> CGRect {
        guard let host else { return .zero }
        let b = host.bounds
        let w = min(SmartListView.width, b.width - insets.left - insets.right)
        let h = min(list.preferredHeight, b.height - insets.top - insets.bottom)
        return fromTopLeft(CGRect(x: b.width - insets.right - w, y: insets.top, width: w, height: h))
    }

    /// Host coordinates ↔ a top-left origin, whatever the host's flip.
    private func topLeft(_ r: CGRect) -> CGRect {
        guard let host, !host.isFlipped else { return r }
        return CGRect(x: r.minX, y: host.bounds.height - r.maxY, width: r.width, height: r.height)
    }
    private func fromTopLeft(_ r: CGRect) -> CGRect { topLeft(r) }

    private func relayout() {
        if let list { list.frame = listFrame(list) }
        // Not while the pointer holds the card: its frame is the pointer's.
        if let card, dragStart == nil { card.frame = frame(for: card) }
    }

    // MARK: editing and the other kinds

    /// From the rendered view the source comes first; its text is read off the main thread, and editing starts with it.
    func edit(atLine line: Int?) {
        guard let card, let facts else { return }
        if facts.kind.hasSource, !showSource {
            setSource(true)
            editWhenReady = .some(line)
        }
        guard let body = codeBody, body.canEdit else { return }
        if card.window?.firstResponder.map({ inside($0, card) }) != true { rememberFocus() }
        body.beginEditing(atLine: line ?? target?.line)
        fillHeader(card)
        refreshKeys()
    }

    private func setSource(_ on: Bool) {
        guard let card, let target, showSource != on else { return }
        if !on, isShowingUnsaved { askUnsaved(for: .leaveEditing); return }
        showSource = on
        let old = card.frame
        build(card, for: target)
        card.frame = frame(for: card)
        CardMotion.glide(card, from: old)
        CardMotion.crossFade(card.bodyHost)
    }

    private func codeEvent(_ event: CodeBody.Event) {
        guard let card else { return }
        let s = style
        func button(_ name: String, _ title: String, primary: Bool = false, _ act: @escaping () -> Void) -> PillButton {
            let b = PillButton(name, title: title, primary: primary)
            b.style = s
            b.action = act
            return b
        }
        switch event {
        case let .ready(ms):
            onReady?(facts.map { "\($0.kind)" } ?? "code", (CACurrentMediaTime() - opened) * 1000)
            lastLoadMs = codeBody?.loadMs ?? 0
            if let line = editWhenReady { editWhenReady = nil; edit(atLine: line) }
            log?("card: ready in \(String(format: "%.1f", ms)) ms; read and colour off the main thread, \(String(format: "%.1f", lastLoadMs)) ms on it")
        case .dirty, .editing:
            fillHeader(card)
        case let .caret(line):
            if card.header.line != "\(line)" { card.header.line = "\(line)" }
        case let .updated(line):
            card.note(Strings.updated(line: line))
        case .changedOnDisk:
            card.note(Strings.changedOnDisk, buttons: [button("reload", Strings.reload, primary: true) { [weak self] in self?.codeBody?.reload() }])
        case .refused:
            card.note(Strings.newerOnDisk, buttons: [button("reload", Strings.reload, primary: true) { [weak self] in self?.codeBody?.reload() }])
        case .saved:
            card.note(Strings.saved)
            fillHeader(card)
            finishIntent(saved: true)
        case .reloaded:
            card.note(Strings.reloaded)
            fillHeader(card)
        case .gone:
            card.note(Strings.gone)
        case let .failed(reason):
            card.note(Strings.couldNotSave(reason))
        case .unencodable:
            card.note(Strings.encodingProblem)
        case let .problem(p):
            let note = NoteBody(text: p == .noPermission ? Strings.unreadable : Strings.missing, symbol: p == .noPermission ? "lock" : "questionmark.folder", style: s)
            card.set(body: note)
        }
    }

    /// The note that asks what to do with unsaved edits, for `new`. A question of the app's stays until it is answered:
    /// a second one joins it, and a close, a switch or a click outside meanwhile only shows it again.
    private func askUnsaved(for new: Intent) {
        switch (intent, new) {
        case let (.confirm(waiting)?, .confirm(more)): intent = .confirm(waiting + more)
        case (.confirm?, _): break
        default: intent = new
        }
        guard let card else { return }
        let s = style
        func button(_ name: String, _ title: String, primary: Bool = false, _ act: @escaping () -> Void) -> PillButton {
            let b = PillButton(name, title: title, primary: primary)
            b.style = s
            b.action = act
            return b
        }
        var buttons = [
            button("save", Strings.save, primary: true) { [weak self] in self?.codeBody?.save() },
            button("discard", Strings.discard) { [weak self] in self?.codeBody?.discard(); self?.finishIntent(saved: false) },
        ]
        if case .confirm = intent { buttons.append(button("cancel", Strings.cancel) { [weak self] in self?.cancelIntent() }) }
        card.note(Strings.unsaved, buttons: buttons)
    }

    /// The edits were saved or thrown away: do what was asked.
    private func finishIntent(saved: Bool) {
        guard let intent else { return }
        self.intent = nil
        card?.hideNote()
        switch intent {
        case .close: _ = closeCard()
        case .leaveEditing:
            codeBody?.endEditing()
            if showSource, facts?.kind.hasSource == true { setSource(false) }
            if let card { fillHeader(card) }
            takeKeys(card)
        case let .confirm(answers):
            codeBody?.endEditing()
            _ = closeCard()
            answers.forEach { $0(true) }
        case let .switchTo(t):
            codeBody?.endEditing()
            switchTo(target: t)
        case .follow:
            codeBody?.endEditing()
            listSelectionChanged()
        }
    }

    private func cancelIntent() {
        let waiting = intent
        intent = nil
        card?.hideNote()
        if case let .confirm(answers)? = waiting { answers.forEach { $0(false) } }
    }

    private func perform(_ action: SmartCardAction) {
        guard var t = target else { return }
        if action == .openInEditor, let body = codeBody, body.isEditing {
            t.line = body.pane.code.caretLine
            t.column = body.pane.code.caretColumn
        }
        log?("action: \(action.rawValue) \(t.url.isFileURL ? t.url.path : t.url.absoluteString)\(t.line.map { ":\($0)" } ?? "")\(t.column.map { ":\($0)" } ?? "")")
        onAction?(action, t)
    }

    /// The primary action of a list row: what its card's bright button does.
    private func primary(for item: ListItem) -> SmartCardAction {
        switch item.facts.kind {
        case .web: .openInBrowser
        case .image, .pdf: .openInPreview
        case .folder, .package, .media, .other, .missing, .unreadable: .revealInFinder
        case .code, .bigText, .markdown, .table, .page: .openInEditor
        }
    }

    // MARK: closing

    /// Space, Esc, ✕, ⌘W, a click outside: closes unless there are unsaved edits, which get a note instead.
    @discardableResult
    func attemptClose() -> Bool {
        guard card != nil else { return true }
        if isShowingUnsaved {
            askUnsaved(for: .close)
            takeKeys(card)
            return false
        }
        return closeCard()
    }

    @discardableResult
    private func closeCard(animated: Bool = true) -> Bool {
        guard let card else { return true }
        let hadKeys = cardHasKeys
        let waiting = intent
        self.card = nil
        intent = nil
        placed = nil
        dragStart = nil
        remove(card, animated: animated)
        if hadKeys { if let list { window?.makeFirstResponder(list) } else { giveBackFocus() } }
        if list == nil { finish() } else { refreshKeys() }
        log?("card: closed")
        // The app's question is settled: nothing unsaved is left.
        if case let .confirm(answers)? = waiting { answers.forEach { $0(true) } }
        return true
    }

    private func remove(_ view: NSView, animated: Bool) {
        (view as? SmartCardView)?.body?.close()
        guard animated else { return view.removeFromSuperview() }
        CardMotion.vanish(view) { view.removeFromSuperview() }
    }

    @discardableResult
    private func closeList() -> Bool {
        if card != nil, !attemptClose() { return false }
        guard let list else { return true }
        let hadKeys = listHasKeys
        self.list = nil
        remove(list, animated: true)
        if hadKeys { giveBackFocus() }
        onSelect?(nil)
        finish()
        log?("list: closed")
        return true
    }

    private func finish() {
        guard card == nil, list == nil else { return }
        uninstall()
        target = nil
        returnFocus = nil
        onClosed?()
    }

    // MARK: focus

    private func rememberFocus() {
        guard let window, let fr = window.firstResponder, !inside(fr, card), !inside(fr, list), fr !== window else { return }
        returnFocus = fr
    }

    private func takeKeys(_ view: NSView?) {
        guard let view, let window else { return }
        if !inside(window.firstResponder, view) {
            rememberFocus()
            window.makeFirstResponder(view)
        }
        refreshKeys()
    }

    private func giveBackFocus() {
        guard let window else { return }
        let back = returnFocus ?? target.flatMap { t in paneView?(t.sourcePaneID) }
        window.makeFirstResponder(back)
        returnFocus = nil
    }

    /// Who has the keys, for the header's pill.
    private var keysLine: String { cardHasKeys ? card?.body?.keysHint ?? Strings.spaceEscCloses : Strings.keysInTerminal }

    private func refreshKeys() {
        let c = cardHasKeys, l = listHasKeys
        if card?.hasKeys != c || list?.hasKeys != l {
            card?.hasKeys = c
            list?.hasKeys = l
        }
        if let card, !isEditing, list == nil {
            let status = keysLine
            if card.header.status != status { card.header.status = status }
        }
    }

    // MARK: event routing

    private func install() {
        if keyMonitor == nil {
            keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
                MainActor.assumeIsolated { self?.handle(key: event) ?? false } ? nil : event
            }
        }
        // Still on from a held Esc (`escapeHeld`): the rest of the watch is set up again only when it was taken down.
        guard focusObservation == nil else { return }
        if mouseMonitor == nil {
            mouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
                MainActor.assumeIsolated { self?.handle(mouse: event) ?? false } ? nil : event
            }
        }
        focusObservation = window?.observe(\.firstResponder, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.refreshKeys() }
        }
    }

    private func uninstall() {
        // A held Esc that closed the card keeps the key watch until it ends (`endHeldEscape`).
        if !escapeHeld { removeKeyMonitor() }
        focusObservation = nil
        // A click that closed the card is swallowed whole: the mouse watch stays until its button comes up.
        if !swallowing { removeMouseMonitor() }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// The held Esc ended (released, or another key pressed): its repeats are nobody's business here any more.
    private func endHeldEscape() {
        escapeHeld = false
        if card == nil, list == nil { removeKeyMonitor() }
    }

    private func removeMouseMonitor() {
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor) }
        mouseMonitor = nil
        swallowing = false
    }

    /// The local mouse monitor, also called directly by tests with synthetic events. True: the event is used up.
    public func handle(mouse event: NSEvent) -> Bool {
        if swallowing, event.type == .leftMouseDragged { return true }
        if swallowing, event.type == .leftMouseUp {
            swallowing = false
            if card == nil, list == nil { removeMouseMonitor() }
            return true
        }
        guard card != nil || list != nil, let host, let window = host.window, event.window === window else { return false }
        switch event.type {
        case .leftMouseDown:
            let p = host.convert(event.locationInWindow, from: nil)
            // The card, and its rim just beyond its edge (`CardGrips.outside`): a press that misses the edge by a point or
            // two resizes it rather than closing it.
            if let card, card.frame.contains(p) || card.grips.grip(at: card.grips.convert(p, from: host)) != nil {
                if !cardHasKeys { takeKeys(card) }
                DispatchQueue.main.async { [weak self] in self?.refreshKeys() }
                return false
            }
            if let list, list.frame.contains(p) {
                if !listHasKeys { takeKeys(list) }
                return false
            }
            guard host.bounds.contains(p), !host.isHidden else { return false }
            if let hit = window.contentView?.hitTest(window.contentView?.convert(event.locationInWindow, from: nil) ?? .zero),
               !hit.isDescendant(of: host) || clickPassesThrough?(hit) == true { return false }
            // A ⌘-click belongs to SmartKit: on a target it switches the card, elsewhere it is the program's.
            if event.modifierFlags.contains(.command) { return false }
            swallowing = true
            log?("click outside: \(card != nil ? "card" : "list") closes, the click is swallowed")
            if list != nil { closeList() } else { attemptClose() }
            return true
        default:
            return false
        }
    }

    /// The local key monitor, also reached from the card's and the list's `keyDown` and from tests. True: used up.
    /// Only while the card or the list holds the focus; otherwise every key is the program's.
    public func handle(key event: NSEvent) -> Bool {
        // Esc's release ends a held Esc; the release itself goes on as before.
        if event.type == .keyUp {
            if event.keyCode == 53, escapeHeld { endHeldEscape() }
            return false
        }
        guard event.type == .keyDown, let window, event.window === window || event.window == nil else { return false }
        // The note that a preview cannot be scrolled goes with the next key, wherever that key goes.
        if let passing = passingNote {
            passingNote = nil
            if card?.noteText == passing { card?.hideNote() }
        }
        // A held Esc does one thing, at its first press (leave editing, cancel the question, close the card or the list):
        // its repeats do nothing more, neither here nor, once the card is gone, in the program.
        if event.keyCode == 53, event.isARepeat, escapeHeld || listHasKeys || cardHasKeys { return true }
        if !event.isARepeat, escapeHeld { endHeldEscape() }
        let hasKeys = listHasKeys || cardHasKeys
        // A plain Esc with the keys here is always the card's or the list's (the find bar's at most); others close the
        // card and go on to the program, and so may their repeats.
        if hasKeys, event.keyCode == 53, !event.isARepeat,
           event.modifierFlags.intersection([.command, .shift, .option, .control]).isEmpty { escapeHeld = true }
        if listHasKeys { return listKey(event) }
        if cardHasKeys { return cardKey(event) }
        return false
    }

    /// For `describe`: how the open card was placed.
    private var placedName: String {
        switch placed {
        case .moved?: "moved"
        case .resized?: "resized"
        case nil: "rule"
        }
    }

    /// For tests: the key watch is on (while the card or the list is open, and to the end of a held Esc that closed them).
    var watchesKeys: Bool { keyMonitor != nil }

    private enum Key { case space, escape, enter, up, down, pageUp, pageDown, home, end, other }
    private func key(_ e: NSEvent) -> Key {
        switch e.keyCode {
        case 49: .space
        case 53: .escape
        case 36, 76: .enter
        case 126: .up
        case 125: .down
        case 116: .pageUp
        case 121: .pageDown
        case 115: .home
        case 119: .end
        default: .other
        }
    }

    private func command(_ e: NSEvent) -> (flags: NSEvent.ModifierFlags, char: String)? {
        let flags = e.modifierFlags.intersection([.command, .shift, .option, .control])
        guard flags.contains(.command) else { return nil }
        return (flags, e.charactersIgnoringModifiers?.lowercased() ?? "")
    }

    /// ⌥Z: Z by its letter, or by its key (`kVK_ANSI_Z`) where the layout has no ASCII letter there (Russian and Ukrainian
    /// я, Greek ζ), so the shortcut the tooltip names works in every language the app speaks.
    static func isOptionZ(_ e: NSEvent) -> Bool { isKey(e, "z", code: 6, .option) }

    /// ⌥⌘R (`kVK_ANSI_R`), in the same way.
    static func isFinderKey(_ e: NSEvent) -> Bool { isKey(e, "r", code: 15, [.option, .command]) }

    /// A shortcut by its letter, or by its key where the layout has no ASCII letter there.
    static func isKey(_ e: NSEvent, _ letter: String, code: UInt16, _ flags: NSEvent.ModifierFlags) -> Bool {
        guard e.modifierFlags.intersection([.command, .shift, .option, .control]) == flags else { return false }
        let base = e.charactersIgnoringModifiers?.lowercased() ?? ""
        if base == letter { return true }
        return e.keyCode == code && !base.isEmpty && !base.unicodeScalars.allSatisfy(\.isASCII)
    }

    /// ⌥Z types a letter a language writes with on this layout (Polish Pro ż, French Â, a Cyrillic letter), not the Ω of
    /// the US, Turkish and German layouts.
    static func typesALetter(_ e: NSEvent) -> Bool {
        guard let c = e.characters, c.count == 1, let letter = c.first, letter.isLetter else { return false }
        return !letter.unicodeScalars.contains { $0.value == 0x03A9 || $0.value == 0x2126 }
    }

    private func cardKey(_ e: NSEvent) -> Bool {
        guard let card, let window else { return false }
        let plain = e.modifierFlags.intersection([.command, .shift, .option, .control]).isEmpty
        let k = key(e)
        // ⌥Z, as in VS Code: long lines wrap or not, reading or editing. Held, it toggles once. Where ⌥Z types a letter
        // (Polish Pro ż, French Â), that letter is the text's while editing or in the find field.
        if let body = codeBody, Self.isOptionZ(e) {
            let fr = window.firstResponder
            let typing = body.isEditing || (fr is NSText && fr !== body.code && inside(fr, card))
            if !(typing && Self.typesALetter(e)) {
                if !e.isARepeat { toggleWrap() }
                return true
            }
        }
        // ⌥⌘R, as in VS Code: Finder shows the file, also while editing. Held, it does so once.
        if showsInFinder, Self.isFinderKey(e) {
            if !e.isARepeat { perform(.revealInFinder) }
            return true
        }
        if let body = codeBody, body.isEditing {
            let fr = window.firstResponder
            let inFind = fr !== body.code && inside(fr, card)
            if let (flags, c) = command(e) {
                switch (flags, c) {
                case (.command, "s"): body.save()
                case (.command, "f"): body.code.find(.showFindInterface)
                case (.command, "g"): body.code.find(.nextMatch)
                case ([.command, .shift], "g"): body.code.find(.previousMatch)
                case (.command, "w"): attemptClose()
                case (.command, "o"): perform(.openInEditor)
                case (.command, "z"), ([.command, .shift], "z"), (.command, "c"), (.command, "x"), (.command, "v"), (.command, "a"):
                    if !StandardEditKeys.handle(e, in: window) { return false }
                default: return false
                }
                return true
            }
            if k == .escape, plain {
                if card.noteText != nil, !card.noteButtons.isEmpty { cancelIntent(); return true }
                if inFind { return false }
                if body.endEditing() {
                    // A page: what the edits made of it.
                    if facts?.kind == .page { setSource(false) } else { fillHeader(card) }
                    takeKeys(card)
                } else {
                    askUnsaved(for: .leaveEditing)
                }
                return true
            }
            return false
        }
        // Something in the body takes typing (a page that was clicked, a password field): Esc and the card's ⌘ keys stay here.
        if card.body?.takesTyping == true {
            if let (flags, c) = command(e) {
                switch (flags, c) {
                case (.command, "w"): attemptClose()
                case (.command, "o"): perform(.openInEditor)
                default: return StandardEditKeys.handle(e, in: window)
                }
                return true
            }
            guard k == .escape, plain else { return false }
            attemptClose()
            return true
        }
        // The find field (⌘F while reading) types its own letters and takes Return and Esc, as while editing; ⌘ keys stay
        // the card's. Before 2026-12-19 a letter there closed the card and went to the terminal.
        if let body = codeBody, let fr = window.firstResponder as? NSText, fr !== body.code, inside(fr, card), command(e) == nil { return false }
        if let (flags, c) = command(e) {
            switch (flags, c) {
            case (.command, "w"): attemptClose()
            case (.command, "o"): if facts?.kind != .web { perform(.openInEditor) } else { return false }
            case (.command, "f"): guard let body = codeBody else { return false }; body.code.find(.showFindInterface)
            case (.command, "g"): guard let body = codeBody else { return false }; body.code.find(.nextMatch)
            case (.command, "c"), (.command, "a"): return StandardEditKeys.handle(e, in: window)
            default: return false
            }
            return true
        }
        // The question about unsaved edits: Return saves, Esc cancels. Other notes with a button leave the keys alone.
        if intent != nil, card.noteText != nil, !card.noteButtons.isEmpty {
            if k == .escape { cancelIntent(); return true }
            if k == .enter { card.noteButtons.first?.fire(); return true }
        }
        if card.body?.take(key: e) == true { return true }
        let quickLookFocused = card.body is QuickLookBody && window.firstResponder !== card
        switch k {
        case .space where plain, .escape where plain:
            attemptClose()
            return true
        case .up, .down, .pageUp, .pageDown, .home, .end:
            if quickLookFocused { return false }
            guard let body = card.body else { return true }
            let n: Int = switch k {
            case .up: -3
            case .down: 3
            case .pageUp: -body.pageRows
            case .pageDown: body.pageRows
            case .home: -1_000_000
            default: 1_000_000
            }
            _ = body.scroll(rows: n)
            return true
        default:
            // Return, letters and everything else: the card closes and the key goes to the program.
            if attemptClose() { forward(e) }
            return true
        }
    }

    private func listKey(_ e: NSEvent) -> Bool {
        guard let list else { return false }
        let plain = e.modifierFlags.intersection([.command, .shift, .option, .control]).isEmpty
        // ⌥⌘R: Finder shows the selected row's file.
        if Self.isFinderKey(e), let item = list.selectedItem, !item.target.isWeb, item.facts.kind != .missing {
            if !e.isARepeat { act(.revealInFinder, item.target) }
            return true
        }
        if let (flags, c) = command(e) {
            switch (flags, c) {
            case (.command, "w"): closeList()
            case (.command, "o"):
                if let item = list.selectedItem, !item.target.isWeb { target = target ?? item.target; act(.openInEditor, item.target) }
            default: return false
            }
            return true
        }
        switch key(e) {
        case .up: list.move(-1)
        case .down: list.move(1)
        case .space where plain: togglePreview()
        case .enter:
            if let item = list.selectedItem { act(primary(for: item), item.target) }
        case .escape where plain:
            if card != nil { attemptClose() } else { closeList() }
        default:
            // Letters go to the terminal: the list and the card close first.
            if closeList() { forward(e) }
        }
        return true
    }

    private func act(_ action: SmartCardAction, _ t: SmartTarget) {
        log?("action: \(action.rawValue) \(t.url.isFileURL ? t.url.path : t.url.absoluteString)\(t.line.map { ":\($0)" } ?? "")")
        onAction?(action, t)
    }

    /// Space in the list: the selected row's card beside the list, or closes it. The keys stay in the list.
    private func togglePreview() {
        guard let list, let host, let item = list.selectedItem else { return }
        if card != nil { attemptClose(); return }
        let rect = list.frame
        show(target: item.target, from: CGRect(x: rect.minX, y: rect.minY + 40, width: 20, height: 20), in: host, keysToCard: false)
        window?.makeFirstResponder(list)
        refreshKeys()
    }

    private func listSelectionChanged() {
        guard let list else { return }
        onSelect?(list.selectedItem?.target)
        if let card, let item = list.selectedItem {
            if isShowingUnsaved { askUnsaved(for: .follow); return }
            target = item.target
            let old = card.frame
            startOver(for: item.target)
            build(card, for: item.target)
            card.frame = frame(for: card)
            CardMotion.glide(card, from: old)
            CardMotion.crossFade(card.bodyHost)
        }
        if let card { fillHeader(card) }
    }

    /// The key that closed the card or the list goes on to where the keys went back to.
    private func forward(_ e: NSEvent) {
        guard let window = e.window ?? host?.window else { return }
        log?("key goes to the program: \(e.charactersIgnoringModifiers.map { $0.unicodeScalars.map { $0.value < 32 ? "^\($0.value)" : String($0) }.joined() } ?? "?")")
        window.sendEvent(e)
    }

    // MARK: for the demo and tests

    /// Presses a button of the card's header or note by its name (edit, save, editor, preview, finder, browser, close,
    /// reload, load, discard, cancel), a segment ("view", "source") or one under a film ("play", "mute").
    public func press(_ name: String) -> Bool {
        guard let card else { return false }
        if name == "view" || name == "source", let seg = card.header.actions.compactMap({ $0 as? SegmentPill }).first {
            seg.select(name == "source" ? 1 : 0)
            return true
        }
        let buttons = card.noteButtons + card.header.actions.compactMap { $0 as? PillButton }
        if let b = buttons.first(where: { $0.name == name }), b.isEnabled { b.fire(); return true }
        let bar = (card.body as? MediaBody)?.bar
        if let c = (card.header.actions + [bar?.play, bar?.mute].compactMap(\.self)).compactMap({ $0 as? IconButton }).first(where: { $0.name == name }) { c.action?(); return true }
        return false
    }

    /// The code view, for the demo's typing and tests.
    public var codeView: NSTextView? { codeBody?.code }
    public var cardView: NSView? { card }
    public var listView: NSView? { list }

    /// What a film, a page or a PDF in the card is doing, for ctl and tests: figures only, no name.
    public var bodyState: String? {
        // l10n-scan: off
        switch card?.body {
        case let media as MediaBody:
            guard let c = media.controls else { return "media loading" }
            return "media playing=\(c.isPlaying) time=\(String(format: "%.2f", c.time)) of \(String(format: "%.2f", c.duration)) muted=\(c.isMuted) bar=\(c.barShown) size=\(media.file?.size.map { "\(Int($0.width))x\(Int($0.height))" } ?? "-")"
        case let page as PageBody:
            return "page shown=\(page.told) network=\(page.networkIsOpen ? "open" : "closed") typing=\(page.takesTyping)"
        case let body as PDFBody:
            let document = body.pdf.document
            return "pdf pages=\(document?.pageCount ?? 0) page=\(body.pdf.currentPage.flatMap { document?.index(for: $0) }.map { $0 + 1 } ?? 0) locked=\(document?.isLocked ?? false)"
        default:
            return nil
        }
        // l10n-scan: on
    }

    public var describe: String {
        var parts: [String] = []
        if let card, let target {
            // l10n-scan: off (the state for ctl and tests, not UI)
            parts.append("card=\(target.isWeb ? target.url.absoluteString : target.url.lastPathComponent) kind=\(facts.map { "\($0.kind)" } ?? "?") frame=\(card.frame.integral)")
            parts.append("keys=\(cardHasKeys ? "card" : listHasKeys ? "list" : "elsewhere") editing=\(isEditing) unsaved=\(isShowingUnsaved) source=\(showSource) wrap=\(preferences.wrapsLines) placed=\(placedName) chosen=\(chosenWidth.map { "\(Int($0))" } ?? "-")x\(chosenHeight.map { "\(Int($0))" } ?? "-")")
            parts.append("header=[\(card.header.name.stringValue) | line \(card.header.line ?? "-") | \(card.header.folder.stringValue) | \(card.header.status ?? "-")] buttons=\(card.header.actions.map { ($0 as? PillButton)?.name ?? ($0 as? IconButton)?.name ?? ($0 as? SegmentPill)?.name ?? "?" })")
            parts.append("header frames: " + card.header.subviews.filter { !$0.isHidden }.map { "\(type(of: $0))\($0.frame.integral)" }.joined(separator: " "))
            if let note = card.noteText { parts.append("note=\(note) [\(card.noteButtons.map(\.name).joined(separator: ","))]") }
            if let body = codeBody {
                parts.append("code lines=\(body.code.lineCount) offset=\(body.code.lineOffset) caret=\(body.code.caretLine):\(body.code.caretColumn) visible=\(body.code.visibleLines.map { "\($0.lowerBound + 1 + body.code.lineOffset)-\($0.upperBound + body.code.lineOffset)" } ?? "-") stale=\(body.isStale) undo=\(body.code.undoManager.map { "\($0.groupingLevel)/\($0.canUndo)/\($0.canRedo)" } ?? "-")")
            }
            if let state = bodyState { parts.append(state) }
            if let folder = card.body as? FolderBody { parts.append("folder entries=\(folder.entries.map(\.name)) total=\(folder.total)") }
        } else {
            parts.append("card=none")
        }
        if let list {
            parts.append("list=\(list.items.count) selected=\(list.selected) [\(list.items.map { "\($0.section):\($0.name)" }.joined(separator: ", "))]")
            // l10n-scan: on
        }
        parts.append("firstResponder=\(window?.firstResponder.map { String(describing: type(of: $0)) } ?? "nil")")
        return parts.joined(separator: "\n")
    }
}
