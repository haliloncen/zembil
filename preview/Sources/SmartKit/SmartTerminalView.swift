// The terminal view with ⌘ made smart. A subclass, so the vendored wrapper stays as it is.
//
// The rules, proven by the bench (Tests/SmartBenchTests):
//   1. Without exactly ⌘ held, every event goes on as before, unchanged. One exception, a ⌘ gesture too: ⌥⌘-click on a
//      verified folder of this Mac while ⌘-click opens folders in Finder shows the card instead (the setting's other way).
//   2. A ⌘ gesture is ours only when a verified target (a file or folder that exists, or an http(s) address) lies under
//      the pointer, and then it is ours whole: press, drags and release. Otherwise it goes on as before, to the engine
//      (OSC 8) or to the program that has the mouse. SGR mouse reports carry no ⌘ bit, so half of a ⌘ gesture would
//      reach the program as a plain click.
//   3. A mark belongs to the text it was made for: any change of that text takes it away in the same turn.
import AppKit
import GhosttyTerminalFixed
import SideChannel

/// A verified target on screen.
public struct SmartFound: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case path(FoundPath)
        case web(String)
    }

    public var kind: Kind
    public var spans: [TextSpan]

    public var url: URL? {
        switch kind {
        case let .path(found): URL(filePath: found.path, directoryHint: found.isFolder ? .isDirectory : .notDirectory)
        case let .web(address): URL(string: address)
        }
    }

    public var isWeb: Bool { if case .web = kind { true } else { false } }
}

@MainActor
open class SmartTerminalView: AppTerminalView {
    /// Off: exactly today's view (the settings switch).
    public var isSmartEnabled = true {
        didSet {
            guard isSmartEnabled != oldValue else { return }
            stopHinting()
            clearMark()
            hideRemoteChip()
            restoreCursor()
        }
    }

    /// "Hints on hover" (SmartHints.swift): off, a dashed underline, or the underline and the first few times a tip.
    /// Off by default; the app sets it from the settings.
    public var hoverHints = SmartHoverHints.off {
        didSet {
            guard hoverHints != oldValue else { return }
            if hoverHints == .off { stopHinting() } else if hoverHints == .underline, tipKind != nil { hideTip() }
        }
    }

    /// How often each kind's tip was read; one for every pane of the app. Without one, tips are not counted.
    public var tipBook: HintTipBook?
    /// Whether a hint may show now. Nil: the window is key and on screen (the panel is down and in front). The bench, whose
    /// window is never key, says yes.
    public var hoverAllowed: (() -> Bool)?
    /// The modifier keys held now, asked once at rest besides the last event's: a split pane without the keys gets no
    /// flagsChanged. The bench, whose events are synthetic, says none (the real keyboard must not reach it).
    public var currentModifiers: () -> NSEvent.ModifierFlags = { NSEvent.modifierFlags }
    /// How long a look waits for the file system (a dead mount, a permission prompt) before it finds nothing. The bench waits
    /// longer: its files are local, its machine may be slow.
    public var lookSeconds: TimeInterval = 0.06
    /// How long the pointer rests before Zembil looks under it.
    public static let restSeconds: TimeInterval = 0.35

    /// The pane, for `SmartTarget.sourcePaneID`.
    public var paneID = ""
    /// Where paths on this pane's screen live; asked at every look, because the program in front changes.
    public var scope: () -> SmartScope = { SmartScope() }
    public weak var router: SmartRouter?
    public var theme = SmartTheme.dark {
        didSet { marks.theme = theme; chip.theme = theme; remoteChip.theme = theme; hintLine.theme = theme; tip.theme = theme; copyAsker.question?.theme = theme }
    }

    /// A mark appeared (true) or went (false): the tab reports output only while one is on screen.
    public var onMarkChange: ((Bool) -> Void)?

    /// The pointer's shape; the bench records instead of setting the real cursor.
    public var setCursor: (NSCursor) -> Void = { $0.set() }
    /// Something of the window's own owns the pointer at this window point: the split's handle or close mark lying over the
    /// first rows (`SplitHostView.claimsPointer`). A move there is not this view's: the engine (and the program with the
    /// mouse) hears nothing of it, and the pointer's shape is the owner's. nil, as on the bench, claims nothing.
    public var pointerClaimed: ((NSPoint) -> Bool)?
    /// The last move was claimed: the pointer is the chrome's until a move comes back.
    private var pointerAway = false
    /// The hand over a target is ours; today's view never sets the pointer, so it is put back once and otherwise left alone.
    private var showsHand = false

    public private(set) var found: SmartFound?
    private var foundRows: [Int: String] = [:]
    private var lookedCell: TerminalCell?
    /// `left`: ⌘-click; `card`: ⌥⌘-click on a folder that ⌘-click opens in Finder.
    private enum Taking { case left(SmartFound, clicks: Int), card(SmartFound, clicks: Int), right, closing }
    private var taking: Taking?
    private var lastMove: NSEvent?
    private var engineLink: String?
    private var pendingMark: Timer?
    private var flashUntil: Date?
    /// The Esc being held closed the ⌘-right-click menu: its repeats are swallowed until it is released or another key is
    /// pressed. The program never saw the press begin and gets none of its tail.
    private var escapeSpent = false

