// What a verified target does when it is chosen. One place for every rule:
//   - http(s) opens in the background, the panel stays in front;
//   - any other scheme asks first, in a small glass question; schemes that run code never open;
//   - an app is only shown in Finder, never started; executables never run;
//   - images and PDF go to Apple's Preview by bundle id;
//   - a folder of this Mac opens in Finder (the setting's default; ⌥⌘-click shows the card), or goes to the card;
//   - other files go to the card (SmartPresenter).
import AppKit
import SideChannel

/// Optional: a presenter that says whether its card is open, so that a second ⌘-click moves the card.
@MainActor
public protocol SmartPresenterState: AnyObject {
    var isShowingCard: Bool { get }
}

@MainActor
public final class SmartRouter {
    public let opener: any SmartOpener
    public weak var presenter: (any SmartPresenter)?
    /// Bundle id of the editor for ⌘O (settings).
    public var editorID = EditorCatalog.defaultID
    /// ⌘-click on a folder of this Mac (settings). The same default as the settings' (`SmartFolderAction.standard`, Finder);
    /// the app sets the stored value (`SmartFeature`), the bench and the tests written for the card set `.card` themselves.
    public var folderAction = SmartFolderAction.standard
    /// "New Tab Here" for a folder; the item is left out when nil.
    public var onNewTab: ((URL) -> Void)?
    /// Everything the router did, as short lines (bench, log).
    public var onAction: ((String) -> Void)?

    weak var openMenu: SmartMenuView?
    weak var openQuestion: LinkQuestionView?

    public init(opener: any SmartOpener = WorkspaceOpener()) {
        self.opener = opener
    }

    var listsTargets: Bool { presenter != nil }

    /// The editor for ⌘O: the one from settings when it is installed, else the first installed one (as the settings view
    /// shows it), nil when none is.
    var editor: (Editor, URL)? { EditorCatalog.effective(editorID, opener: opener) }

    /// ⌘O is taken only when an editor can take the file; otherwise it goes on to the program as before.
    var canHandOff: Bool { editor != nil }

    /// The menu or the question is open (not fading out).
    var hasOpenPopup: Bool { (openMenu?.isLive ?? false) || (openQuestion?.isLive ?? false) }

    /// The open menu, when it belongs to this view: its keys come through the view.
    func liveMenu(of view: NSView) -> SmartMenuView? {
        guard let openMenu, openMenu.isLive, openMenu.source === view else { return nil }
        return openMenu
    }

    private func note(_ line: String) { onAction?(line) }

    // MARK: - ⌘-click

    /// What ⌘-click does with a verified target. The one decision behind `activate`, the ⌘ chip's words and the hover
    /// tip's (`HintKind`), so that a tip never promises what the click does not do.
    enum Outcome: Equatable, Sendable {
        /// A link: LinkPolicy decides (in the background, a question first, or never).
        case web
        /// An image or a PDF: Apple's Preview.
        case previewApp
        /// The card: a folder's contents, or a file's preview.
        case card(folder: Bool)
        /// A folder of this Mac while "⌘-click on a folder" is Finder: the folder itself opens in Finder. ⌥⌘-click shows the
        /// card instead (`opensCard`).
        case finder
        /// An app, a binary or a package that runs code (`.xcodeproj` and the like): only shown in Finder, never started.
        case reveal
    }

    /// Reads the file system (what kind of file it is, its executable bit), as `activate` does at the click. `folders` is
    /// the setting; `remote` says that the pane shows another host (ssh and the like, `SmartScope.linksOnly`): a folder
    /// there never goes to Finder, whatever the setting (our rules verify no path there today; this keeps it so if one
    /// ever is).
    nonisolated static func outcome(of found: SmartFound, folders: SmartFolderAction, remote: Bool) -> Outcome {
        switch found.kind {
        case .web: return .web
        case let .path(path):
            let url = URL(filePath: path.path, directoryHint: path.isFolder ? .isDirectory : .notDirectory)
            switch FileProbe.nature(of: url) {
            case .application: return .reveal
            case .package where LinkPolicy.runsCode(url): return .reveal
            case .image, .pdf: return .previewApp
            case let nature:
                if !path.isFolder, isExecutable(url) { return .reveal }
                // Only a plain folder: a package (a bundle that does not run code) stays a thing to look into.
                if nature == .folder, folders == .finder, !remote { return .finder }
                return .card(folder: nature == .folder || nature == .package)
            }
        }
    }

