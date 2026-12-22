import AppKit
import ImageIO
import SmartKit

/// One row of the ⌘Y list.
struct ListItem: Equatable {
    var target: SmartTarget
    var facts: FileFacts
    var section: Section
    /// The folder every file of the list lies in, when they share one: rows then show their folder from there.
    var root: String?
    enum Section: Int, CaseIterable { case recent, other, links }

    var name: String {
        if target.isWeb { return target.url.host(percentEncoded: false) ?? target.url.absoluteString }
        return target.url.lastPathComponent
    }
    var detail: String {
        if target.isWeb {
            var rest = target.url.path(percentEncoded: false)
            if rest == "/" { rest = "" }
            return rest
        }
        let dir = target.url.deletingLastPathComponent().standardizedFileURL.path
        if let root {
            if dir == root { return "" }
            if dir.hasPrefix(root + "/") { return String(dir.dropFirst(root.count + 1)) }
        }
        return CardPaths.folder(of: target.url)
    }
    var lineText: String? {
        guard let line = target.line else { return nil }
        return target.column.map { "\(line):\($0)" } ?? "\(line)"
    }

    /// The targets in the order of the answer, one row per place, grouped: just changed, other, links.
    static func make(_ targets: [SmartTarget], now: Date = Date()) -> [ListItem] {
        var seen = Set<String>(), items: [ListItem] = []
        for t in targets {
            let key = t.isWeb ? t.url.absoluteString : t.url.standardizedFileURL.path
            guard seen.insert(key).inserted else { continue }
            let facts = FileFacts.look(t.url, now: now)
            let section: Section = t.isWeb ? .links : facts.isRecent ? .recent : .other
            items.append(ListItem(target: t, facts: facts, section: section))
        }
        let root = commonFolder(items.filter { !$0.target.isWeb }.map { $0.target.url.deletingLastPathComponent().standardizedFileURL.path })
        for i in items.indices { items[i].root = root }
        return Section.allCases.flatMap { s in items.filter { $0.section == s } }
    }

    /// The deepest folder shared by all `dirs`, if it is deeper than the home folder's level and there are two or more.
    static func commonFolder(_ dirs: [String]) -> String? {
        guard dirs.count >= 2 else { return nil }
        var common = dirs[0].split(separator: "/", omittingEmptySubsequences: true)
        for d in dirs.dropFirst() {
            let parts = d.split(separator: "/", omittingEmptySubsequences: true)
            var n = 0
            while n < min(common.count, parts.count), common[n] == parts[n] { n += 1 }
            common = Array(common.prefix(n))
        }
        guard common.count >= 3 else { return nil }
        return "/" + common.joined(separator: "/")
    }
}

/// The ⌘Y list ("On screen"): glass at the right edge, rows in the order of the answer, the preview follows the selection.
@MainActor
final class SmartListView: NSView {
    let surface = GlassSurface()
    private let scroll = NSScrollView()
    private let rows = ListRows()
    private let header = ListHeader()
    private(set) var items: [ListItem] = []
    private(set) var selected = 0
    var onSelect: ((Int) -> Void)?
    var onOpen: ((Int) -> Void)?
    var onKey: ((NSEvent) -> Bool)?
    private var style: CardStyle
    var still = false { didSet { apply(style) } }
    var hasKeys = false { didSet { if hasKeys != oldValue { paintKeys() } } }
    let ring = KeyRing()
    static let width: CGFloat = 396
    static let headerHeight: CGFloat = 36

