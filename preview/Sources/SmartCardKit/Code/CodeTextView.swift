import AppKit
import SwiftHighlight

/// The smallest editor that is of use next to a terminal: NSTextView (TextKit 2) and nothing between the user and the
/// system's text input, so Turkish letters, dead keys, the emoji panel, dictation, VoiceOver and undo are Apple's own.
///
/// Colour is not stored in the text. A paragraph gets it when the text system asks for it to be laid out, so only the lines
/// on screen cost anything and typing never touches the rest. (After spike/smart-view: CodeTextView.)
@MainActor
final class CodeTextView: NSTextView, NSTextContentStorageDelegate, NSTextStorageDelegate {
    private(set) var colors: CodeColors!
    private(set) var language: Language = .plainText
    private var session: HighlightSession?
    private(set) var map = LineMap("")
    private var isLoading = false
    var newline = "\n"
    /// Number of the first line shown, minus one: a part of a big file starts further down.
    var lineOffset = 0
    var onLayout: (() -> Void)?
    var onSave: (() -> Void)?
    var onCancel: (() -> Void)?
    /// A double click while reading: the line (in the file's numbering) where editing should start.
    var onDoubleClick: ((Int) -> Void)?
    /// Above this a line is neither coloured nor wrapped character by character.
    nonisolated static let longestColouredLine = 4000
    /// Its own history: the panel's other fields keep theirs, and loading a file clears only this one.
    private let history = UndoManager()
    override var undoManager: UndoManager? { history }
    /// After ⌘Z or ⇧⌘Z: the text and what it is compared with may both have changed.
    var onHistory: (() -> Void)?
    @objc func undo(_: Any?) { if history.canUndo { history.undo(); onHistory?() } }
    @objc func redo(_: Any?) { if history.canRedo { history.redo(); onHistory?() } }

    static func make(colors: CodeColors) -> CodeTextView {
        let storage = NSTextContentStorage(), layout = NSTextLayoutManager()
        storage.addTextLayoutManager(layout)
        let container = NSTextContainer(size: CGSize(width: 400, height: 0))
        layout.textContainer = container
        let view = CodeTextView(frame: CGRect(x: 0, y: 0, width: 400, height: 300), textContainer: container)
        view.setUp(colors)
        return view
    }

    private func setUp(_ colors: CodeColors) {
        isRichText = false
        importsGraphics = false
        allowsUndo = true
        drawsBackground = false
        usesFontPanel = false
        isAutomaticQuoteSubstitutionEnabled = false
        isAutomaticDashSubstitutionEnabled = false
        isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false
        isAutomaticLinkDetectionEnabled = false
        isAutomaticDataDetectionEnabled = false
        isContinuousSpellCheckingEnabled = false
        isGrammarCheckingEnabled = false
        smartInsertDeleteEnabled = false
        inlinePredictionType = .no
        mathExpressionCompletionType = .no
        writingToolsBehavior = .none
        usesFindBar = true
        isIncrementalSearchingEnabled = true
        isVerticallyResizable = true
        isHorizontallyResizable = false
        autoresizingMask = [.width]
        maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        textContainerInset = NSSize(width: 0, height: 10)
        textContainer?.lineFragmentPadding = 0
        textContainer?.widthTracksTextView = true
        textContentStorage?.delegate = self
        textStorage?.delegate = self
        isEditable = false
        isSelectable = true
        apply(colors)
    }

    /// Long lines wrap at words under their indentation (the default); off: the text is as wide as its longest line and
    /// scrolls sideways. `CodePane` sets the container's width while wrapping.
    var wraps = true {
        didSet {
            guard wraps != oldValue, let container = textContainer else { return }
            // The view never sizes its own width (`isHorizontallyResizable` stays off): while lines wrap it follows the clip
            // view, otherwise `fitWidth` makes it as wide as the rows laid out (TextKit 2 would take the container's
            // million points for its size).
            if wraps {
                autoresizingMask = [.width]
                container.widthTracksTextView = true
                if let clip = enclosingScrollView?.contentView {
                    setFrameSize(NSSize(width: clip.bounds.width, height: frame.height))
                    clip.scroll(to: CGPoint(x: 0, y: clip.bounds.minY))
                }
            } else {
                container.widthTracksTextView = false
                container.size = CGSize(width: Self.unwrappedWidth, height: 0)
                autoresizingMask = []
            }
        }
    }