    let marks = MarkView()
    let chip = ChipView()
    let remoteChip = ChipView()
    /// The question before a program in this pane copies.
    let copyAsker = CopyAsker()
    let hintLine = HintLineView()
    let tip = ChipView()

    // Hints without ⌘.
    /// The target under the resting pointer, underlined.
    public private(set) var hinted: SmartFound?
    private var hintRows: [Int: String] = [:]
    private(set) var hintRects: [NSRect] = []
    private(set) var tipKind: HintKind?
    private var tipShownAt: TimeInterval?
    private var restTimer: Timer?
    private var restDue: TimeInterval = 0
    /// The modifiers as the last mouse or flags event had them.
    private var heldFlags: NSEvent.ModifierFlags = []
    private var wantsNotice = false
    /// ⌘ went down over this target while it was hinted: whoever did that knows, so its tip stays away until the pointer
    /// leaves it (the underline still comes).
    private var tipSpent: (found: SmartFound, rects: [NSRect])?
    /// For the bench: looks made at rest, the time of each look and of each whole rest (the look, the kind, the tip's
    /// layout), and how many rest timers were armed.
    public private(set) var hoverLooks = 0
    public private(set) var hoverLookSeconds: [Double] = []
    public private(set) var hoverRestSeconds: [Double] = []
    public private(set) var restTimersArmed = 0

    override public init(frame: NSRect) {
        super.init(frame: frame)
        for overlay in [marks, hintLine, chip, remoteChip, tip] as [NSView] { addSubview(overlay) }
    }

    // MARK: - Reading the grid

    var columns: Int { gridMetrics.map { Int($0.columns) } ?? 0 }
    var rows: Int { gridMetrics.map { Int($0.rows) } ?? 0 }

    public func text(row: Int) -> String {
        guard columns > 0 else { return "" }
        return readVisibleText(from: TerminalCell(column: 0, row: row), to: TerminalCell(column: columns - 1, row: row)) ?? ""
    }

    /// Offset of a cell's character in its row's text; wide characters and emoji counted as the engine counts them.
    func character(at cell: TerminalCell) -> Int {
        max(0, (readVisibleText(from: TerminalCell(column: 0, row: cell.row), to: cell) ?? "").count - 1)
    }

    /// First cell of a character: the smallest column whose prefix holds it.
    func column(ofCharacter index: Int, row: Int) -> Int {
        var low = 0, high = max(0, columns - 1)
        while low < high {
            let middle = (low + high) / 2
            if character(at: TerminalCell(column: middle, row: row)) < index { low = middle + 1 } else { high = middle }
        }
        return low
    }

    /// The verified target under a point of this view, or nil. About 0.2–0.6 ms; the file checks have a deadline.
    public func look(at point: NSPoint) -> SmartFound? {
        guard let cell = cell(at: point) else { return nil }
        let around = max(0, cell.row - 2) ... min(rows - 1, cell.row + 2)
        let texts = around.map(text(row:))
        let row = cell.row - around.lowerBound, index = character(at: cell)
        if let web = WebAddress.find(in: texts[row], at: index) {
            return SmartFound(kind: .web(web.address), spans: [TextSpan(row: cell.row, characters: web.range)])
        }
        let scope = scope()
        guard !scope.linksOnly else { return nil }
        var finder = PathFinder(folders: scope.folders, kind: FileProbe.kind)
        finder.absoluteOnly = scope.absoluteOnly
        let probe = finder
        guard let hit = Deadline.shared.run(within: lookSeconds, { var f = probe; return f.path(at: row, character: index, in: texts) }) else { return nil }
        let spans = hit.spans.map { TextSpan(row: $0.row + around.lowerBound, characters: $0.characters) }
        return SmartFound(kind: .path(hit), spans: spans)
    }

    /// Every verified target on screen, top to bottom, found off the main thread (⌘Y).
    public func everything(_ done: @escaping @MainActor ([SmartFound]) -> Void) {
        let screen = (0 ..< rows).map(text(row:))
        let scope = scope()
        DispatchQueue.global(qos: .userInitiated).async {
            var found: [SmartFound] = []
            if !scope.linksOnly {
                var finder = PathFinder(folders: scope.folders, kind: FileProbe.kind)
                finder.absoluteOnly = scope.absoluteOnly
                found = finder.paths(in: screen).map { SmartFound(kind: .path($0), spans: $0.spans) }
            }
            for (row, text) in screen.enumerated() {
                for web in WebAddress.all(in: text) { found.append(SmartFound(kind: .web(web.address), spans: [TextSpan(row: row, characters: web.range)])) }
            }
            found.sort { ($0.spans.first?.row ?? 0, $0.spans.first?.characters.lowerBound ?? 0) < ($1.spans.first?.row ?? 0, $1.spans.first?.characters.lowerBound ?? 0) }
            MainLoop.perform { done(found) }
        }
    }

