import cmark_gfm
import cmark_gfm_extensions
import Foundation

typealias CMNode = UnsafeMutablePointer<cmark_node>
typealias CMIter = UnsafeMutablePointer<cmark_iter>

// l10n-scan: off (HTML, not UI; an alert's title is GitHub's word for it, see `alerts`)

/// Writes the HTML of a parsed document. It goes through cmark's iterator and never calls itself, so a text nested a
/// hundred thousand deep costs no stack.
struct Walker {
    private(set) var out = ""
    private let picture: (String) -> String?
    private let code: (String, String) -> String?
    /// The writer's own HTML. One stack for the whole document, so `<td>` in one HTML block and `</td>` in a later one belong
    /// together; each block is a scope, so neither closes an element of ours.
    private var raw: HTMLSanitizer
    /// Inline tags of the paragraph, heading or cell at work.
    private var tags: InlineTags?

    private var closers: [CMNode: String] = [:]
    /// Written already, or not to be written.
    private var skipped: Set<CMNode> = []
    /// A paragraph that held only an alert's mark.
    private var bare: Set<CMNode> = []
    private var anchors: [String: Int] = [:]
    private var notes: [String: Int] = [:], references: [Int: Int] = [:], returned: Set<CMNode> = []
    private var inNotes = false
    private var depth = 0, words = LongWords()
    private var column = 0
    private var alignments: [UInt8] = []

    init(picture: @escaping (String) -> String?, code: @escaping (String, String) -> String?) {
        self.picture = picture
        self.code = code
        raw = HTMLSanitizer(link: Self.safe) { Self.image($0, picture) }
    }

    mutating func walk(_ root: CMNode) {
        guard let iter = cmark_iter_new(root) else { return }
        defer { cmark_iter_free(iter) }
        while true {
            let event = cmark_iter_next(iter)
            if event == CMARK_EVENT_DONE { break }
            guard let node = cmark_iter_get_node(iter) else { continue }
            let entering = event == CMARK_EVENT_ENTER
            if skipped.contains(node) {
                if entering, !Self.isLeaf(node) { cmark_iter_reset(iter, node, CMARK_EVENT_EXIT) }
                continue
            }
            visit(node, entering: entering, iter)
        }
        if inNotes { out += "</ol>\n</section>\n" }
        out += raw.closeAll()
    }

    // MARK: nodes

    static func literal(_ node: CMNode) -> String { cmark_node_get_literal(node).map { String(cString: $0) } ?? "" }
    private static func kind(_ node: CMNode) -> String { cmark_node_get_type_string(node).map { String(cString: $0) } ?? "" }
    private static func address(_ node: CMNode) -> String { cmark_node_get_url(node).map { String(cString: $0) } ?? "" }
    private static func title(_ node: CMNode) -> String { cmark_node_get_title(node).map { String(cString: $0) } ?? "" }

    private static func isLeaf(_ node: CMNode) -> Bool {
        switch cmark_node_get_type(node) {
        case CMARK_NODE_HTML_BLOCK, CMARK_NODE_THEMATIC_BREAK, CMARK_NODE_CODE_BLOCK, CMARK_NODE_TEXT,
             CMARK_NODE_SOFTBREAK, CMARK_NODE_LINEBREAK, CMARK_NODE_CODE, CMARK_NODE_HTML_INLINE: true
        default: false
        }
    }

    /// The words of a heading or a picture, without marks.
    private func plain(_ node: CMNode, limit: Int = 4000) -> String {
        guard let iter = cmark_iter_new(node) else { return "" }
        defer { cmark_iter_free(iter) }
        var s = "", tags = InlineTags(block: node)
        while s.utf8.count < limit, cmark_iter_next(iter) != CMARK_EVENT_DONE {
            guard let n = cmark_iter_get_node(iter), cmark_iter_get_event_type(iter) == CMARK_EVENT_ENTER else { continue }
            switch tags.action(for: n) {
            case .hide: continue
            case .literal: s += Self.literal(n); continue
            case .show: break
            }
            switch cmark_node_get_type(n) {
            case CMARK_NODE_TEXT, CMARK_NODE_CODE: s += Self.literal(n)
            case CMARK_NODE_SOFTBREAK, CMARK_NODE_LINEBREAK: s += " "
            default: break
            }
        }
        return s
    }