    /// The container's width while lines do not wrap: wider than any line the card colours, finite for the text system.
    static let unwrappedWidth: CGFloat = 1_000_000

    /// Lays the text out again (wrapping changed): the rows on screen now, and the view's size from them.
    func relayOut() {
        guard let layout = textLayoutManager else { return }
        widestRow = 0
        layout.invalidateLayout(for: layout.documentRange)
        layout.textViewportLayoutController.layoutViewport()
        if !wraps { fitWidth() }
        onLayout?()
    }

    /// While lines do not wrap: the view is as wide as the widest line laid out so far (TextKit 2 lays out what is on
    /// screen, so a longer line further down widens it when it comes), and never narrower than the visible width.
    func fitWidth() {
        guard !wraps, let layout = textLayoutManager, let clip = enclosingScrollView?.contentView else { return }
        // The rows' own ends: a fragment's frame is as wide as the container.
        if let range = layout.textViewportLayoutController.viewportRange {
            layout.enumerateTextLayoutFragments(from: range.location, options: []) { f in
                let x = f.layoutFragmentFrame.minX
                for line in f.textLineFragments { widestRow = max(widestRow, x + line.typographicBounds.maxX) }
                return f.rangeInElement.endLocation.compare(range.endLocation) == .orderedAscending
            }
        }
        let w = max(clip.bounds.width, ceil(widestRow + textContainerInset.width * 2 + CodePane.scrollerRoom))
        if abs(frame.width - w) > 0.5 { setFrameSize(NSSize(width: w, height: frame.height)) }
    }

    /// While lines do not wrap: a scroll to `range` (find, typing, ⌘G) first makes the view as wide as that range's rows,
    /// laid out for it when they are off screen, or the scroll could not go sideways as far as they reach.
    override func scrollRangeToVisible(_ range: NSRange) {
        if !wraps { widen(toShow: range) }
        super.scrollRangeToVisible(range)
    }

    private func widen(toShow range: NSRange) {
        guard let layout = textLayoutManager, let storage = textContentStorage, range.location <= (string as NSString).length,
              let start = storage.location(storage.documentRange.location, offsetBy: range.location),
              let end = storage.location(start, offsetBy: min(range.length, (string as NSString).length - range.location)),
              let wanted = NSTextRange(location: start, end: end) else { return }
        layout.ensureLayout(for: wanted)
        layout.enumerateTextLayoutFragments(from: start, options: [.ensuresLayout]) { f in
            let x = f.layoutFragmentFrame.minX
            for line in f.textLineFragments { widestRow = max(widestRow, x + line.typographicBounds.maxX) }
            return f.rangeInElement.endLocation.compare(end) == .orderedAscending
        }
        fitWidth()
    }

    /// The widest row laid out since the text was loaded, replaced from disk or the wrapping changed. Typing never
    /// narrows it: the view would shrink under the caret as rows leave the screen.
    private var widestRow: CGFloat = 0

    func apply(_ colors: CodeColors) {
        self.colors = colors
        insertionPointColor = colors.cursor
        selectedTextAttributes = [.backgroundColor: colors.selection]
        typingAttributes = colors.attributes
        defaultParagraphStyle = colors.paragraph
        font = colors.font
        guard let storage = textStorage, storage.length > 0 else { return }
        let selection = selectedRanges
        isLoading = true
        storage.setAttributes(colors.attributes, range: NSRange(location: 0, length: storage.length))
        isLoading = false
        selectedRanges = selection
    }

    // MARK: text

    /// `session`: made for this text off the main thread, or nil for plain text.
    func load(_ text: String, language: Language, session: HighlightSession?) {
        isLoading = true
        self.language = language
        self.session = session
        // The map first: the content storage may ask for the first paragraph's colours while the text is being set, and
        // with the old map it got none (line 1 stayed uncoloured until it was edited; found 2026-12-19).
        map = LineMap(text as NSString)
        textStorage?.setAttributedString(NSAttributedString(string: text, attributes: colors.attributes))
        widestRow = 0
        isLoading = false
        undoManager?.removeAllActions()
        setSelectedRange(NSRange(location: 0, length: 0))
    }

    var lineCount: Int { map.count }

    override func didChangeText() {
        super.didChangeText()
        onLayout?()
    }