    /// The target's cells in this view's coordinates, one rectangle per row.
    public func rects(of found: SmartFound) -> [NSRect] {
        found.spans.compactMap { span in
            let first = column(ofCharacter: span.characters.lowerBound, row: span.row), last = column(ofCharacter: span.characters.upperBound - 1, row: span.row)
            return frame(of: TerminalCell(column: first, row: span.row), columns: last - first + 1)
        }
    }

    /// What the presenter and the router get: URL, line, column, where it is on screen, which pane.
    public func target(for found: SmartFound) -> SmartTarget? {
        guard let url = found.url else { return nil }
        let rect = rects(of: found).reduce(NSRect.null) { $0.union($1) }
        let onScreen = window.map { $0.convertToScreen(convert(rect, to: nil)) } ?? rect
        var line: Int?, column: Int?
        if case let .path(path) = found.kind { line = path.line; column = path.column }
        return SmartTarget(url: url, line: line, column: column, screenRect: onScreen, sourcePaneID: paneID)
    }

    // MARK: - Mark and chip

    private func mark(_ new: SmartFound?) {
        guard new != found else { return }
        found = new
        // The mark speaks for the target now.
        if new != nil { stopHinting() }
        updateNotice()
        foundRows = [:]
        for span in new?.spans ?? [] { foundRows[span.row] = text(row: span.row) }
        marks.frame = bounds
        marks.show(new.map(rects(of:)) ?? [])
        if let new { showChip(for: new) } else if flashUntil.map({ $0 < Date() }) ?? true { chip.present(false) }
        applyCursor()
    }

    public func clearMark() {
        pendingMark?.invalidate()
        pendingMark = nil
        lookedCell = nil
        if found != nil { mark(nil) }
    }

    /// Called after new output was parsed, after a scroll and after a key: a mark whose text changed goes at once.
    /// Reads only the marked rows, and nothing without a mark.
    public func contentDidChange() {
        lookedCell = nil
        if hinted != nil, hintRows.contains(where: { text(row: $0.key) != $0.value }) { hideHint() }
        guard found != nil, foundRows.contains(where: { text(row: $0.key) != $0.value }) else { return }
        mark(nil)
    }

    /// The tab reports output only while a mark or a hint is on screen.
    private func updateNotice() {
        let wanted = found != nil || hinted != nil
        guard wanted != wantsNotice else { return }
        wantsNotice = wanted
        onMarkChange?(wanted)
    }

    public var hasMark: Bool { found != nil }

    /// New output reached the engine. It parses on its own queue, so the marked rows are read now and once more a
    /// moment later.
    public func outputDidArrive() {
        contentDidChange()
        guard found != nil || hinted != nil, recheck == nil else { return }
        recheck = MainLoop.after(0.05) { [weak self] in
            self?.recheck = nil
            self?.contentDidChange()
        }
    }

    private var recheck: Timer?

    /// Leaving the window (the panel hides, another app comes forward): no mark, no menu stays behind.
    override open func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        guard let window else {
            router?.dismissPopups(of: self)
            copyAsker.cancel()
            stopHinting()
            return clearMark()
        }
        NotificationCenter.default.addObserver(self, selector: #selector(windowResignedKey), name: NSWindow.didResignKeyNotification, object: window)
    }

    @objc private func windowResignedKey() {
        lastMove = nil
        stopHinting()
        clearMark()
        hideRemoteChip()
        router?.dismissPopups()
    }

    /// Pictures made without a window server (the bench's snap): the glass is drawn as a plain stand-in.
    public static var drawsGlassStandIn: Bool {
        get { ChipView.drawsStandIn }
        set { ChipView.drawsStandIn = newValue }
    }

    func chipContent(for found: SmartFound) -> ChipView.Content {
        let scope = scope()
        switch found.kind {
        case let .web(address):
            let shown = address.replacingOccurrences(of: "^https?://", with: "", options: .regularExpression)
            return ChipView.Content(icon: .web, lead: "", name: SideChannelText.sanitize(shown), hint: SmartKitStrings.browserHint,
                                    accessibility: SmartKitStrings.chipLabel(SideChannelText.sanitize(address)))
        case let .path(path):
            let url = URL(filePath: path.path)
            let nature = FileProbe.nature(of: url)
            let shown = (path.path as NSString).abbreviatingWithTildeInPath
            let name = (shown as NSString).lastPathComponent
            let lead = String(shown.dropLast(name.count))
            var badge: String?
            if let line = path.line { badge = path.column.map { "\(line):\($0)" } ?? "\(line)" }
            let icon: ChipView.Content.Icon = switch nature {
            case .folder, .package: .folder
            case .application: .app
            case .image, .pdf: .image
            case .svg, .file: .file
            }
            // What the click does, from the router's own decision: a binary or an .xcodeproj is only shown in Finder, a
            // folder opens in Finder or in the card as the settings say.
            let hint = switch outcome(of: found) {
            case .reveal: SmartKitStrings.showInFinderHint
            case .previewApp: SmartKitStrings.openInPreviewHint
            case .finder: SmartKitStrings.folderInFinderHint
            case .card(folder: true): SmartKitStrings.folderPreview
            case .card(folder: false), .web: SmartKitStrings.preview
            }
            return ChipView.Content(icon: icon, local: scope.marksLocal, lead: SideChannelText.sanitize(lead), name: SideChannelText.sanitize(name) + (path.isFolder ? "/" : ""),
                                    badge: badge, hint: hint, accessibility: SmartKitStrings.chipLabel(SideChannelText.sanitize(shown)))
        }
    }