    private mutating func visit(_ node: CMNode, entering: Bool, _ iter: CMIter) {
        let type = cmark_node_get_type(node)
        if entering { begin(node, type) } else { end(node, type) }
        if isContainer(type) {
            depth += entering ? 1 : -1
            // Nobody reads the hundredth quote in a quote; a megabyte of `>` would be thirty of tags.
            if entering, depth > 100 { closers[node] = ""; return }
        }
        if !entering, let closer = closers.removeValue(forKey: node) { out += closer; return }
        if entering {
            switch tags?.action(for: node) ?? .show {
            case .literal: out += words.broken(HTMLText.escape(Self.literal(node))); return
            case .hide:
                // Elements around hidden text still open and close; the rest is dropped.
                if Self.isLeaf(node) || type == CMARK_NODE_FOOTNOTE_REFERENCE { return }
                if type == CMARK_NODE_IMAGE { skip(node, iter); return }
            case .show: break
            }
        }
        switch type {
        case CMARK_NODE_DOCUMENT: break
        case CMARK_NODE_PARAGRAPH: paragraph(node, entering)
        case CMARK_NODE_HEADING: heading(node, entering)
        case CMARK_NODE_BLOCK_QUOTE:
            guard entering else { break }
            if let alert = quote(node) {
                out += alert
                closers[node] = "</div>\n"
            } else {
                out += "<blockquote>\n"
                closers[node] = "</blockquote>\n"
            }
        case CMARK_NODE_LIST:
            guard entering else { break }
            if cmark_node_get_list_type(node) == CMARK_ORDERED_LIST {
                let start = cmark_node_get_list_start(node)
                out += start == 1 ? "<ol>\n" : "<ol start=\"\(start)\">\n"
                closers[node] = "</ol>\n"
            } else {
                out += "<ul>\n"
                closers[node] = "</ul>\n"
            }
        case CMARK_NODE_ITEM:
            if !entering { out += "</li>\n" } else if Self.kind(node) == "tasklist" {
                // A box of the system's, so VoiceOver says what it is; nobody can tick it.
                let done = cmark_gfm_extensions_get_tasklist_item_checked(node)
                out += "<li class=\"task\"><input type=\"checkbox\" disabled\(done ? " checked" : "")>"
            } else { out += "<li>" }
        case CMARK_NODE_CODE_BLOCK: block(node)
        case CMARK_NODE_HTML_BLOCK:
            let html = raw.feed(Self.literal(node))
            if !html.isEmpty { out += html + "\n" }
        case CMARK_NODE_THEMATIC_BREAK: out += "<hr>\n"
        case CMARK_NODE_FOOTNOTE_DEFINITION: note(node, entering)
        case CMARK_NODE_TEXT: out += words.broken(HTMLText.escape(Self.literal(node)))
        case CMARK_NODE_SOFTBREAK:
            out += "\n"
            words.end()
        case CMARK_NODE_LINEBREAK: out += "<br>\n"
        case CMARK_NODE_CODE: out += "<code>\(words.broken(HTMLText.escape(Self.literal(node))))</code>"
        case CMARK_NODE_HTML_INLINE: out += raw.feed(Self.literal(node))
        case CMARK_NODE_EMPH: out += entering ? "<em>" : "</em>"
        case CMARK_NODE_STRONG: out += entering ? "<strong>" : "</strong>"
        case CMARK_NODE_LINK:
            guard entering else { out += "</a>"; break }
            let to = Self.safe(Self.address(node)), title = Self.title(node)
            out += "<a" + (to.map { " href=\"\(HTMLText.escape($0))\"" } ?? "")
                + ((title.isEmpty ? to : title).map { " title=\"\(HTMLText.escape($0))\"" } ?? "") + ">"
        case CMARK_NODE_IMAGE:
            guard entering else { break }
            out += Self.image([("src", Self.address(node)), ("alt", plain(node, limit: 500)), ("title", Self.title(node))], picture)
            skip(node, iter)
        case CMARK_NODE_FOOTNOTE_REFERENCE:
            guard entering else { break }
            let n = number(cmark_node_parent_footnote_def(node).map(Self.literal) ?? Self.literal(node))
            references[n, default: 0] += 1
            out += "<sup><a href=\"#fn-\(n)\" id=\"fnref-\(n)-\(references[n]!)\">\(n)</a></sup>"
        default: table(node, entering)
        }
    }