    /// Called in the middle of every edit: typing, undo, drops, input methods. The content storage hears of it after us.
    nonisolated func textStorage(_: NSTextStorage, didProcessEditing mask: NSTextStorageEditActions, range edited: NSRange, changeInLength delta: Int) {
        guard mask.contains(.editedCharacters) else { return }
        MainActor.assumeIsolated { storageEdited(edited, delta: delta) }
    }

    private func storageEdited(_ edited: NSRange, delta: Int) {
        guard !isLoading, let storage = textStorage else { return }
        let text = storage.string as NSString
        // Whole lines go to the highlighter: their borders are known on both sides, so the deleted text is not needed.
        let first = map.line(at: edited.location), last = map.line(at: edited.location + edited.length - delta), below = map.count - 1 - last
        map.edit(text, edited: edited, delta: delta)
        guard let session else { return }
        let newLast = map.count - 1 - below
        let from = session.lineRange(first).lowerBound, to = last + 1 < session.lineCount ? session.lineRange(last + 1).lowerBound : session.utf8Count
        let lines = NSRange(map.starts[first] ..< NSMaxRange(map.range(of: newLast)))
        let changed = session.replace(utf8Range: from ..< to, with: text.substring(with: lines))
        // Lines below whose colours changed (an opened comment, a string): only those on screen need to hear it.
        if changed.upperBound > newLast + 1 { refresh(lines: newLast + 1 ..< changed.upperBound) }
    }

    private var stale: Range<Int>?

    /// After the edit is over: which lines are on screen is not known in the middle of one.
    private func refresh(lines: Range<Int>) {
        let waiting = stale != nil
        stale = min(lines.lowerBound, stale?.lowerBound ?? .max) ..< max(lines.upperBound, stale?.upperBound ?? 0)
        guard !waiting else { return }
        DispatchQueue.main.async { [weak self] in self?.refreshStale() }
    }

    private func refreshStale() {
        guard let lines = stale else { return }
        stale = nil
        guard let visible = visibleLines else { return }
        let part = lines.clamped(to: max(0, visible.lowerBound - 50) ..< min(map.count, visible.upperBound + 50))
        guard !part.isEmpty else { return }
        invalidateColours(NSRange(map.starts[part.lowerBound] ..< NSMaxRange(map.range(of: part.upperBound - 1))))
    }