    /// What ⌘-click does with a target in this view: the setting, and whether the pane shows another host.
    func outcome(of found: SmartFound, in view: SmartTerminalView?) -> Outcome {
        Self.outcome(of: found, folders: folderAction, remote: view?.scope().linksOnly ?? false)
    }

    /// ⌥⌘-click: the card for a folder that ⌘-click would open in Finder. Anything else is not taken (the gesture goes on
    /// to the program as before).
    func opensCard(_ found: SmartFound, in view: SmartTerminalView) -> Bool {
        outcome(of: found, in: view) == .finder
    }

    /// Returns what it did, for the tips (`HintTipBook.open`): the kind whose tip the click answered, nil when nothing
    /// opened (no card to show it in). `card`: ⌥⌘-click on a folder that ⌘-click opens in Finder; its card instead.
    @discardableResult
    func activate(_ found: SmartFound, target: SmartTarget, in view: SmartTerminalView, rect: NSRect, card: Bool = false) -> HintKind? {
        var outcome = outcome(of: found, in: view)
        if card, outcome == .finder { outcome = .card(folder: true) }
        switch found.kind {
        case let .web(address):
            openLink(address, shownText: nil, found: found, in: view)
        case let .path(path):
            let url = target.url
            switch outcome {
            case .web: break
            case .reveal:
                note("reveal \(path.path)")
                opener.reveal(url)
            case .previewApp:
                note("preview-app \(path.path)")
                // l10n-scan: off (a bundle id, not UI)
                if !opener.open(url, withBundleID: "com.apple.Preview") { opener.reveal(url) }
                // l10n-scan: on
            case .finder:
                // The folder itself, in a Finder window (a package or anything that runs code is only shown: the opener).
                note("finder \(path.path)")
                opener.openFolder(url)
            case .card:
                guard present(target, from: rect, in: view) else { return nil }
            }
        }
        return HintKind(outcome)
    }

