import AppKit
import SwiftHighlight

/// Line numbers, drawn beside the text from the rows the text system has just laid out.
@MainActor
final class LineGutter: NSView {
    weak var code: CodeTextView?
    var style: CardStyle? { didSet { needsDisplay = true } }
    /// Drawn in full colour: the line the mention names, and the caret's line while editing (file numbering).
    var strong: Set<Int> = [] { didSet { if strong != oldValue { needsDisplay = true } } }
    private var rows: [(line: Int, y: CGFloat, height: CGFloat)] = []

    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    func refresh() {
        guard let code, let clip = code.enclosingScrollView?.contentView else { return }
        let top = clip.bounds.minY
        let new = code.visibleRows().map { (line: $0.line + code.lineOffset, y: $0.frame.minY - top, height: $0.frame.height) }
        guard new.count != rows.count || !zip(new, rows).allSatisfy({ $0.line == $1.line && abs($0.y - $1.y) < 0.1 }) else { return }
        rows = new
        needsDisplay = true
    }

    static func width(lastLine: Int, font: NSFont) -> CGFloat {
        let digit = ("0" as NSString).size(withAttributes: [.font: font]).width
        return max(44, CGFloat(max(3, String(lastLine).count)) * digit + 16)
    }

    override func draw(_: NSRect) {
        guard let style, let code else { return }
        let font = style.mono(max(9, code.colors.font.pointSize - 1))
        for row in rows {
            let text = "\(row.line)" as NSString
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: strong.contains(row.line) ? style.foreground : style.gutter]
            let size = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: bounds.width - size.width, y: row.y + (row.height - size.height) / 2), withAttributes: attributes)
        }
    }
}

/// A file as coloured text with line numbers and the mention's line marked by a soft band. Knows nothing of files.
@MainActor
final class CodePane: NSView {
    let code: CodeTextView
    let scroll = NSScrollView()
    let gutter = LineGutter()
    private let band = CALayer()
    private let flash = CALayer()
    private(set) var style: CardStyle
    /// The line the mention names, in the file's numbering; drawn with a band.
    var targetLine: Int? { didSet { gutterStrong(); placeBands() } }
    /// Gap between the numbers and the text.
    static let gap: CGFloat = 16
    static let leading: CGFloat = 4
    /// Kept free at the text's right for the overlay scroller.
    static let scrollerRoom: CGFloat = 14
    /// Long lines wrap (the default); off: one row per line, a horizontal scroller, the gutter stays where it is.
    var wraps: Bool {
        get { code.wraps }
        set {
            guard newValue != code.wraps else { return }
            // The line at the top stays at the top.
            let top = code.visibleRows().first.map { $0.line - 1 }
            scroll.hasHorizontalScroller = !newValue
            code.wraps = newValue
            needsLayout = true
            layoutSubtreeIfNeeded()
            code.relayOut()
            if let top { code.centre(code.map.starts[min(top, code.map.count - 1)], at: 0) }
            laidOut()
        }
    }

    init(style: CardStyle) {
        self.style = style
        code = CodeTextView.make(colors: CodeColors(style))
        super.init(frame: .zero)
        wantsLayer = true
        band.actions = ["position": NSNull(), "bounds": NSNull(), "hidden": NSNull()]
        flash.actions = ["position": NSNull(), "bounds": NSNull()]
        layer?.addSublayer(band)
        layer?.addSublayer(flash)
        flash.opacity = 0
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.drawsBackground = false
        scroll.contentView.drawsBackground = false
        scroll.automaticallyAdjustsContentInsets = false
        scroll.documentView = code
        scroll.findBarPosition = .aboveContent
        gutter.code = code
        gutter.style = style
        addSubview(scroll)
        addSubview(gutter)
        code.onLayout = { [weak self] in self?.laidOut() }
        scroll.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(moved), name: NSView.boundsDidChangeNotification, object: scroll.contentView)
        NotificationCenter.default.addObserver(self, selector: #selector(moved), name: NSTextView.didChangeSelectionNotification, object: code)
        apply(style)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func apply(_ style: CardStyle) {
        self.style = style
        code.apply(CodeColors(style))
        gutter.style = style
        band.backgroundColor = style.targetBand.cgColor
        flash.backgroundColor = style.mint.withAlphaComponent(style.dark ? 0.26 : 0.20).cgColor
        scroll.scrollerKnobStyle = style.dark ? .light : .dark
        needsLayout = true
    }

    @objc private func moved() { laidOut() }

    /// Digits of the last line number the gutter was laid out for.
    private var digits = 0

    private func laidOut() {
        // A part of a big file, or a file that grew past 999 lines: the numbers need a wider gutter.
        if String(code.lineCount + code.lineOffset).count != digits { needsLayout = true }
        gutter.refresh()
        gutterStrong()
        placeBands()
    }

    private func gutterStrong() {
        var s = Set<Int>()
        if let targetLine { s.insert(targetLine) }
        if code.isEditable { s.insert(code.caretLine) }
        gutter.strong = s
    }

    override func layout() {
        super.layout()
        digits = String(code.lineCount + code.lineOffset).count
        let w = LineGutter.width(lastLine: code.lineCount + code.lineOffset, font: style.codeFont)
        gutter.frame = CGRect(x: Self.leading, y: 0, width: w - Self.leading, height: bounds.height)
        scroll.frame = CGRect(x: w + Self.gap, y: 0, width: max(10, bounds.width - w - Self.gap), height: bounds.height)
        if code.wraps {
            code.textContainer?.size = CGSize(width: max(10, scroll.contentSize.width - Self.scrollerRoom), height: 0)
        } else {
            // A wider card: the text view at least as wide as the clip at once (the viewport need not be laid out again
            // for it), so no strip at the right misses the text.
            code.fitWidth()
        }
        laidOut()
    }

    /// Rectangle of a line in this view, if it is on screen.
    func rect(ofLine fileLine: Int) -> CGRect? {
        let l = fileLine - code.lineOffset - 1
        guard l >= 0, l < code.lineCount, let f = code.frame(ofLine: l) else { return nil }
        let r = convert(f, from: code)
        return CGRect(x: 0, y: r.minY, width: bounds.width, height: r.height)
    }

    private func placeBands() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let targetLine, let r = rect(ofLine: targetLine), r.maxY > 0, r.minY < bounds.height {
            band.frame = r
            band.isHidden = false
        } else {
            band.isHidden = true
        }
        if let flashLine, let r = rect(ofLine: flashLine) { flash.frame = r }
        CATransaction.commit()
    }

    private var flashLine: Int?

    /// A line that changed on disk glows mint for a moment (a cross-fade with Reduce Motion: the same, it only fades).
    func flash(line fileLine: Int) {
        flashLine = fileLine
        placeBands()
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [1, 1, 0]
        fade.keyTimes = [0, 0.25, 1]
        fade.duration = 1.6
        flash.opacity = 0
        flash.add(fade, forKey: "flash")
    }

    /// Scrolls by rows (↑ ↓) or pages; false when it cannot move further that way.
    @discardableResult
    func scroll(rows: Int) -> Bool {
        let clip = scroll.contentView
        let maxY = max(0, code.frame.height - clip.bounds.height)
        let y = min(maxY, max(0, clip.bounds.minY + CGFloat(rows) * style.theme.rowHeight))
        guard y != clip.bounds.minY else { return false }
        // Sideways stays where it is (lines that do not wrap).
        clip.scroll(to: CGPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
        return true
    }

    var pageRows: Int { max(1, Int(scroll.contentView.bounds.height / style.theme.rowHeight) - 2) }
}