    /// Makes the content storage build these paragraphs again. `recordEditAction` alone does not: the content storage keeps
    /// its paragraphs until the NSTextStorage says they changed. NSTextView then moves the caret to the end of the range,
    /// so the selection is put back; with marked text (a dead key waiting) it waits.
    func invalidateColours(_ range: NSRange) {
        guard let storage = textStorage, NSMaxRange(range) <= storage.length, range.length > 0 else { return }
        if hasMarkedText() { return DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in self?.invalidateColours(range) } }
        let selection = selectedRanges
        isLoading = true
        storage.beginEditing()
        storage.edited(.editedAttributes, range: range, changeInLength: 0)
        storage.endEditing()
        isLoading = false
        selectedRanges = selection
    }

    /// For tests: the colour a character is drawn with.
    func drawnColour(at location: Int) -> NSColor? {
        guard let content = textContentStorage, let at = content.location(content.documentRange.location, offsetBy: location) else { return nil }
        var found: NSColor?
        content.enumerateTextElements(from: at, options: []) { element in
            if let p = element as? NSTextParagraph, let range = p.elementRange {
                let local = content.offset(from: range.location, to: at)
                found = p.attributedString.attribute(.foregroundColor, at: local, effectiveRange: nil) as? NSColor
            }
            return false
        }
        return found
    }

    var visibleLines: Range<Int>? {
        guard let range = textLayoutManager?.textViewportLayoutController.viewportRange, let storage = textContentStorage else { return nil }
        let from = storage.offset(from: storage.documentRange.location, to: range.location), to = storage.offset(from: storage.documentRange.location, to: range.endLocation)
        guard from >= 0, to >= from, to <= map.length else { return nil }
        return map.line(at: from) ..< map.line(at: to) + 1
    }

    // MARK: colour

    nonisolated func textContentStorage(_: NSTextContentStorage, textParagraphWith range: NSRange) -> NSTextParagraph? {
        nonisolated(unsafe) var paragraph: NSTextParagraph?
        MainActor.assumeIsolated { paragraph = styled(range) }
        return paragraph
    }

    private func styled(_ range: NSRange) -> NSTextParagraph? {
        guard let storage = textStorage, NSMaxRange(range) <= storage.length, range.length > 0, range.length < Self.longestColouredLine else { return nil }
        let line = map.line(at: range.location)
        let whole = map.range(of: line)
        let text = (storage.string as NSString).substring(with: whole)
        // Half the visible width at most, wrapping or not (the container is a million points wide while lines do not
        // wrap), so a line's paragraph is the same either way and a toggle need not make it again.
        let visible = min(textContainer?.size.width ?? 800, enclosingScrollView?.contentSize.width ?? 800)
        let indent = Self.indentColumns(text, width: Int(max(0, visible) / max(1, colors.column) / 2))
        let tokens = session.flatMap { line < $0.lineCount ? $0.lineRelativeTokens(inLine: line) : nil } ?? []
        guard !tokens.isEmpty || indent > 0 else { return nil }
        let result = NSMutableAttributedString(attributedString: storage.attributedSubstring(from: range))
        // Wrapped rows keep the line's indentation.
        if indent > 0 { result.addAttribute(.paragraphStyle, value: colors.paragraph(indent: indent), range: NSRange(location: 0, length: result.length)) }
        // Bytes → UTF-16 in one walk over the line; tokens come in order.
        let utf8 = text.utf8, shift = range.location - whole.location
        var index = utf8.startIndex, byte = 0, unit = 0
        func move(to target: Int) {
            guard target > byte, let next = utf8.index(index, offsetBy: target - byte, limitedBy: utf8.endIndex) else { return }
            unit += text.utf16.distance(from: index, to: next)
            index = next; byte = target
        }
        for token in tokens {
            move(to: token.range.lowerBound); let a = unit
            move(to: token.range.upperBound); let b = unit
            guard let color = colors.color(token.scope) else { continue }
            let part = NSIntersectionRange(NSRange(location: a - shift, length: b - a), NSRange(location: 0, length: range.length))
            if part.length > 0 { result.addAttribute(.foregroundColor, value: color, range: part) }
        }
        return NSTextParagraph(attributedString: result)
    }

    /// Columns of a line's leading spaces and tabs (tabs to the next multiple of 4), at most `width`.
    static func indentColumns(_ text: String, width: Int) -> Int {
        var n = 0
        for c in text.utf16 {
            if c == 32 { n += 1 } else if c == 9 { n = (n / 4 + 1) * 4 } else { break }
            if n >= width { return width }
        }
        return n
    }

    // MARK: moving about

    /// Line in the file's numbering (1-based) → index of the line in this text (0-based), clamped.
    func local(_ line: Int) -> Int { min(max(1, line - lineOffset), map.count) - 1 }

    /// 1-based, in the file's numbering. Selects nothing, puts the caret there (after the indentation when `column` is
    /// nil) and the line a little above the middle.
    func go(toLine line: Int, column: Int? = nil) {
        let l = local(line), range = map.range(of: l)
        let text = (string as NSString).substring(with: range)
        let indent = (text.prefix { $0 == " " || $0 == "\t" } as Substring).utf16.count
        let end = max(range.location, NSMaxRange(range) - (l + 1 < map.count ? newline.utf16.count : 0))
        let at = min(range.location + (column.map { max(0, $0 - 1) } ?? indent), end)
        setSelectedRange(NSRange(location: at, length: 0))
        centre(at)
    }

    /// `relocateViewport(to:)` lays out every line before the place: 2.6 s and 700 MB for the end of a 10 MB file. Instead:
    /// scroll to where the place would be if all rows were alike, lay out only what is then on screen, read the true frame,
    /// correct. The text system's guesses for the rest are good enough for a scroller.
    func centre(_ location: Int, at share: CGFloat = 0.38) {
        guard let layout = textLayoutManager, let storage = textContentStorage, let clip = enclosingScrollView?.contentView,
              let place = storage.location(storage.documentRange.location, offsetBy: location) as (any NSTextLocation)? else { return }
        let viewport = layout.textViewportLayoutController
        func scroll(_ y: CGFloat) {
            clip.scroll(to: CGPoint(x: clip.bounds.minX, y: max(0, min(y - clip.bounds.height * share, max(0, frame.height - clip.bounds.height)))))
            enclosingScrollView?.reflectScrolledClipView(clip)
            viewport.layoutViewport()
        }
        let line = map.line(at: location)
        scroll(textContainerOrigin.y + CGFloat(line) * (frame.height / CGFloat(max(1, map.count))))
        for _ in 0 ..< 3 {
            guard let fragment = layout.textLayoutFragment(for: place) else { break }
            let y = fragment.layoutFragmentFrame.minY + textContainerOrigin.y
            if abs(y - (clip.bounds.minY + clip.bounds.height * share)) < colors.rowHeight { break }
            scroll(y)
        }
        if !wraps { reveal(place, in: clip) }
        onLayout?()
    }

    /// Lines that do not wrap: sideways to where the place is, from the line's start when it fits there.
    private func reveal(_ place: any NSTextLocation, in clip: NSClipView) {
        guard let layout = textLayoutManager else { return }
        fitWidth()
        var x: CGFloat?
        layout.enumerateTextSegments(in: NSTextRange(location: place), type: .selection, options: []) { _, frame, _, _ in
            x = frame.minX
            return false
        }
        guard let x else { return }
        let width = clip.bounds.width, margin = colors.column * 4
        let left: CGFloat = x + margin <= width ? 0 : min(x - width / 2, max(0, frame.width - width))
        guard abs(left - clip.bounds.minX) > 0.5 else { return }
        clip.scroll(to: CGPoint(x: max(0, left), y: clip.bounds.minY))
        enclosingScrollView?.reflectScrolledClipView(clip)
    }

    /// 1-based, in the file's numbering.
    var caretLine: Int { map.line(at: selectedRange().location) + 1 + lineOffset }
    var caretColumn: Int { selectedRange().location - map.starts[map.line(at: selectedRange().location)] + 1 }

    /// Replaces the text with a newer one by the smallest change, as one undoable step. Caret and scroll stay.
    /// Returns the first changed line (0-based), or nil when nothing changed.
    @discardableResult
    func replaceAll(with text: String, undoable: Bool = true) -> Int? {
        let old = string as NSString, new = text as NSString
        var head = 0
        let shortest = min(old.length, new.length)
        while head < shortest, old.character(at: head) == new.character(at: head) { head += 1 }
        var tail = 0
        while tail < shortest - head, old.character(at: old.length - 1 - tail) == new.character(at: new.length - 1 - tail) { tail += 1 }
        // Never cut a character in two.
        if head > 0, head < old.length || head < new.length, CFStringIsSurrogateHighCharacter(old.character(at: head - 1)) { head -= 1 }
        if tail > 0, CFStringIsSurrogateLowCharacter(old.character(at: old.length - tail)) { tail -= 1 }
        let range = NSRange(location: head, length: old.length - head - tail), piece = new.substring(with: NSRange(location: head, length: new.length - head - tail))
        guard range.length > 0 || !piece.isEmpty else { return nil }
        let selection = selectedRange(), clip = enclosingScrollView?.contentView, offset = clip?.bounds.origin
        let wasEditable = isEditable
        // A read-only view takes the change too; the text system refuses it unless it is editable for the moment.
        isEditable = true
        if !undoable { undoManager?.disableUndoRegistration() }
        breakUndoCoalescing()
        if shouldChangeText(in: range, replacementString: piece) {
            textStorage?.replaceCharacters(in: range, with: NSAttributedString(string: piece, attributes: colors.attributes))
            didChangeText()
            // A newer text, as at loading: its rows measure the width again when they are laid out (a long line that went
            // takes its room with it).
            widestRow = 0
        }
        breakUndoCoalescing()
        if !undoable { undoManager?.enableUndoRegistration() }
        isEditable = wasEditable
        let delta = (piece as NSString).length - range.length
        func moved(_ p: Int) -> Int { p <= range.location ? p : p >= NSMaxRange(range) ? p + delta : min(p, range.location + (piece as NSString).length) }
        setSelectedRange(NSRange(moved(selection.location) ..< max(moved(selection.location), moved(NSMaxRange(selection)))))
        if let clip, let offset { clip.scroll(to: offset); enclosingScrollView?.reflectScrolledClipView(clip) }
        onLayout?()
        return map.line(at: head)
    }

    // MARK: mouse and keys

    override func mouseDown(with event: NSEvent) {
        if !isEditable, event.clickCount == 2, let onDoubleClick {
            let point = convert(event.locationInWindow, from: nil)
            let at = characterIndexForInsertion(at: point)
            onDoubleClick(map.line(at: min(max(0, at), map.length)) + 1 + lineOffset)
            return
        }
        super.mouseDown(with: event)
    }

    override func insertNewline(_ sender: Any?) {
        // Keep the indentation of the line; the file's own kind of line end.
        let line = map.range(of: map.line(at: selectedRange().location)), text = (string as NSString).substring(with: line)
        let indent = text.prefix { $0 == " " || $0 == "\t" }.prefix(selectedRange().location - line.location)
        insertText(newline + indent, replacementRange: selectedRange())
    }

    override func insertTab(_ sender: Any?) {
        // As the file does it: a tab where tabs are used, else spaces to the next stop.
        if string.prefix(20000).contains("\n\t") { return super.insertTab(sender) }
        let column = selectedRange().location - map.starts[map.line(at: selectedRange().location)]
        insertText(String(repeating: " ", count: 4 - column % 4), replacementRange: selectedRange())
    }

    override func cancelOperation(_ sender: Any?) { onCancel?() }

    /// The editor's own keys, when a key reaches it through the window (the card's key handler comes first in the app).
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.type == .keyDown, window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        switch (flags, event.charactersIgnoringModifiers?.lowercased() ?? "") {
        case (.command, "s"): onSave?()
        case (.command, "f"): find(.showFindInterface)
        case (.command, "g"): find(.nextMatch)
        case ([.command, .shift], "g"): find(.previousMatch)
        case (.command, "v") where isEditable: pasteAsPlainText(nil)
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }

    func find(_ action: NSTextFinder.Action) {
        let item = NSMenuItem()
        item.tag = action.rawValue
        performTextFinderAction(item)
    }

    // MARK: viewport (macOS 27: NSTextView is its own viewport delegate, so line numbers need no notifications)

    override func textViewportLayoutControllerDidLayout(_ controller: NSTextViewportLayoutController) {
        super.textViewportLayoutControllerDidLayout(controller)
        if !wraps { fitWidth() }
        onLayout?()
    }

    /// The first row of every line on screen, in this view's coordinates. `line` is 1-based in this text.
    func visibleRows() -> [(line: Int, frame: CGRect)] {
        guard let layout = textLayoutManager, let storage = textContentStorage, let range = layout.textViewportLayoutController.viewportRange else { return [] }
        var out: [(Int, CGRect)] = []
        let origin = textContainerOrigin
        layout.enumerateTextLayoutFragments(from: range.location, options: []) { f in
            let at = storage.offset(from: storage.documentRange.location, to: f.rangeInElement.location)
            guard at >= 0, at <= self.map.length else { return false }
            let line = self.map.line(at: at)
            if self.map.starts[line] == at {
                let row = f.textLineFragments.first?.typographicBounds ?? .zero
                out.append((line + 1, CGRect(x: 0, y: f.layoutFragmentFrame.minY + row.minY + origin.y, width: self.bounds.width, height: row.height)))
            }
            return f.rangeInElement.endLocation.compare(range.endLocation) == .orderedAscending
        }
        return out
    }

    /// The whole height of a line (all its wrapped rows), in this view's coordinates, if it is laid out.
    func frame(ofLine line: Int) -> CGRect? {
        guard let layout = textLayoutManager, let storage = textContentStorage, line >= 0, line < map.count,
              let place = storage.location(storage.documentRange.location, offsetBy: map.starts[line]),
              let fragment = layout.textLayoutFragment(for: place) else { return nil }
        let f = fragment.layoutFragmentFrame
        return CGRect(x: 0, y: f.minY + textContainerOrigin.y, width: bounds.width, height: max(colors.rowHeight, f.height))
    }
}

/// Zembil has no menu bar, so nothing turns ⌘C, ⌘V, ⌘X, ⌘A and ⌘Z into actions. The action goes down the responder
/// chain from whatever has the focus in the card: the code view, the find field.
@MainActor
enum StandardEditKeys {
    static func handle(_ event: NSEvent, in window: NSWindow) -> Bool {
        guard event.type == .keyDown else { return false }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let action: Selector? = switch (flags, event.charactersIgnoringModifiers?.lowercased() ?? "") {
        case (.command, "c"): #selector(NSText.copy(_:))
        case (.command, "x"): #selector(NSText.cut(_:))
        case (.command, "v"): #selector(NSText.paste(_:))
        case (.command, "a"): #selector(NSText.selectAll(_:))
        case (.command, "z"): Selector(("undo:"))
        case ([.command, .shift], "z"): Selector(("redo:"))
        default: nil
        }
        guard let action, let responder = window.firstResponder else { return false }
        return responder.tryToPerform(action, with: nil)
    }
}