    private func showChip(for found: SmartFound) {
        flashUntil = nil
        // The menu or the question speaks for the target now; two glass surfaces would stack.
        guard router?.hasOpenPopup != true else { return chip.present(false) }
        chip.theme = theme
        chip.fill(chipContent(for: found))
        place(chip, after: found)
        chip.present(true)
    }

    /// After a link was opened: the chip says so for a moment.
    func flash(_ content: ChipView.Content, after found: SmartFound) {
        chip.fill(content)
        place(chip, after: found)
        chip.present(true)
        let until = Date(timeIntervalSinceNow: 1.6)
        flashUntil = until
        MainLoop.after(1.6) { [weak self] in
            guard let self, self.flashUntil == until, self.found == nil else { return }
            self.flashUntil = nil
            self.chip.present(false)
        }
    }

    /// At the end of the target's last row, after its text; where that has no room, at the bottom edge of the pane.
    /// Never over the rows above or below, which Claude uses for its tooltip and the next item of a list.
    private func place(_ chip: ChipView, after found: SmartFound) {
        guard let span = found.spans.last, let rowFrame = frame(of: TerminalCell(column: 0, row: span.row), columns: max(1, columns)) else { return }
        let width = min(chip.idealWidth, bounds.width - 16)
        let x = textEnd(row: span.row, rowFrame: rowFrame) + 14
        let height = ChipView.height
        if x + width <= bounds.width - 8 {
            chip.frame = NSRect(x: x.rounded(), y: (rowFrame.midY - height / 2).rounded(), width: width, height: height)
        } else {
            chip.frame = NSRect(x: (bounds.width - width - 8).rounded(), y: 6, width: width, height: height)
        }
        chip.needsLayout = true
    }

    /// Where a row's text ends: the left edge of the cell after its last character that is not a space.
    private func textEnd(row: Int, rowFrame: NSRect) -> CGFloat {
        let rowText = text(row: row)
        let lastCharacter = rowText.lastIndex(where: { $0 != " " }).map { rowText.distance(from: rowText.startIndex, to: $0) } ?? 0
        let endColumn = column(ofCharacter: lastCharacter, row: row) + 1
        return frame(of: TerminalCell(column: min(columns - 1, endColumn), row: row))?.minX ?? rowFrame.maxX
    }

    private func showRemoteChip() {
        guard let name = scope().remoteName else { return hideRemoteChip() }
        remoteChip.theme = theme
        let width = remoteChip.fill(ChipView.Content(icon: .remote, lead: "", name: "", hint: SmartKitStrings.linksOnly(name), accessibility: SmartKitStrings.linksOnly(name)))
        remoteChip.frame = NSRect(x: (bounds.width - width - 10).rounded(), y: bounds.height - ChipView.height - 8, width: width, height: ChipView.height)
        remoteChip.needsLayout = true
        remoteChip.present(true)
    }

    private func hideRemoteChip() { remoteChip.present(false) }

    /// The menu or the link question is about to open over this pane.
    func popupWillOpen() {
        flashUntil = nil
        chip.present(false)
    }

    // MARK: - Pointer shape

    /// The engine's shape (OSC 22 from the program, or its own). Today's view does not follow it, and neither does this
    /// one: the pointer stays as it is, except for the hand over a marked target.
    public func engineShapeDidChange(_: TerminalMouseShape) {}

    public func engineHoverLinkDidChange(_ url: String?) { engineLink = url }

    /// A hand over our target; when the target goes, the arrow comes back once. Nothing else touches the pointer.
    private func applyCursor() {
        if isSmartEnabled, found != nil, lastMove != nil {
            showsHand = true
            return setCursor(.pointingHand)
        }
        restoreCursor()
    }

    private func restoreCursor() {
        guard showsHand else { return }
        showsHand = false
        setCursor(.arrow)
    }

    // MARK: - Events

    /// Exactly ⌘: not ⌘⇧ (the engine's own link capture), not ⌘⌥, not ⌃.
    private func wants(_ flags: NSEvent.ModifierFlags) -> Bool {
        isSmartEnabled && flags.intersection([.command, .shift, .control, .option]) == .command
    }

    /// Exactly ⌥⌘, while ⌘-click opens folders in Finder: the press is looked at, and taken only on such a folder
    /// (`SmartRouter.opensCard`). In the card setting ⌥⌘ is not ours at all, as before.
    private func wantsCard(_ flags: NSEvent.ModifierFlags) -> Bool {
        isSmartEnabled && router?.folderAction == .finder && flags.intersection([.command, .shift, .control, .option]) == [.command, .option]
    }