    /// A plain file with the executable bit (a script, a binary): never run, never handed to its app. Text scripts still
    /// preview in the card; binaries are only shown in Finder.
    private nonisolated static func isExecutable(_ url: URL) -> Bool {
        guard FileManager.default.isExecutableFile(atPath: url.path) else { return false }
        let type = (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType
        return !(type?.conforms(to: .text) ?? false)
    }

    /// False when there is no card to show it in.
    @discardableResult
    func present(_ target: SmartTarget, from rect: NSRect, in view: NSView) -> Bool {
        guard let presenter else {
            note("card-missing \(target.url.path)")
            return false
        }
        if (presenter as? SmartPresenterState)?.isShowingCard == true {
            note("card-switch \(target.url.path)")
            presenter.switchTo(target: target)
        } else {
            note("card \(target.url.path)\(target.line.map { ":\($0)" } ?? "")")
            presenter.show(target: target, from: rect, in: view, keysToCard: false)
        }
        return true
    }

    /// A link: from our own find, or one the engine reports (OSC 8, ⌘⇧-click).
    func openLink(_ address: String, shownText: String?, found: SmartFound?, in view: SmartTerminalView?) {
        switch LinkPolicy.decide(address, shownText: shownText) {
        case let .open(url):
            if url.scheme?.lowercased() == "mailto" {
                note("url \(url.absoluteString)")
                opener.openURL(url)
            } else {
                note("web \(url.absoluteString)")
                opener.openWeb(url)
                if let found, let view {
                    view.flash(ChipView.Content(icon: .done, name: url.host(percentEncoded: false) ?? "", hint: SmartKitStrings.openedInBackground,
                                                accessibility: SmartKitStrings.openedInBackground), after: found)
                }
            }
        case let .ask(url, _):
            note("ask \(url.absoluteString)")
            guard let view else { return }
            ask(url, in: view, near: found.map { view.rects(of: $0).reduce(NSRect.null) { $0.union($1) } })
        case let .preview(url):
            guard let view else { return }
            // A folder of this Mac (an OSC 8 file:// link) follows "⌘-click on a folder" as a printed one does.
            if folderAction == .finder, !view.scope().linksOnly, FileProbe.nature(of: url) == .folder {
                note("finder \(url.path)")
                opener.openFolder(url)
                return
            }
            present(SmartTarget(url: url, sourcePaneID: view.paneID), from: .zero, in: view)
        case .refuse:
            note("refuse \(SideChannelText.sanitize(address))")
            if let found, let view {
                view.flash(ChipView.Content(icon: .refused, name: "", hint: SmartKitStrings.notOpened, accessibility: SmartKitStrings.notOpened), after: found)
            }
        }
    }

    /// The engine's own open (OSC 8 links under ⌘-click, ⌘⇧-click on its guesses): the same rules, nothing opens directly.
    public func engineWantsToOpen(_ address: String, in view: SmartTerminalView?) -> Bool {
        let isURL = address.contains("://") || address.hasPrefix("mailto:")
        if isURL {
            openLink(address, shownText: nil, found: nil, in: view)
            return true
        }
        // A bare path the engine guessed: open only when it exists, through the same rules as ours.
        let folders = view?.scope().folders ?? []
        var finder = PathFinder(folders: folders, kind: FileProbe.kind)
        guard let view, let hit = finder.paths(in: [address]).first, let span = hit.spans.first?.characters, span.lowerBound == 0,
              String(address.dropFirst(span.upperBound)).wholeMatch(of: /(:\d+(:\d+)?)?/) != nil
        else {
            note("ignore \(SideChannelText.sanitize(address))")
            return true
        }
        let found = SmartFound(kind: .path(hit), spans: [])
        if let target = view.target(for: found) { activate(found, target: target, in: view, rect: .zero) }
        return true
    }

    // MARK: - Asking

    func ask(_ url: URL, in view: SmartTerminalView, near rect: NSRect?) {
        openQuestion?.finish(false)
        let question = LinkQuestionView(url: url, app: opener.application(for: url))
        question.theme = view.theme
        let anchor = rect.flatMap { $0.isNull ? nil : $0 } ?? NSRect(x: view.bounds.midX, y: view.bounds.midY, width: 0, height: 0)
        let host = Self.host(in: view, minimumWidth: LinkQuestionView.minimumWidth) { question.size(within: $0.bounds.width - 16) }
        let size = question.size(within: host.bounds.width - 16)
        question.frame = Self.place(size, below: anchor, startingAt: anchor.midX - size.width / 2, gap: 8, margin: 8, in: host, from: view)
        question.answered = { [weak self] yes in
            guard let self else { return }
            self.note(yes ? "asked-open \(url.absoluteString)" : "asked-cancel \(url.absoluteString)")
            if yes { self.opener.openURL(url) }
        }
        question.source = view
        question.onClose = { [weak self, weak question] in
            if let self, self.openQuestion === question { self.openQuestion = nil }
        }
        view.popupWillOpen()
        host.addSubview(question)
        question.appear()
        openQuestion = question
    }

    // MARK: - Where a popup sits

    /// The pane when the popup fits in it; when the pane is too small (a narrow or low split), the nearest view around it,
    /// inside the window's content, that is large enough. `size` gives the popup's size for a candidate host.
    static func host(in view: NSView, minimumWidth: CGFloat, size: (NSView) -> NSSize) -> NSView {
        func fits(_ candidate: NSView) -> Bool {
            let needed = size(candidate)
            return candidate.bounds.width - 12 >= max(minimumWidth, needed.width) && candidate.bounds.height - 12 >= needed.height
        }
        if fits(view) { return view }
        let top = view.window?.contentView
        guard view !== top else { return view }
        var candidate = view.superview
        while let current = candidate {
            if !(current is NSGlassEffectView), !(current is NSClipView), fits(current) { return current }
            if current === top { break }
            candidate = current.superview
        }
        return view
    }

    /// Below `anchor` (in `view`'s coordinates), or above it where there is no room below, inside `host`'s bounds.
    static func place(_ size: NSSize, below anchor: NSRect, startingAt x: CGFloat, gap: CGFloat, margin: CGFloat, in host: NSView, from view: NSView) -> NSRect {
        let height = host.bounds.height, width = host.bounds.width
        var a = host.convert(anchor, from: view)
        // Worked out bottom-up, as in an unflipped view.
        if host.isFlipped { a.origin.y = height - a.maxY }
        var origin = NSPoint(x: host.convert(NSPoint(x: x, y: anchor.midY), from: view).x, y: a.minY - gap - size.height)
        if origin.y < margin { origin.y = a.maxY + gap }
        if origin.y + size.height > height - margin { origin.y = height - margin - size.height }
        origin.x = min(origin.x, width - margin - size.width)
        origin.x = max(margin, origin.x)
        origin.y = max(margin, origin.y)
        var frame = NSRect(origin: NSPoint(x: origin.x.rounded(), y: origin.y.rounded()), size: size)
        if host.isFlipped { frame.origin.y = height - frame.maxY }
        return frame
    }

    // MARK: - ⌘-right-click

    func menuItems(for found: SmartFound, target: SmartTarget, selection: String?) -> [SmartMenuItem] {
        var items: [SmartMenuItem] = []
        if let selection, !selection.isEmpty { items.append(SmartMenuItem(id: "copy", title: SmartKitStrings.copy, symbol: "doc.on.doc")) }
        let group = !items.isEmpty
        var list: [SmartMenuItem] = []
        switch found.kind {
        case .web:
            list = [SmartMenuItem(id: "browser", title: SmartKitStrings.openInBrowser, symbol: "safari"),
                    SmartMenuItem(id: "copy-link", title: SmartKitStrings.copyLink, symbol: "link")]
        case let .path(path):
            let editorItem = editor.map { editor, _ in
                SmartMenuItem(id: "editor", title: path.line.map { SmartKitStrings.openInAtLine(editor.name, $0) } ?? SmartKitStrings.openIn(editor.name),
                              symbol: "chevron.left.forwardslash.chevron.right")
            }
            let copyPath = SmartMenuItem(id: "copy-path", title: SmartKitStrings.copyPath, symbol: "doc.on.clipboard")
            let finder = SmartMenuItem(id: "finder", title: SmartKitStrings.showInFinder, symbol: "folder")
            let nature = FileProbe.nature(of: target.url)
            switch nature {
            case .folder, .package:
                // A package is a file to the person: opening it would start its app, so Finder only shows it.
                list = [SmartMenuItem(id: "preview", title: SmartKitStrings.previewItem, symbol: "eye"),
                        nature == .package ? finder : SmartMenuItem(id: "open-finder", title: SmartKitStrings.openInFinder, symbol: "folder")]
                if onNewTab != nil { list.append(SmartMenuItem(id: "new-tab", title: SmartKitStrings.newTabHere, symbol: "plus.rectangle.on.rectangle")) }
                list.append(copyPath)
            case .application:
                list = [finder, copyPath]
            case .image, .pdf:
                list = [SmartMenuItem(id: "open-preview", title: SmartKitStrings.openInPreview, symbol: "photo"), finder, copyPath]
            case .file, .svg:
                list = [SmartMenuItem(id: "preview", title: SmartKitStrings.previewItem, symbol: "eye"), editorItem, finder, copyPath].compactMap { $0 }
            }
        }
        if group, !list.isEmpty { list[0].startsGroup = true }
        return items + list
    }

    func showMenu(for found: SmartFound, target: SmartTarget, selection: String?, at point: NSPoint, in view: SmartTerminalView) {
        openMenu?.dismiss()
        openQuestion?.finish(false)
        let items = menuItems(for: found, target: target, selection: selection)
        note("menu " + items.map(\.id).joined(separator: ","))
        let menu = SmartMenuView(items: items)
        menu.theme = view.theme
        // Below the target, never over it: the person still sees what the menu is for. Narrow panes get a narrower menu;
        // too small a pane, the nearest larger view around it.
        let rect = view.rects(of: found).reduce(NSRect.null) { $0.union($1) }
        let under = rect.isNull ? NSRect(origin: point, size: .zero) : rect
        let host = Self.host(in: view, minimumWidth: SmartMenuView.minimumWidth) { menu.size(within: $0.bounds.width - 12) }
        let size = menu.size(within: host.bounds.width - 12)
        menu.frame = Self.place(size, below: under, startingAt: point.x - 14, gap: 4, margin: 6, in: host, from: view)
        menu.run = { [weak self, weak view] item in
            guard let self, let view else { return }
            self.perform(item, found: found, target: target, selection: selection, rect: rect, in: view)
        }
        menu.source = view
        menu.onClose = { [weak self, weak menu] in
            if let self, self.openMenu === menu { self.openMenu = nil }
        }
        view.popupWillOpen()
        host.addSubview(menu)
        menu.appear()
        openMenu = menu
    }

    func perform(_ item: SmartMenuItem, found: SmartFound, target: SmartTarget, selection: String?, rect: NSRect, in view: SmartTerminalView) {
        note("menu-pick \(item.id)")
        switch item.id {
        case "copy": selection.map(opener.copy)
        case "preview": present(target, from: rect, in: view)
        case "editor": handOff(target, in: view)
        case "finder": opener.reveal(target.url)
        case "open-finder": opener.openFolder(target.url)
        // l10n-scan: off (a bundle id, not UI)
        case "open-preview": if !opener.open(target.url, withBundleID: "com.apple.Preview") { opener.reveal(target.url) }
        // l10n-scan: on
        case "copy-path": opener.copy(target.url.path)
        case "browser": openLink(target.url.absoluteString, shownText: nil, found: found, in: view)
        case "copy-link": opener.copy(target.url.absoluteString)
        case "new-tab": onNewTab?(target.url)
        default: break
        }
    }

    /// Closes the menu and the question; true when one was open (that click is spent on closing, as with any menu). One
    /// that is already fading out does not count: the next click and key go on as before.
    @discardableResult
    public func dismissPopups() -> Bool {
        let was = hasOpenPopup
        openMenu?.dismiss()
        openQuestion?.finish(false)
        openMenu = nil
        openQuestion = nil
        return was
    }

    /// The pane is going away: a popup of its own that sits outside it goes too.
    func dismissPopups(of view: NSView) {
        if openMenu?.source === view || openQuestion?.source === view { dismissPopups() }
    }

    // MARK: - ⌘O

    /// To the editor at the line: its own URL first (vscode://file…), then its tool (`code -g`), then the app itself.
    func handOff(_ target: SmartTarget, in _: SmartTerminalView?) {
        guard let (editor, app) = editor else { return note("editor-missing \(editorID)") }
        let steps = EditorCatalog.plan(target.url, line: target.line, column: target.column, editor: editor, app: app)
        for step in steps {
            switch step {
            case let .url(url):
                if opener.application(for: url) != nil, opener.openURL(url) { return note("editor \(url.absoluteString)") }
            case let .run(tool, arguments):
                if opener.run(tool, arguments) { return note("editor-run \(tool) \(arguments.joined(separator: " "))") }
            case let .openWith(bundleID):
                if opener.open(target.url, withBundleID: bundleID) { return note("editor-open \(bundleID) \(target.url.path)") }
            }
        }
        note("editor-missing \(editor.id)")
    }

    // MARK: - The card's buttons

    // What the card (SmartCardKit) asks for, through the same door and rules as a ⌘ gesture: nothing runs, links go
    // through LinkPolicy, images and PDF only to Preview.

    /// "VS Code ⌘O" on the card: the editor from settings (or the first installed one) at the line and column.
    public func openInEditor(_ target: SmartTarget) { handOff(target, in: nil) }

    /// "Open in Browser": on a link card the link, by the rules of links; on the card of an HTML file that file. In the
    /// browser the file runs its scripts with the network open, so this happens only at the button, never at a ⌘-click.
    public func openInBrowser(_ url: URL) {
        guard url.isFileURL else { return openLink(url.absoluteString, shownText: nil, found: nil, in: nil) }
        note("browser \(url.path)")
        if !opener.openInBrowser(url) { opener.reveal(url) }
    }

    /// "Open in Preview" on a picture or PDF card; Finder when Preview cannot take it.
    public func openInPreview(_ url: URL) {
        note("preview-app \(url.path)")
        // l10n-scan: off (a bundle id, not UI)
        if !opener.open(url, withBundleID: "com.apple.Preview") { opener.reveal(url) }
        // l10n-scan: on
    }

    /// "Show in Finder".
    public func revealInFinder(_ url: URL) {
        note("reveal \(url.path)")
        opener.reveal(url)
    }

    // MARK: - ⌘Y

    func list(_ targets: [SmartTarget]) {
        note("list \(targets.count)")
        presenter?.showList(targets: targets)
    }
}