    init(style: CardStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layer?.masksToBounds = false
        surface.cornerRadius = 20
        surface.tintAlpha = 0.62
        addSubview(surface)
        header.list = self
        addSubview(header)
        scroll.drawsBackground = false
        scroll.contentView.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.automaticallyAdjustsContentInsets = false
        scroll.documentView = rows
        addSubview(scroll)
        rows.list = self
        ring.cornerRadius = 20
        // Last, so it stays above the glass and the rows.
        addSubview(ring)
        setAccessibilityElement(true)
        setAccessibilityRole(.list)
        setAccessibilityLabel(Strings.onScreen)
        apply(style)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func keyDown(with event: NSEvent) { if onKey?(event) != true { super.keyDown(with: event) } }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .arrow) }

    func apply(_ style: CardStyle) {
        self.style = style
        surface.apply(style, still: still)
        rows.style = style
        header.needsDisplay = true
        scroll.scrollerKnobStyle = style.dark ? .light : .dark
        paintKeys()
        needsDisplay = true
    }

    private func paintKeys() {
        layer?.shadowColor = NSColor.black.cgColor
        layer?.shadowOpacity = hasKeys ? style.shadowAlpha : style.shadowAlpha * 0.78
        layer?.shadowRadius = hasKeys ? 25 : 22
        layer?.shadowOffset = CGSize(width: 0, height: -16)
        // A hairline always (light cards on a light sheet need an edge); mint while the keys are here.
        ring.color = KeyRing.color(keys: hasKeys, style)
    }

    func set(_ items: [ListItem], selected: Int) {
        self.items = items
        self.selected = items.isEmpty ? 0 : max(0, min(items.count - 1, selected))
        rows.reload()
        needsLayout = true
        needsDisplay = true
    }

    var selectedItem: ListItem? { items.indices.contains(selected) ? items[selected] : nil }

    func select(_ i: Int, notify: Bool = true) {
        guard items.indices.contains(i) else { return }
        selected = i
        rows.needsDisplay = true
        rows.scrollToSelection()
        if notify { onSelect?(i) }
    }

    func move(_ by: Int) {
        guard !items.isEmpty else { return }
        select((selected + by + items.count) % items.count)
    }

    var preferredHeight: CGFloat { Self.headerHeight + rows.contentHeight + 14 }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        surface.frame = bounds
        header.frame = CGRect(x: 0, y: 0, width: bounds.width, height: Self.headerHeight + 6)
        ring.frame = bounds
        layer?.shadowPath = CGPath(roundedRect: bounds, cornerWidth: 20, cornerHeight: 20, transform: nil)
        scroll.frame = CGRect(x: 6, y: Self.headerHeight + 6, width: bounds.width - 12, height: max(0, bounds.height - Self.headerHeight - 14))
        rows.frame = CGRect(x: 0, y: 0, width: scroll.contentSize.width, height: max(rows.contentHeight, scroll.contentSize.height))
        CATransaction.commit()
    }

    fileprivate func drawHeader(in bounds: CGRect) {
        let title = NSAttributedString(string: Strings.onScreen, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: style.label])
        let count = NSAttributedString(string: Strings.number(items.count), attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: style.label3])
        let hint = NSAttributedString(string: Strings.listHint, attributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .medium), .foregroundColor: style.label3])
        let y = 6 + (Self.headerHeight - title.size().height) / 2
        title.draw(at: CGPoint(x: 16, y: y))
        count.draw(at: CGPoint(x: 16 + title.size().width + 8, y: y))
        hint.draw(at: CGPoint(x: bounds.width - 16 - hint.size().width, y: 6 + (Self.headerHeight - hint.size().height) / 2))
    }
}

/// The title line above the rows; a view of its own so it sits over the glass.
@MainActor
private final class ListHeader: NSView {
    weak var list: SmartListView?
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) { list?.drawHeader(in: bounds) }
    override func hitTest(_: NSPoint) -> NSView? { nil }
}

/// The rows, drawn in one view: section titles and 34 pt rows.
@MainActor
final class ListRows: NSView {
    weak var list: SmartListView?
    var style: CardStyle? { didSet { needsDisplay = true } }
    private var hover: Int?
    static let row: CGFloat = 34, section: CGFloat = 28

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    /// Each row's place: (item index or nil for a section title, rect, section).
    private var layoutRows: [(Int?, CGRect, ListItem.Section?)] = []

    override func setFrameSize(_ size: NSSize) {
        let changed = size.width != frame.width
        super.setFrameSize(size)
        if changed { reload() }
    }

    func reload() {
        layoutRows = []
        guard let list else { return }
        var y: CGFloat = 0
        var last: ListItem.Section?
        for (i, item) in list.items.enumerated() {
            if item.section != last {
                layoutRows.append((nil, CGRect(x: 0, y: y, width: bounds.width, height: Self.section), item.section))
                y += Self.section
                last = item.section
            }
            layoutRows.append((i, CGRect(x: 0, y: y, width: bounds.width, height: Self.row), nil))
            y += Self.row
        }
        if list.items.isEmpty { layoutRows.append((nil, CGRect(x: 0, y: 0, width: bounds.width, height: Self.row), nil)) }
        needsDisplay = true
    }

    var contentHeight: CGFloat { (layoutRows.last?.1.maxY ?? Self.row) + 2 }