    /// What ⌘-click does with a target here: the router's decision with the settings and this pane's host.
    func outcome(of found: SmartFound) -> SmartRouter.Outcome {
        router?.outcome(of: found, in: self) ?? SmartRouter.outcome(of: found, folders: .standard, remote: scope().linksOnly)
    }

    /// The same event without ⌘, so that the engine does not draw its own guess beside our mark. A program that has the
    /// mouse gets the same bytes either way: its reports have no ⌘ bit.
    private func plain(_ event: NSEvent) -> NSEvent {
        NSEvent.mouseEvent(with: event.type, location: event.locationInWindow, modifierFlags: event.modifierFlags.subtracting(.command), timestamp: event.timestamp,
                           windowNumber: event.windowNumber, context: nil, eventNumber: event.eventNumber, clickCount: event.clickCount, pressure: event.pressure) ?? event
    }

    private func point(of event: NSEvent) -> NSPoint { convert(event.locationInWindow, from: nil) }

    private func lookCached(_ point: NSPoint) -> SmartFound? {
        let cell = cell(at: point)
        if let cell, cell == lookedCell { return found }
        lookedCell = cell
        return look(at: point)
    }

    /// The engine marks everything that looks like a path, also what does not exist. While the mouse is the terminal's,
    /// a guess that is not a web address is taken away: the pointer leaves first, because the engine ignores a second
    /// position less than a pixel away.
    private var engineGuessed: Bool { engineLink.map { !$0.contains("://") && !$0.hasPrefix("mailto:") } ?? false }

    override open func mouseMoved(with event: NSEvent) {
        // Only a plain move: the engine's view sends its drags through here too, and a selection may cross the handle.
        if event.type == .mouseMoved, let pointerClaimed, pointerClaimed(event.locationInWindow) { return pointerTaken(event) }
        pointerAway = false
        lastMove = event
        heldFlags = event.modifierFlags
        guard wants(event.modifierFlags) else {
            if found != nil || pendingMark != nil { clearMark() }
            restoreCursor()
            hovered(event)
            return super.mouseMoved(with: event)
        }
        stopHinting()
        // Under the settings surface or the card the pointer is not on the text: no mark there, as no hint.
        if isUncovered(at: event.locationInWindow) {
            mark(lookCached(point(of: event)))
        } else {
            lookedCell = nil
            mark(nil)
        }
        if scope().linksOnly { showRemoteChip() }
        if found != nil { return super.mouseMoved(with: plain(event)) }
        engineLink = nil
        super.mouseMoved(with: event)
        if engineGuessed, !isMouseCaptured {
            super.mouseExited(with: plain(event))
            super.mouseMoved(with: plain(event))
        }
    }

    /// As if the pointer left this view, but the shape is not ours to put back: the hand goes without the arrow. A link the
    /// engine underlined goes with the engine's own exit, as when the pointer leaves the view; nothing else reaches it.
    private func pointerTaken(_ event: NSEvent) {
        guard !pointerAway else { return }
        pointerAway = true
        showsHand = false
        lastMove = nil
        tipSpent = nil
        stopHinting()
        clearMark()
        hideRemoteChip()
        if engineLink != nil, NSEvent.pressedMouseButtons == 0 {
            engineLink = nil
            super.mouseExited(with: event)
        }
    }

    override open func mouseExited(with event: NSEvent) {
        pointerAway = false
        lastMove = nil
        tipSpent = nil
        stopHinting()
        clearMark()
        hideRemoteChip()
        restoreCursor()
        super.mouseExited(with: event)
    }

    override open func mouseDown(with event: NSEvent) {
        stopHinting()
        // A click while our menu or question is open only closes it, as with any menu.
        if router?.dismissPopups() == true { taking = .closing; return }
        // ⌥⌘ on a folder that ⌘-click opens in Finder: its card, the whole click ours (as a ⌘-click is). No mark: the
        // ⌘ chip would say Finder.
        if wantsCard(event.modifierFlags), let router, let now = look(at: point(of: event)), router.opensCard(now, in: self) {
            taking = .card(now, clicks: event.clickCount)
            window?.makeFirstResponder(self)
            return
        }
        guard wants(event.modifierFlags), let now = look(at: point(of: event)) else {
            return super.mouseDown(with: event)
        }
        // Decided at the press: the whole click is ours, the program never sees half of it.
        taking = .left(now, clicks: event.clickCount)
        mark(now)
        window?.makeFirstResponder(self)
    }

    override open func mouseDragged(with event: NSEvent) {
        guard taking == nil else { return }
        super.mouseDragged(with: event)
    }