    private func isContainer(_ type: cmark_node_type) -> Bool { type == CMARK_NODE_BLOCK_QUOTE || type == CMARK_NODE_LIST || type == CMARK_NODE_ITEM }

    private mutating func paragraph(_ node: CMNode, _ entering: Bool) {
        if bare.contains(node) { return }
        if isTight(node) { return }
        if entering { out += "<p>"; return }
        if let note = cmark_node_parent(node), cmark_node_get_type(note) == CMARK_NODE_FOOTNOTE_DEFINITION, cmark_node_next(node) == nil { out += back(note) }
        out += "</p>\n"
    }

    private func isTight(_ paragraph: CMNode) -> Bool {
        guard let item = cmark_node_parent(paragraph), cmark_node_get_type(item) == CMARK_NODE_ITEM, let list = cmark_node_parent(item) else { return false }
        return cmark_node_get_list_tight(list) != 0
    }

    private mutating func heading(_ node: CMNode, _ entering: Bool) {
        let level = max(1, min(6, Int(cmark_node_get_heading_level(node))))
        guard entering else { out += "</h\(level)>\n"; return }
        let slug = HTMLText.slug(plain(node)), before = anchors[slug, default: 0]
        anchors[slug] = before + 1
        out += "<h\(level) id=\"\(HTMLText.escape(before == 0 ? slug : "\(slug)-\(before)"))\">"
    }

