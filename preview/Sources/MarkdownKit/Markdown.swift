import cmark_gfm
import cmark_gfm_extensions
import Foundation

/// Markdown to HTML as GitHub reads it: tables, task lists, strikethrough, bare addresses, footnotes, alerts; front matter
/// as a small table; raw HTML through an allow list. The text comes from anywhere: what goes out holds no script, no style
/// and no address of a picture that `picture` did not give.
///
/// Taken from Dikiz's MarkdownCore (github.com/haliloncen/dikiz, Apache-2.0) without its mathematics, diagrams, wiki links
/// and dialects: those stay code or text here.
public enum Markdown {
    /// The body of a page, without `<html>`.
    /// - picture: what an `<img>` gets as its address for the one in the text; nil shows the picture's words instead.
    /// - code: the HTML of a code block's text, coloured, for its label (`swift`, `sh`, empty); nil leaves it plain.
    public static func html(_ text: String, picture: @escaping (String) -> String?, code: @escaping (_ code: String, _ label: String) -> String?) -> String {
        let (front, body) = FrontMatter.split(HTMLText.normal(text))
        guard let document = CMarkDocument(SourcePass.prepare(body)) else { return "" }
        var walker = Walker(picture: picture, code: code)
        if let front { walker.write(front) }
        withExtendedLifetime(document) { walker.walk(document.root) }
        return walker.out
    }

    /// Text for HTML, between tags and in an attribute's quotes.
    public static func escape(_ text: String) -> String { HTMLText.escape(text) }
}

/// Owns what cmark made of a text.
final class CMarkDocument {
    private static let registered: Void = cmark_gfm_core_extensions_ensure_registered()
    private let parser: UnsafeMutablePointer<cmark_parser>
    let root: CMNode

    init?(_ text: String) {
        _ = Self.registered
        guard let parser = cmark_parser_new(CMARK_OPT_DEFAULT | CMARK_OPT_FOOTNOTES | CMARK_OPT_VALIDATE_UTF8) else { return nil }
        for name in ["table", "strikethrough", "autolink", "tasklist"] {
            if let found = cmark_find_syntax_extension(name) { cmark_parser_attach_syntax_extension(parser, found) }
        }
        var text = text
        text.withUTF8 { bytes in
            bytes.withMemoryRebound(to: CChar.self) { cmark_parser_feed(parser, $0.baseAddress, $0.count) }
        }
        guard let root = cmark_parser_finish(parser) else { cmark_parser_free(parser); return nil }
        cmark_consolidate_text_nodes(root)
        self.parser = parser
        self.root = root
    }

    deinit {
        cmark_node_free(root)
        cmark_parser_free(parser)
    }
}

enum HTMLText {
    /// Line ends as `\n`, without a byte order mark and without the zero byte.
    static func normal(_ text: String) -> String {
        var t = text
        // Asked of the bytes: `\r\n` is one Character, so `contains("\r")` misses it.
        if t.utf8.contains(13) { t = t.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n") }
        if t.utf8.contains(0) { t = t.replacingOccurrences(of: "\u{0}", with: "\u{FFFD}") }
        if t.unicodeScalars.first == "\u{FEFF}" { t.unicodeScalars.removeFirst() }
        return t
    }

    static func escape(_ text: some StringProtocol) -> String {
        guard text.utf8.contains(where: { $0 == 38 || $0 == 60 || $0 == 62 || $0 == 34 || $0 == 39 }) else { return String(text) }
        var out: [UInt8] = []
        out.reserveCapacity(text.utf8.count + 32)
        for b in text.utf8 {
            switch b {
            case 38: out += "&amp;".utf8
            case 60: out += "&lt;".utf8
            case 62: out += "&gt;".utf8
            case 34: out += "&quot;".utf8
            case 39: out += "&#39;".utf8
            default: out.append(b)
            }
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// A heading's anchor as GitHub makes it, so that a file's own table of contents leads there: small letters, spaces to
    /// dashes, everything but letters, digits, `-` and `_` gone.
    static func slug(_ text: String) -> String {
        var out = ""
        for c in text.lowercased().prefix(200) {
            if c == " " { out.append("-") } else if c.isLetter || c.isNumber || c == "-" || c == "_" { out.append(c) }
        }
        return out.isEmpty ? "section" : out
    }
}

/// Places to break in a word longer than any line: WebKit looks through all that is left of a word for each line of it, and
/// two megabytes without a space took it 108 s. Text that is copied has nothing of it.
struct LongWords {
    private static let longest = 1000
    /// How much of the word at work was written before: tags do not end it.
    private var run = 0

    mutating func end() { run = 0 }

    mutating func broken(_ html: String) -> String {
        if html.utf8.count + run <= Self.longest {
            var tail = 0
            for b in html.utf8.reversed() { if Bytes.isSpace(b) { run = tail; return html }; tail += 1 }
            run += tail
            return html
        }
        var out: [UInt8] = [], entity = 0
        out.reserveCapacity(html.utf8.count + html.utf8.count / 200)
        for b in html.utf8 {
            run = Bytes.isSpace(b) ? 0 : run + 1
            // Not inside a letter, nor inside `&amp;`.
            if run > Self.longest, b & 0xC0 != 0x80, entity == 0 { out += "<wbr>".utf8; run = 1 }
            entity = b == 38 ? 32 : b == 59 ? 0 : max(0, entity - 1)
            out.append(b)
        }
        return String(decoding: out, as: UTF8.self)
    }
}