    override open func mouseUp(with event: NSEvent) {
        guard let current = taking else { return super.mouseUp(with: event) }
        taking = nil
        let pressed: SmartFound, clicks: Int, card: Bool
        switch current {
        case let .left(found, count): (pressed, clicks, card) = (found, count, false)
        case let .card(found, count): (pressed, clicks, card) = (found, count, true)
        case .right, .closing: return
        }
        guard isSmartEnabled else { return }
        // Released elsewhere: no click, as on any link. A second click of a double click opens nothing again.
        let released = look(at: point(of: event))
        guard clicks == 1, released == pressed, let target = target(for: pressed) else { return }
        // Whoever opened a kind with ⌘-click knows it: that kind's tip is not needed any more. The kind is what the click
        // did (a binary shown in Finder answers the Finder tip, not the file's).
        if let did = router?.activate(pressed, target: target, in: self, rect: rects(of: pressed).reduce(NSRect.null) { $0.union($1) }, card: card) {
            tipBook?.open(did)
        }
    }

    override open func rightMouseDown(with event: NSEvent) {
        stopHinting()
        if router?.dismissPopups() == true, !wants(event.modifierFlags) { taking = .closing; return }
        guard wants(event.modifierFlags), let now = look(at: point(of: event)) else {
            return super.rightMouseDown(with: event)
        }
        taking = .right
        mark(now)
        window?.makeFirstResponder(self)
        guard let target = target(for: now) else { return }
        let selection = hasTextSelection ? selectedText : nil
        router?.showMenu(for: now, target: target, selection: selection, at: point(of: event), in: self)
    }

    /// The middle button (a paste, or the program's): the hint goes, the event goes on unchanged.
    override open func otherMouseDown(with event: NSEvent) {
        stopHinting()
        super.otherMouseDown(with: event)
    }

    override open func rightMouseDragged(with event: NSEvent) {
        guard taking == nil else { return }
        super.rightMouseDragged(with: event)
    }

    override open func rightMouseUp(with event: NSEvent) {
        guard taking != nil else { return super.rightMouseUp(with: event) }
        taking = nil
    }

    override open func scrollWheel(with event: NSEvent) {
        stopHinting()
        router?.dismissPopups()
        super.scrollWheel(with: event)
        contentDidChange()
        // Other text is under the resting pointer now: it is looked at once the scrolling stops.
        if lastMove != nil, hintsMayShow(heldFlags) { rest() }
    }

    /// ⌘ goes down or up while the pointer rests. The mark waits a moment, so that ⌘C or ⌘T do not flash one.
    override open func flagsChanged(with event: NSEvent) {
        engineLink = nil
        heldFlags = event.modifierFlags
        super.flagsChanged(with: event)
        guard isSmartEnabled else { return }
        pendingMark?.invalidate()
        pendingMark = nil
        guard wants(event.modifierFlags), let resting = lastMove else {
            clearMark()
            hideRemoteChip()
            // ⌘ let go over the same place: the hint comes back after a rest. Another modifier: none.
            if lastMove != nil, hintsMayShow(event.modifierFlags) { rest() } else { stopHinting() }
            return
        }
        // ⌘ over a hinted target: the tip goes now; the underline stays for the same short wait and then becomes the mark
        // (`restOn`). A ⌘ key in that wait (⌘C, ⌘T) takes it away instead, so neither flashes a mark nor a hand.
        cancelRest()
        if let hinted { tipSpent = (hinted, hintRects) }
        hideTip()
        if scope().linksOnly { showRemoteChip() }
        pendingMark = MainLoop.after(0.09) { [weak self] in
            guard let self else { return }
            self.pendingMark = nil
            self.restOn(resting)
        }
    }

    private func restOn(_ resting: NSEvent) {
        let open = isUncovered(at: resting.locationInWindow)
        if let hinted, open {
            // Verified at rest and its text has not changed since (`contentDidChange` would have taken it): no second look.
            lookedCell = cell(at: point(of: resting))
            mark(hinted)
        } else if open {
            mark(lookCached(point(of: resting)))
        } else {
            lookedCell = nil
            mark(nil)
        }
        stopHinting()
        // Only when the engine drew something, which it never does while a program has the mouse.
        if engineLink != nil, !isMouseCaptured, found != nil || engineGuessed {
            super.mouseExited(with: plain(resting))
            super.mouseMoved(with: plain(resting))
        }
    }

    /// For the bench and pictures: the mark at once, as after the short wait.
    public func restNow() {
        pendingMark?.invalidate()
        pendingMark = nil
        if let lastMove { restOn(lastMove) }
    }

    override open func keyDown(with event: NSEvent) {
        stopHinting()
        pendingMark?.invalidate()
        pendingMark = nil
        if event.keyCode == 53, event.isARepeat, escapeSpent { return }
        if !event.isARepeat { escapeSpent = false }
        // The menu's keys come through here, so that focus stays with the terminal. A menu that is already closing
        // takes nothing: the next key is the program's.
        if let menu = router?.liveMenu(of: self), menu.handle(event) {
            if event.keyCode == 53, !event.isARepeat { escapeSpent = true }
            return
        }
        // The link question takes no keys: a key closes it and goes on to the program.
        if router?.openQuestion?.isLive == true { router?.openQuestion?.finish(false) }
        super.keyDown(with: event)
        contentDidChange()
    }

