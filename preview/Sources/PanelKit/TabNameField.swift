import AppKit

extension TabItem {
    /// The tip: what the tab is, then where it is and what runs, in full.
    var tip: (title: String, more: [String]) {
        let title = tipTitle ?? shorter.last ?? title
        return (title, [path, command].compactMap { $0 == title ? nil : $0 })
    }
}

/// Chooses the length of a title. Measures only when something it depends on has changed.
struct TabTitleFit {
    private var texts: [String] = [], room: CGFloat = -1, cuts = false, chosen = ""

    /// The longest form that fits, else the shortest; an agent's topic is cut then. Always measured in the heavier weight:
    /// choosing a tab must not change its words.
    mutating func text(of item: TabItem, room: CGFloat) -> String {
        guard !item.shorter.isEmpty || item.agent != nil else { return item.title }
        let all = [item.title] + item.shorter
        if all != texts || room != self.room || cuts != (item.agent != nil) {
            (texts, self.room, cuts) = (all, room, item.agent != nil)
            let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
            chosen = Self.choose(all, room: room, font: font)
            if cuts { chosen = Self.cut(chosen, room: room, font: font) }
        }
        return chosen
    }

    static func choose(_ texts: [String], room: CGFloat, font: NSFont) -> String {
        texts.first { fits($0, room, font) } ?? texts.last ?? ""
    }

    /// As much of the beginning as fits, and an ellipsis. Without any room yet (a strip not laid out) all of it.
    static func cut(_ text: String, room: CGFloat, font: NSFont) -> String {
        guard room > 0, !fits(text, room, font) else { return text }
        var fitting = 0, tooLong = text.count
        while tooLong - fitting > 1 {
            let middle = (fitting + tooLong) / 2
            if fits(ended(text, after: middle), room, font) { fitting = middle } else { tooLong = middle }
        }
        return ended(text, after: fitting)
    }

    private static func ended(_ text: String, after count: Int) -> String {
        var start = text.prefix(count)
        while start.last?.isWhitespace == true { start = start.dropLast() }
        return start + "…"
    }

    private static func fits(_ text: String, _ room: CGFloat, _ font: NSFont) -> Bool {
        ceil((text as NSString).size(withAttributes: [.font: font]).width) + 1 <= room
    }
}

/// The field in which a tab gets its name: glass where the tab was, and the words on exactly the place of its title.
/// The glass goes below the tab's icon and the text above it, so the strip holds two views.
@MainActor final class TabNameField: NSObject, NSTextFieldDelegate {
    let key: String
    /// What the field started with; the same words again are no change.
    let old: String
    let glass = NSGlassEffectView(), text: NSTextField = NameTextField()
    /// Return, Escape, or the keyboard went elsewhere.
    var onEnd: ((_ keep: Bool, _ hasKeyboard: Bool) -> Void)?
    private(set) var isOver = false
    private let fill = ColorView()
    private var shown = Spring(0, response: 0.24, damping: 0.74)
    private var style: ChromeStyle
    private let automatic: String
    /// Where the tab is, the whole of the glass once it has grown.
    private var area = CGRect.zero

    /// `shown`: the length of the title that is on the tab now.
    init(key: String, item: TabItem, shown: String, style: ChromeStyle) {
        self.key = key
        // Nobody wants to go on typing after "…/", nor to lose the end of a topic that was cut.
        let isCut = item.agent != nil && !([item.title] + item.shorter).contains(shown)
        old = shown.hasPrefix("…/") ? item.tip.title : isCut ? item.title : shown
        automatic = item.automatic ?? old
        self.style = style
        super.init()
        glass.style = .clear
        glass.contentView = fill
        glass.alphaValue = 0
        fill.borderWidth = 1.5
        text.isBordered = false
        text.drawsBackground = false
        text.focusRingType = .none
        text.font = .systemFont(ofSize: 13, weight: .semibold)
        text.usesSingleLineMode = true
        text.cell?.isScrollable = true
        text.cell?.wraps = false
        text.stringValue = old
        text.delegate = self
        text.setAccessibilityLabel(PanelKitStrings.tabName)
        apply(style)
    }

    func apply(_ style: ChromeStyle) {
        self.style = style
        glass.tintColor = style.liftTint
        fill.color = style.liftFill
        fill.borderColor = style.accent.withAlphaComponent(0.85)
        text.textColor = style.label
        text.placeholderAttributedString = NSAttributedString(string: automatic, attributes: [.foregroundColor: style.label3, .font: text.font!])
        paintEditor()
    }