    private mutating func block(_ node: CMNode) {
        let info = cmark_node_get_fence_info(node).map { String(cString: $0) } ?? ""
        // ```swift title="x", ```{python}
        let label = (info.split { $0 == " " || $0 == "," || $0 == "\t" }.first.map(String.init) ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "{}.")).lowercased()
        write(code: Self.literal(node), label: label)
    }

    private mutating func write(code text: String, label: String) {
        out += "<pre><code>\(code(text, label) ?? HTMLText.escape(text))</code></pre>\n"
    }

    mutating func write(_ front: FrontMatter) {
        guard let rows = front.rows else { write(code: front.source, label: front.label); return }
        if rows.isEmpty { return }
        out += "<table class=\"front\"><tbody>\n"
        for row in rows {
            out += "<tr><th scope=\"row\">\(HTMLText.escape(row.key))</th><td>\(HTMLText.escape(row.value).replacingOccurrences(of: "\n", with: "<br>"))</td></tr>\n"
        }
        out += "</tbody></table>\n"
    }

    // MARK: footnotes

    private mutating func number(_ label: String) -> Int {
        if let known = notes[label] { return known }
        notes[label] = notes.count + 1
        return notes.count
    }

    private mutating func note(_ node: CMNode, _ entering: Bool) {
        if entering {
            if !inNotes { inNotes = true; out += "<section class=\"notes\">\n<ol>\n" }
            out += "<li id=\"fn-\(number(Self.literal(node)))\">"
        } else {
            if !returned.contains(node) { out += back(node) }
            out += "</li>\n"
        }
    }

    private mutating func back(_ note: CMNode) -> String {
        returned.insert(note)
        return " <a href=\"#fnref-\(number(Self.literal(note)))-1\">\u{21A9}\u{FE0E}</a>"
    }

    // MARK: tables

    private mutating func table(_ node: CMNode, _ entering: Bool) {
        switch Self.kind(node) {
        case "table":
            guard entering else { out += "</tbody></table></div>\n"; break }
            let columns = Int(cmark_gfm_extensions_get_table_columns(node))
            alignments = cmark_gfm_extensions_get_table_alignments(node).map { a in (0 ..< columns).map { a[$0] } } ?? []
            out += "<div class=\"wide\"><table>\n"
        case "table_header":
            column = 0
            out += entering ? "<thead><tr>" : "</tr></thead>\n<tbody>\n"
        case "table_row":
            column = 0
            out += entering ? "<tr>" : "</tr>\n"
        case "table_cell":
            let tag = cmark_node_parent(node).map { Self.kind($0) == "table_header" } ?? false ? "th" : "td"
            guard entering else { out += "</\(tag)>"; break }
            let align = column < alignments.count ? alignments[column] : 0
            column += 1
            out += "<\(tag)" + (align == UInt8(ascii: "c") ? " align=\"center\"" : align == UInt8(ascii: "r") ? " align=\"right\"" : "") + ">"
        case "strikethrough": out += entering ? "<del>" : "</del>"
        default: break
        }
    }

    // MARK: alerts

    /// GitHub's five, by the word in the text, which is also the title a reader sees: the file's language, not the Mac's.
    private static let alerts = ["note": "Note", "tip": "Tip", "important": "Important", "warning": "Warning", "caution": "Caution"]

    /// `> [!NOTE]` alone on the first line of a quote.
    private mutating func quote(_ node: CMNode) -> String? {
        guard let paragraph = cmark_node_first_child(node), cmark_node_get_type(paragraph) == CMARK_NODE_PARAGRAPH,
              let first = cmark_node_first_child(paragraph), cmark_node_get_type(first) == CMARK_NODE_TEXT else { return nil }
        let mark = Self.literal(first).trimmingCharacters(in: .whitespaces)
        guard mark.utf8.count < 20, mark.hasPrefix("[!"), mark.hasSuffix("]") else { return nil }
        let kind = mark.dropFirst(2).dropLast().lowercased(), next = cmark_node_next(first)
        guard let title = Self.alerts[kind] else { return nil }
        if let next {
            guard cmark_node_get_type(next) == CMARK_NODE_SOFTBREAK || cmark_node_get_type(next) == CMARK_NODE_LINEBREAK else { return nil }
            skipped.insert(next)
        } else { bare.insert(paragraph) }
        skipped.insert(first)
        return "<div class=\"alert \(kind)\"><p class=\"title\">\(title)</p>\n"
    }

    // MARK: addresses

    /// A link's address, or nil for one that runs something. The card asks once more before it follows any.
    static func safe(_ address: String) -> String? {
        let trimmed = address.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || HTMLSanitizer.runs(trimmed) ? nil : trimmed
    }

    /// The picture, or its words (or its name) in a frame when there is none to show.
    private static func image(_ attributes: [(String, String)], _ picture: (String) -> String?) -> String {
        func value(_ name: String) -> String { attributes.first { $0.0 == name }?.1.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        let source = value("src"), alt = value("alt")
        var rest = ""
        for name in ["title", "width", "height", "align"] where !value(name).isEmpty { rest += " \(name)=\"\(HTMLText.escape(value(name)))\"" }
        if let shown = source.isEmpty ? nil : picture(source) {
            return "<img src=\"\(HTMLText.escape(shown))\" alt=\"\(HTMLText.escape(alt))\"\(rest)>"
        }
        let name = alt.isEmpty ? (source.hasPrefix("data:") ? "" : String(source.split(separator: "/").last ?? "")) : alt
        return name.isEmpty ? "" : "<span class=\"picture\" title=\"\(HTMLText.escape(String(source.prefix(500))))\">\(HTMLText.escape(String(name.prefix(120))))</span>"
    }

    // MARK: scopes

    /// Blocks whose end also ends the HTML the writer opened in them.
    private static func isScope(_ node: CMNode, _ type: cmark_node_type) -> Bool {
        switch type {
        case CMARK_NODE_PARAGRAPH, CMARK_NODE_HEADING, CMARK_NODE_BLOCK_QUOTE, CMARK_NODE_ITEM, CMARK_NODE_FOOTNOTE_DEFINITION: true
        default: isBlock(type) && kind(node) == "table_cell"
        }
    }

    private static func isBlock(_ type: cmark_node_type) -> Bool { type.rawValue & UInt32(CMARK_NODE_TYPE_MASK) == UInt32(CMARK_NODE_TYPE_BLOCK) }

    private mutating func begin(_ node: CMNode, _ type: cmark_node_type) {
        guard Self.isBlock(type) else { return }
        words.end()
        if type != CMARK_NODE_HTML_BLOCK { out += raw.closeParagraph() }
        if Self.isScope(node, type) {
            raw.openScope()
            tags = InlineTags(block: node)
        }
    }

    private mutating func end(_ node: CMNode, _ type: cmark_node_type) {
        guard Self.isScope(node, type) else { return }
        tags = nil
        out += raw.closeScope()
    }

    /// Leaves out what is inside a node; its end is not seen either.
    private mutating func skip(_ node: CMNode, _ iter: CMIter) {
        cmark_iter_reset(iter, node, CMARK_EVENT_EXIT)
        skipped.insert(node)
    }
}