    /// Esc's release ends a held Esc that closed the menu; the release goes on as before.
    override open func keyUp(with event: NSEvent) {
        if event.keyCode == 53 { escapeSpent = false }
        super.keyUp(with: event)
    }

    /// ⌘O and ⌘Y. ⌘O is ours only on a verified file under the pointer; otherwise it goes on as before.
    override open func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, window?.firstResponder === self, wants(event.modifierFlags), !event.isARepeat {
            stopHinting()
            switch event.charactersIgnoringModifiers?.lowercased() {
            case "o":
                let current = found ?? lastMove.flatMap { look(at: point(of: $0)) }
                // Only when an editor can take it; with none installed, ⌘O stays the program's.
                if let current, !current.isWeb, let router, router.canHandOff, let target = target(for: current) {
                    pendingMark?.invalidate()
                    router.handOff(target, in: self)
                    return true
                }
            case "y":
                if let router, router.listsTargets {
                    everything { [weak self] all in
                        guard let self else { return }
                        router.list(all.compactMap { self.target(for: $0) })
                    }
                    return true
                }
            default:
                pendingMark?.invalidate()
                pendingMark = nil
            }
        }
        return super.performKeyEquivalent(with: event)
    }

    override open func setFrameSize(_ newSize: NSSize) {
        if newSize != frame.size {
            tipSpent = nil
            stopHinting()
            clearMark()
            router?.dismissPopups()
        }
        super.setFrameSize(newSize)
        marks.frame = bounds
        hintLine.frame = bounds
    }

    // MARK: - Hints without ⌘

    /// No modifier at all: with ⌘ the mark speaks, with ⇧, ⌥ or ⌃ the user is doing something else.
    private func hintsMayShow(_ flags: NSEvent.ModifierFlags) -> Bool {
        isSmartEnabled && hoverHints != .off && flags.intersection([.command, .shift, .control, .option]).isEmpty
    }

    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// A plain move: a hint the pointer left goes at once. Nothing is looked up until the pointer has rested. The engine's
    /// view sends its drags through `mouseMoved` too: a button held is a selection or a program's drag, never a hint.
    private func hovered(_ event: NSEvent) {
        guard event.type == .mouseMoved, hintsMayShow(event.modifierFlags) else { return stopHinting() }
        let p = point(of: event)
        if hinted != nil, !hintRects.contains(where: { $0.contains(p) }) { hideHint() }
        if let spent = tipSpent, !spent.rects.contains(where: { $0.contains(p) }) { tipSpent = nil }
        rest()
    }

    /// One timer at a time: a move only pushes the moment back, and a timer that fires too early waits the rest.
    private func rest() {
        restDue = now + Self.restSeconds
        guard restTimer == nil else { return }
        armRest(Self.restSeconds)
    }

    private func armRest(_ seconds: TimeInterval) {
        restTimersArmed += 1
        restTimer = MainLoop.after(seconds) { [weak self] in self?.restTimerFired() }
    }

    private func restTimerFired() {
        restTimer = nil
        let left = restDue - now
        if left > 0.005 { return armRest(left) }
        restHere()
    }

    private func cancelRest() {
        restTimer?.invalidate()
        restTimer = nil
    }

    private func stopHinting() {
        cancelRest()
        hideHint()
    }

    private var mayHint: Bool {
        if let hoverAllowed { return hoverAllowed() }
        guard let window else { return false }
        return window.isKeyWindow && window.isVisible
    }

    /// The pointer has rested: one look, with the same finder, checks and rules as ⌘ (ssh links only, tmux absolute paths).
    private func restHere() {
        guard let resting = lastMove, hintsMayShow(heldFlags), hintsMayShow(currentModifiers()), found == nil, taking == nil, pendingMark == nil,
              router?.hasOpenPopup != true, mayHint else { return }
        let p = point(of: resting)
        guard bounds.contains(p) else { return }
        // Still on the hinted target: nothing to look up.
        if hinted != nil, hintRects.contains(where: { $0.contains(p) }) { return }
        // The settings surface or the card lies over the pane there: the tracking area still sends the moves, but the
        // text under the pointer is not what the person sees. One hit test, at rest only.
        guard isUncovered(at: resting.locationInWindow) else { return hideHint() }
        let start = now
        let there = look(at: p)
        hoverLooks += 1
        hoverLookSeconds.append(now - start)
        if hoverLookSeconds.count > 64 { hoverLookSeconds.removeFirst() }
        if let there { showHint(there, pointer: p) } else { hideHint() }
        hoverRestSeconds.append(now - start)
        if hoverRestSeconds.count > 64 { hoverRestSeconds.removeFirst() }
    }

    /// Nothing else in the window lies over this view at a point in window coordinates: not the settings surface, not the
    /// card or its list. AppKit sends a tracking area's moves to its owner whatever is on top. Nor another window: the
    /// accounts' panel hanging from the dashboard's button over the panes, the creature's menu, an island card
    /// (`coveredByAnotherWindow`, pack7 integration).
    func isUncovered(at windowPoint: NSPoint) -> Bool {
        guard let window, let content = window.contentView else { return true }
        guard let hit = content.hitTest(content.superview?.convert(windowPoint, from: nil) ?? windowPoint) else { return false }
        guard hit === self || hit.isDescendant(of: self) else { return false }
        return !coveredByAnotherWindow(window, window.convertPoint(toScreen: windowPoint))
    }

    /// Whether another window lies over `window` at a point (AppKit global). Tests replace it.
    public var coveredByAnotherWindow: @MainActor (NSWindow, NSPoint) -> Bool = SmartTerminalView.anotherWindowIsOnTop(of:at:)

    /// The window server's answer: the window a click at that point would hit is another one (windows that let clicks
    /// through do not count). A window that is not on a screen (the bench, tests at x -30000) is never covered; one call, at
    /// rest or on a move with ⌘ only.
    public static func anotherWindowIsOnTop(of window: NSWindow, at screenPoint: NSPoint) -> Bool {
        guard window.isVisible, window.screen != nil, window.windowNumber > 0 else { return false }
        let top = NSWindow.windowNumber(at: screenPoint, belowWindowWithWindowNumber: 0)
        return top > 0 && top != window.windowNumber
    }

    /// The modifier keys changed while another view has the keys: a split pane beside the focused one gets no
    /// flagsChanged, `SmartFeature` passes them on. Only the hint's part: with any modifier down the hint goes (⌘ marks
    /// here when the pointer moves, as before); when they are all up again a resting pointer rests again. Nothing reaches
    /// the engine or the program.
    func modifiersChanged(_ flags: NSEvent.ModifierFlags) {
        let keys: NSEvent.ModifierFlags = [.command, .shift, .control, .option]
        let wasHeld = !heldFlags.intersection(keys).isEmpty
        heldFlags = flags
        guard isSmartEnabled, hoverHints != .off else { return }
        if flags.intersection(keys).isEmpty {
            if wasHeld, lastMove != nil { rest() }
        } else {
            if flags.contains(.command), let hinted { tipSpent = (hinted, hintRects) }
            stopHinting()
        }
    }

    private func showHint(_ new: SmartFound, pointer: NSPoint) {
        if hinted != nil, hinted != new { hideHint() }
        hinted = new
        hintRows = [:]
        for span in new.spans { hintRows[span.row] = text(row: span.row) }
        hintRects = rects(of: new)
        hintLine.frame = bounds
        hintLine.theme = theme
        hintLine.show(hintRects)
        if hoverHints == .underlineAndTip, tipKind == nil, tipSpent?.found != new { showTip(for: new, pointer: pointer) }
        updateNotice()
    }

    func tipText(_ kind: HintKind) -> String {
        switch kind {
        case .folder: SmartKitStrings.tipFolder
        case .folderInFinder: SmartKitStrings.tipFolderInFinder
        case .file: router?.canHandOff == true ? SmartKitStrings.tipFileAndEditor : SmartKitStrings.tipFile
        case .picture: SmartKitStrings.tipPicture
        case .link: SmartKitStrings.tipLink
        case .app: SmartKitStrings.tipApp
        }
    }

    private func showTip(for found: SmartFound, pointer: NSPoint) {
        // The same decision as the click's (`outcome(of:)`): the tip and the click never disagree.
        let kind = HintKind(outcome(of: found))
        guard tipBook?.allows(kind) ?? true else { return }
        let text = tipText(kind)
        tip.theme = theme
        tip.fill(ChipView.Content(icon: kind.icon, lead: "", name: "", hint: text, accessibility: text))
        // After the text of the target's last row when it has room there, as the ⌘ chip; else under or above the target.
        let rowEnd = found.spans.last.flatMap { span in
            frame(of: TerminalCell(column: 0, row: span.row), columns: max(1, columns)).map { textEnd(row: span.row, rowFrame: $0) }
        }
        tip.frame = HintPlacement.tip(width: tip.idealWidth, height: ChipView.height, pointer: pointer, target: hintRects, rowEnd: rowEnd, in: bounds)
        tip.needsLayout = true
        tip.present(true)
        tipKind = kind
        tipShownAt = now
    }

    /// Counted as read only when it stayed long enough to be read.
    private func hideTip() {
        if let kind = tipKind, let shown = tipShownAt, now - shown >= HintTipLedger.readSeconds { tipBook?.read(kind) }
        tipKind = nil
        tipShownAt = nil
        if !tip.isHidden { tip.hideNow() }
    }

    /// At once: the pointer moved off, a button or key went down, ⌘ took over, the text changed.
    private func hideHint() {
        hideTip()
        guard hinted != nil else { return }
        hinted = nil
        hintRows = [:]
        hintRects = []
        hintLine.clear()
        updateNotice()
    }

    /// For the bench and pictures: the rest at once, as after the wait.
    public func restHoverNow() {
        cancelRest()
        restHere()
    }

    /// For the bench: whether a rest is waiting, and what is shown.
    public var isWaitingToRest: Bool { restTimer != nil }
    public var tipShown: String? { tipKind.map(\.rawValue) }
}