    /// The editor exists only while the field has the keyboard.
    func paintEditor() {
        guard let editor = text.currentEditor() as? NSTextView else { return }
        editor.insertionPointColor = style.accent
        editor.selectedTextAttributes = [.backgroundColor: style.accent.withAlphaComponent(style.dark ? 0.55 : 0.30), .foregroundColor: style.label]
    }

    var presence: CGFloat { clamp01(CGFloat(shown.value)) }
    var isGone: Bool { isOver && shown.value < 0.02 }
    var hasKeyboard: Bool { text.currentEditor() != nil }

    func step(_ dt: Double) -> Bool {
        if !isOver, shown.target == 0 { shown.animate(to: 1) }
        return shown.step(dt)
    }

    func place(_ frame: CGRect) {
        area = frame
        let p = CGFloat(shown.value)
        glass.frame = frame.insetBy(dx: (1 - p) * 5, dy: (1 - p) * 3)
        glass.cornerRadius = glass.frame.height / 2
        glass.alphaValue = presence
        fill.frame = glass.bounds
        fill.cornerRadius = glass.cornerRadius
        // A text field draws 2 pt further in than a layer.
        text.frame = CGRect(x: frame.minX + TabCell.titleX - 2, y: frame.minY + ((frame.height - 16) / 2).rounded(), width: max(20, frame.width - TabCell.titleX - 10), height: 16)
    }

    /// The whole glass belongs to the field: a click above or below the words, on the icon or at the end puts the caret
    /// there (the editor takes the nearest letter) instead of ending the editing.
    func hitTest(_ point: CGPoint) -> NSView? {
        guard !isOver else { return nil }
        if let hit = text.hitTest(point) { return hit }
        return area.contains(point) ? (text.currentEditor() as NSView?) ?? text : nil
    }

    /// The words, for the last time. The glass fades; the text gives way to the tab's own title at once.
    func finish() -> String {
        isOver = true
        text.alphaValue = 0 // hidden, it would pass the keyboard on by itself
        shown.animate(to: 0, response: 0.18, damping: 1)
        return text.stringValue
    }

    func remove() {
        glass.removeFromSuperview()
        // Not from inside the end of its own editing.
        DispatchQueue.main.async { [text] in text.removeFromSuperview() }
    }

    // MARK: keys

    func control(_: NSControl, textView _: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)), #selector(NSResponder.insertTab(_:)), #selector(NSResponder.insertBacktab(_:)): onEnd?(true, true)
        case #selector(NSResponder.cancelOperation(_:)): onEnd?(false, true)
        default: return false
        }
        return true
    }

    func controlTextDidEndEditing(_: Notification) { onEnd?(true, false) }
}

/// The app has no Edit menu, so the keys that usually come from it are served here.
/// The words are drawn as the tab's title layer draws them, without font smoothing: with it AppKit makes them heavier,
/// and they would get thinner the moment the name is kept.
private final class NameTextField: NSTextField {
    override class var cellClass: AnyClass? {
        get { NameCell.self }
        set { super.cellClass = newValue }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard let editor = currentEditor() as? NSTextView, event.type == .keyDown else { return super.performKeyEquivalent(with: event) }
        switch (event.modifierFlags.intersection([.command, .control, .option, .shift]), event.charactersIgnoringModifiers?.lowercased()) {
        case (.command, "a"): editor.selectAll(nil)
        case (.command, "c"): editor.copy(nil)
        case (.command, "x"): editor.cut(nil)
        case (.command, "v"): editor.pasteAsPlainText(nil)
        case (.command, "z"): editor.undoManager?.undo()
        case ([.command, .shift], "z"): editor.undoManager?.redo()
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }
}

private final class NameCell: NSTextFieldCell {
    /// Its own editor, so that the words look the same while they are being typed.
    private lazy var editor: NSTextView = {
        let editor = NameEditor(usingTextLayoutManager: false) // draws its glyphs in `draw`, where the smoothing is switched off
        editor.isFieldEditor = true
        return editor
    }()

    override func fieldEditor(for controlView: NSView) -> NSTextView? { editor }

    override func drawInterior(withFrame cellFrame: NSRect, in controlView: NSView) {
        NSGraphicsContext.current?.cgContext.setShouldSmoothFonts(false)
        super.drawInterior(withFrame: cellFrame, in: controlView)
    }
}

private final class NameEditor: NSTextView {
    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.cgContext.setShouldSmoothFonts(false)
        super.draw(dirtyRect)
    }
}