    func scrollToSelection() {
        guard let list, let r = layoutRows.first(where: { $0.0 == list.selected })?.1 else { return }
        scrollToVisible(r.insetBy(dx: 0, dy: -8))
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    private func index(at p: CGPoint) -> Int? { layoutRows.first { $0.0 != nil && $0.1.contains(p) }?.0 }
    override func mouseMoved(with event: NSEvent) {
        let i = index(at: convert(event.locationInWindow, from: nil))
        if i != hover { hover = i; needsDisplay = true }
    }
    override func mouseExited(with _: NSEvent) { hover = nil; needsDisplay = true }
    override func mouseDown(with event: NSEvent) {
        guard let list, let i = index(at: convert(event.locationInWindow, from: nil)) else { return }
        window?.makeFirstResponder(list)
        if event.clickCount == 2 { list.onOpen?(i) } else { list.select(i) }
    }

    override func draw(_: NSRect) {
        guard let list, let style else { return }
        if list.items.isEmpty {
            let t = NSAttributedString(string: Strings.nothingOnScreen, attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: style.label3])
            t.draw(at: CGPoint(x: 10, y: (Self.row - t.size().height) / 2))
            return
        }
        for (index, rect, section) in layoutRows {
            if let section {
                let title: String = switch section { case .recent: Strings.justChanged; case .other: Strings.other; case .links: Strings.links }
                let t = NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 11.5, weight: .semibold), .foregroundColor: style.label2])
                t.draw(at: CGPoint(x: 10, y: rect.maxY - 4 - t.size().height))
                continue
            }
            guard let index else { continue }
            let item = list.items[index]
            if index == list.selected || index == hover {
                (index == list.selected ? style.fill2 : style.fill).setFill()
                NSBezierPath(roundedRect: rect, xRadius: 11, yRadius: 11).fill()
            }
            let symbol = CardPaths.symbol(for: item.facts.kind)
            var x: CGFloat = 10
            if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 13, weight: .medium))?.tinted(style.mint) {
                let s = image.size
                image.draw(in: CGRect(x: x + (16 - s.width) / 2, y: rect.midY - s.height / 2, width: s.width, height: s.height))
            }
            x += 16 + 9
            var right = rect.maxX - 10
            if item.facts.isRecent {
                style.mint.setFill()
                NSBezierPath(ovalIn: CGRect(x: right - 7, y: rect.midY - 3.5, width: 7, height: 7)).fill()
            }
            right -= 7 + 9
            if let line = item.lineText {
                let l = NSAttributedString(string: line, attributes: [.font: style.mono(11.5), .foregroundColor: style.label2])
                right -= l.size().width
                l.draw(at: CGPoint(x: right, y: rect.midY - l.size().height / 2))
                right -= 9
            }
            let name = NSAttributedString(string: item.name, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: style.label])
            let nw = min(name.size().width, right - x)
            let nh = name.size().height
            name.draw(with: CGRect(x: x, y: rect.midY - nh / 2, width: nw, height: nh), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
            x += nw + 9
            if right - x > 20 {
                let p = NSMutableParagraphStyle()
                p.lineBreakMode = .byTruncatingHead
                let d = NSAttributedString(string: item.detail, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: style.label3, .paragraphStyle: p])
                let dh = d.size().height
                d.draw(with: CGRect(x: x, y: rect.midY - dh / 2, width: right - x, height: dh), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine])
            }
        }
    }
}

/// Names for paths as a person reads them.
enum CardPaths {
    /// Height over width of a picture, from its header only.
    static func aspect(ofImage url: URL) -> CGFloat? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
              let p = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              var w = p[kCGImagePropertyPixelWidth] as? CGFloat, var h = p[kCGImagePropertyPixelHeight] as? CGFloat, w > 0, h > 0 else { return nil }
        if let o = p[kCGImagePropertyOrientation] as? Int, o >= 5 { swap(&w, &h) }
        return h / w
    }

    /// The folder, with the home folder as ~.
    static func folder(of url: URL) -> String {
        let dir = url.deletingLastPathComponent().path
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        if dir == home { return "~" }
        if dir.hasPrefix(home + "/") { return "~" + dir.dropFirst(home.count) }
        return dir
    }

    static func symbol(for kind: CardKind) -> String {
        switch kind {
        case .code, .bigText: "doc.text"
        case .markdown: "doc.richtext"
        case .table: "tablecells"
        case .page: "macwindow"
        case .image: "photo"
        case .pdf: "doc.text.image"
        case .media: "film"
        case .folder: "folder"
        case .package: "app"
        case .web: "globe"
        case .missing, .unreadable, .other: "doc"
        }
    }
}
