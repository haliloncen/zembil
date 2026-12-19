import AppKit

/// CSV and TSV as a table in the theme's colours. Quick Look draws them on white whatever the theme, so the card
/// draws them itself: the first row as titles, numbers aligned right, at most `rowLimit` rows.
struct Table: Equatable {
    var rows: [[String]]
    var total: Int
    var numeric: [Bool]

    static let rowLimit = 1000
    static let readLimit = 4 << 20

    /// Fields split the way spreadsheets do: quotes around a field may hold the separator, `""` is a quote.
    static func parse(_ text: String, separator: Character) -> Table {
        var rows: [[String]] = []
        var row: [String] = [], field = "", quoted = false, total = 0
        var chars = text.makeIterator()
        var pending: Character?
        func endRow() {
            row.append(field)
            field = ""
            if !(row.count == 1 && row[0].isEmpty) {
                total += 1
                if rows.count <= rowLimit { rows.append(row) }
            }
            row = []
        }
        while let c = pending ?? chars.next() {
            pending = nil
            if quoted {
                if c == "\"" {
                    if let n = chars.next() { if n == "\"" { field.append("\"") } else { quoted = false; pending = n } } else { quoted = false }
                } else { field.append(c) }
            } else if c == "\"", field.isEmpty {
                quoted = true
            } else if c == separator {
                row.append(field)
                field = ""
            } else if c == "\n" || c == "\r\n" || c == "\r" {
                endRow()
            } else {
                field.append(c)
            }
        }
        if !field.isEmpty || !row.isEmpty { endRow() }
        let width = rows.map(\.count).max() ?? 0
        let numeric = (0 ..< width).map { col in
            let values = rows.dropFirst().compactMap { $0.indices.contains(col) ? $0[col].trimmingCharacters(in: .whitespaces) : nil }.filter { !$0.isEmpty }
            return !values.isEmpty && values.allSatisfy { Double($0.replacingOccurrences(of: ",", with: ".")) != nil }
        }
        return Table(rows: rows, total: max(0, total), numeric: numeric)
    }

    static func read(_ url: URL) -> Table? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: readLimit) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        let tsv = url.pathExtension.lowercased() == "tsv" || (text.prefix(2000).filter { $0 == "\t" }.count > text.prefix(2000).filter { $0 == "," }.count)
        return parse(text, separator: tsv ? "\t" : (text.prefix(2000).filter { $0 == ";" }.count > text.prefix(2000).filter { $0 == "," }.count ? ";" : ","))
    }
}

final class TableBody: NSView, CardBody {
    private let scroll = NSScrollView()
    private let sheet = TableSheet()
    private var watcher: FileWatcher?
    private(set) var url: URL?
    var table: Table { sheet.table }
    var sheetForTests: TableSheet? { sheet }

    init(style: CardStyle) {
        super.init(frame: .zero)
        wantsLayer = true
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.documentView = sheet
        addSubview(scroll)
        sheet.style = style
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }

    func apply(_ style: CardStyle) { sheet.style = style; sheet.measure() }

    func show(_ url: URL) {
        self.url = url
        reload()
        watcher = FileWatcher(url: url) { [weak self] in self?.reload() }
    }

    private func reload() {
        guard let url else { return }
        sheet.table = Table.read(url) ?? Table(rows: [], total: 0, numeric: [])
        sheet.measure()
    }

    /// Height that shows every row (up to the card's own limit).
    var preferredHeight: CGFloat { sheet.frame.height + 2 }

    override func layout() {
        super.layout()
        scroll.frame = bounds
        sheet.measure()
    }

    func scroll(rows: Int) -> Bool {
        let clip = scroll.contentView
        let y = min(max(0, clip.bounds.minY + CGFloat(rows) * TableSheet.rowHeight), max(0, sheet.frame.height - clip.bounds.height))
        clip.scroll(to: CGPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
        return true
    }

    var pageRows: Int { max(1, Int(bounds.height / TableSheet.rowHeight) - 1) }

    func close() { watcher = nil }
}

final class TableSheet: NSView {
    static let rowHeight: CGFloat = 26
    static let pad: CGFloat = 12
    var table = Table(rows: [], total: 0, numeric: [])
    var style: CardStyle? { didSet { needsDisplay = true } }
    private(set) var widths: [CGFloat] = []

    override var isFlipped: Bool { true }

    private var font: NSFont { style?.mono(12) ?? .monospacedSystemFont(ofSize: 12, weight: .regular) }
    private var bold: NSFont { style?.mono(12, weight: .semibold) ?? .monospacedSystemFont(ofSize: 12, weight: .semibold) }

    func measure() {
        let columns = table.rows.map(\.count).max() ?? 0
        widths = (0 ..< columns).map { col in
            let sample = table.rows.prefix(200).compactMap { $0.indices.contains(col) ? $0[col] : nil }
            let widest = sample.map { ($0 as NSString).size(withAttributes: [.font: bold]).width }.max() ?? 0
            return min(260, ceil(widest)) + 2 * Self.pad
        }
        // A narrow table spreads over the card's width instead of ending in the middle of it.
        let room = (superview?.bounds.width ?? 0) - 8, used = widths.reduce(0, +)
        if columns > 0, room > used { widths = widths.map { $0 + floor((room - used) / CGFloat(columns)) } }
        let width = max(superview?.bounds.width ?? 0, widths.reduce(0, +) + 8)
        let height = CGFloat(table.rows.count + (table.total > table.rows.count ? 1 : 0)) * Self.rowHeight + 8
        setFrameSize(CGSize(width: width, height: height))
        needsDisplay = true
    }

    override func draw(_ dirty: NSRect) {
        guard let style else { return }
        let first = max(0, Int((dirty.minY - 4) / Self.rowHeight)), last = min(table.rows.count, Int((dirty.maxY - 4) / Self.rowHeight) + 1)
        let total = widths.reduce(0, +)
        for r in first ..< max(first, last) {
            let y = 4 + CGFloat(r) * Self.rowHeight
            if r == 0 {
                style.fill.setFill()
                NSBezierPath(roundedRect: CGRect(x: 4, y: y, width: total, height: Self.rowHeight), xRadius: 8, yRadius: 8).fill()
            } else if r % 2 == 0 {
                style.fill.withAlphaComponent(style.fill.alphaComponent * 0.45).setFill()
                NSBezierPath(roundedRect: CGRect(x: 4, y: y, width: total, height: Self.rowHeight), xRadius: 8, yRadius: 8).fill()
            }
            var x: CGFloat = 4
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byTruncatingTail
            for (c, w) in widths.enumerated() {
                let text = table.rows[r].indices.contains(c) ? table.rows[r][c] : ""
                // Numbers and their column's title on the right.
                let right = table.numeric.indices.contains(c) && table.numeric[c]
                paragraph.alignment = right ? .right : .left
                let attributes: [NSAttributedString.Key: Any] = [.font: r == 0 ? bold : font, .foregroundColor: r == 0 ? style.label2 : style.foreground, .paragraphStyle: paragraph]
                (text as NSString).draw(in: CGRect(x: x + Self.pad, y: y + 5, width: w - 2 * Self.pad, height: Self.rowHeight - 6), withAttributes: attributes)
                x += w
            }
        }
        if table.total > table.rows.count, last >= table.rows.count {
            let y = 4 + CGFloat(table.rows.count) * Self.rowHeight
            (Strings.more(table.total - table.rows.count) as NSString).draw(at: CGPoint(x: 4 + Self.pad, y: y + 5), withAttributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: style.label3])
        }
    }
}
