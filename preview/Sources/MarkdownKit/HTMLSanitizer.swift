import Foundation

/// The HTML a writer put into Markdown, read tag by tag and written again from an allow list. It comes from anywhere: tags
/// that are not on the list go (scripts with what is in them), every value is escaped anew, end tags without a start are
/// dropped and open tags are closed, so nothing gets out of the page around it. The page's own rules (no scripts, no
/// network, no styles but the card's) are the real guard; this one keeps the page readable and is the second.
struct HTMLSanitizer {
    /// What a README lays out with.
    static let allowed: Set<String> = [
        "a", "b", "i", "em", "strong", "kbd", "sub", "sup", "br", "mark", "u", "s", "del", "ins", "small",
        "abbr", "cite", "q", "var", "samp", "code", "wbr", "details", "summary", "hr", "dfn", "span",
        "table", "thead", "tbody", "tfoot", "tr", "th", "td", "caption", "colgroup", "col", "div", "p",
        "pre", "ul", "ol", "li", "h1", "h2", "h3", "h4", "h5", "h6", "blockquote", "dl", "dt", "dd",
    ]
    private static let attributes: Set<String> = ["href", "id", "name", "align", "valign", "colspan", "rowspan", "open", "title", "start"]
    /// Gone with what is in them.
    private static let hidden: Set<String> = [
        "script", "style", "iframe", "frame", "frameset", "object", "embed", "applet", "noembed", "noframes", "portal", "template",
        "xmp", "plaintext", "title", "textarea", "select",
    ]
    /// What is in them is no markup.
    static let rawText: Set<String> = ["script", "style", "textarea", "title", "xmp", "iframe", "noembed", "noframes", "plaintext"]
    private static let void: Set<String> = ["br", "col", "hr", "wbr"]

    /// Deeper than this nothing more is opened. WebKit stops at 512 too.
    private static let maxDepth = 256

    private let link: (String) -> String?
    private let image: ([(String, String)]) -> String
    /// Elements written and not closed yet, over all pieces.
    private var stack: [String] = []
    /// How deep the stack was when each scope began. No end tag reaches below the innermost.
    private var scopes: [Int] = []
    private var floor: Int { scopes.last ?? 0 }
    private var words = LongWords()

    init(link: @escaping (String) -> String?, image: @escaping ([(String, String)]) -> String) {
        self.link = link
        self.image = image
    }

    // MARK: scopes

    mutating func openScope() { scopes.append(stack.count) }

    /// Closes what was left open since the scope began.
    mutating func closeScope() -> String { scopes.popLast().map { close(downTo: $0) } ?? "" }

    mutating func closeAll() -> String {
        scopes.removeAll()
        return close(downTo: 0)
    }

    /// Ends a `<p>` left open, which the block about to come ends in HTML.
    mutating func closeParagraph() -> String { stack.count > floor && stack.last == "p" ? close(downTo: stack.count - 1) : "" }

    private mutating func close(downTo depth: Int) -> String {
        var out = ""
        while stack.count > depth {
            let name = stack.removeLast()
            out += "</\(name)>"
            if isBoxed(name) { out += "</div>" }
        }
        return out
    }

    /// An outermost table, which stands in a box that scrolls sideways: a wide one would take the whole page with it. (`own`:
    /// laid out as its writer has it, unlike the tables of Markdown.)
    private func isBoxed(_ name: String) -> Bool { name == "table" && !stack.contains("table") }

    // MARK: reading

    /// One piece; what it opens stays open for the next.
    mutating func feed(_ html: String) -> String {
        let b = Array(html.utf8), lastEnd = b.lastIndex(of: 62) ?? -1
        var out = "", text: [UInt8] = [], i = 0
        // Raw text tags whose end was looked for in vain, so that ten thousand of them are not ten thousand searches.
        var unclosed: Set<String> = []
        func flush() {
            guard !text.isEmpty else { return }
            // `&` stays: the writer's `&nbsp;` is one.
            var escaped: [UInt8] = []
            escaped.reserveCapacity(text.count + 16)
            for c in text { if c == 60 { escaped += "&lt;".utf8 } else if c == 62 { escaped += "&gt;".utf8 } else { escaped.append(c) } }
            out += words.broken(String(decoding: escaped, as: UTF8.self))
            text.removeAll(keepingCapacity: true)
        }
        while i < b.count {
            guard b[i] == 60 else { text.append(b[i]); i += 1; continue }
            if Bytes.has(b, i, "<!--") {
                flush()
                i = Bytes.find(b, from: i + 4, "-->").map { $0 + 3 } ?? b.count
                continue
            }
            if i + 1 < b.count, b[i + 1] == 33 || b[i + 1] == 63 {
                flush()
                i = Bytes.find(b, from: i + 2, ">").map { $0 + 1 } ?? b.count
                continue
            }
            let isEnd = i + 1 < b.count && b[i + 1] == 47, nameStart = i + (isEnd ? 2 : 1)
            guard nameStart < b.count, Bytes.isLetter(b[nameStart]), i < lastEnd else { text.append(b[i]); i += 1; continue }
            flush()
            var j = nameStart
            while j < b.count, Bytes.isName(b[j]) { j += 1 }
            let name = String(decoding: b[nameStart ..< j], as: UTF8.self).lowercased()
            let (attributes, isClosed) = Self.attributes(b, &j)
            let tag = b[i ..< j]
            i = j
            guard Self.rawText.contains(name), !isClosed else {
                out += isEnd ? endTag(name) : startTag(name, attributes, isClosed)
                continue
            }
            // `<style>` whose end is not here is a word about HTML: shown, and nothing after it is lost.
            guard !isEnd, !unclosed.contains(name), let close = Bytes.find(b, from: i, "</\(name)") else {
                if !isEnd { unclosed.insert(name) }
                text += tag
                continue
            }
            i = Bytes.find(b, from: close, ">").map { $0 + 1 } ?? b.count
        }
        flush()
        return out
    }

    private static func attributes(_ b: [UInt8], _ j: inout Int) -> ([(String, String)], isClosed: Bool) {
        var found: [(String, String)] = [], isClosed = false
        while j < b.count {
            while j < b.count, Bytes.isSpace(b[j]) { j += 1 }
            guard j < b.count else { break }
            if b[j] == 62 { j += 1; break }
            if b[j] == 47 { isClosed = true; j += 1; continue }
            let start = j
            while j < b.count, !Bytes.isSpace(b[j]), b[j] != 61, b[j] != 62, !(b[j] == 47 && j + 1 < b.count && b[j + 1] == 62) { j += 1 }
            let name = String(decoding: b[start ..< j], as: UTF8.self).lowercased()
            while j < b.count, Bytes.isSpace(b[j]) { j += 1 }
            var value = ""
            if j < b.count, b[j] == 61 {
                j += 1
                while j < b.count, Bytes.isSpace(b[j]) { j += 1 }
                if j < b.count, b[j] == 34 || b[j] == 39 {
                    let quote = b[j], from = j + 1
                    j = from
                    while j < b.count, b[j] != quote { j += 1 }
                    value = String(decoding: b[from ..< j], as: UTF8.self)
                    if j < b.count { j += 1 }
                } else {
                    let from = j
                    while j < b.count, !Bytes.isSpace(b[j]), b[j] != 62 { j += 1 }
                    value = String(decoding: b[from ..< j], as: UTF8.self)
                }
            }
            if !name.isEmpty, found.count < 64 { found.append((name, decoded(value))) }
            if start == j { j += 1 }
        }
        return (found, isClosed)
    }

    // MARK: writing

    private mutating func startTag(_ name: String, _ attributes: [(String, String)], _ isClosed: Bool) -> String {
        if name == "img" { return image(attributes) }
        guard Self.allowed.contains(name) else { return "" }
        let isVoid = Self.void.contains(name)
        if !isVoid, stack.count >= Self.maxDepth { return "" }
        if Self.tableParts.contains(name), !stack[floor...].contains("table") { return "" }
        var out = impliedEnds(before: name)
        // l10n-scan: off (HTML, not UI)
        if isBoxed(name), !isClosed { out += "<div class=\"wide own\">" }
        // l10n-scan: on
        out += "<\(name)"
        for (attribute, value) in attributes where Self.attributes.contains(attribute) {
            // A name on anything but a link could stand in for a part of the document in scripts, ours too.
            if attribute == "name", name != "a" { continue }
            if attribute == "href" {
                guard name == "a", let address = link(value) else { continue }
                out += " href=\"\(HTMLText.escape(address))\""
            } else { out += " \(attribute)=\"\(HTMLText.escape(value))\"" }
        }
        if isVoid { return out + ">" }
        // HTML knows no `<details/>`, but a writer means an empty one.
        if isClosed { return out + "></\(name)>" }
        stack.append(name)
        return out + ">"
    }

    private mutating func endTag(_ name: String) -> String { stack[floor...].lastIndex(of: name).map { close(downTo: $0) } ?? "" }

    private static let tableParts: Set<String> = ["thead", "tbody", "tfoot", "tr", "th", "td", "caption", "colgroup", "col"]
    private static let endsParagraph: Set<String> = [
        "p", "div", "table", "ul", "ol", "dl", "pre", "blockquote", "details", "hr", "h1", "h2", "h3", "h4", "h5", "h6",
    ]
    /// The innermost open elements a start tag ends, outermost last.
    private static let implied: [String: [Set<String>]] = {
        let cell: Set = ["td", "th"], group: Set = ["thead", "tbody", "tfoot", "caption", "colgroup"]
        return ["li": [["li"]], "dt": [["dt", "dd"]], "dd": [["dt", "dd"]], "td": [cell], "th": [cell],
                "tr": [cell, ["tr"], ["caption", "colgroup"]], "thead": [cell, ["tr"], group], "tbody": [cell, ["tr"], group], "tfoot": [cell, ["tr"], group]]
    }()

    /// `<li>`, `<td>` and `<p>` written by hand often have no end tag.
    private mutating func impliedEnds(before name: String) -> String {
        let groups = Self.implied[name]
        var out = groups != nil || Self.endsParagraph.contains(name) ? closeParagraph() : ""
        for group in groups ?? [] where stack.count > floor && group.contains(stack[stack.count - 1]) { out += close(downTo: stack.count - 1) }
        return out
    }

    // MARK: words

    /// The name of the one tag in `html` (`<style>`, `</Title >`).
    static func tag(_ html: String) -> (name: String, isEnd: Bool)? {
        let b = Array(html.utf8.prefix(64)), isEnd = b.count > 1 && b[1] == 47, start = isEnd ? 2 : 1
        guard b.first == 60, start < b.count, Bytes.isLetter(b[start]) else { return nil }
        return (String(decoding: b[start...].prefix(while: Bytes.isName), as: UTF8.self).lowercased(), isEnd)
    }

    /// An address that is a script or a page of its own.
    static func runs(_ address: String) -> Bool {
        let plain = String(String.UnicodeScalarView(address.unicodeScalars.lazy.filter { $0.value > 32 && $0.value != 0x7F }.prefix(20))).lowercased()
        return ["javascript:", "vbscript:", "data:"].contains { plain.hasPrefix($0) }
    }

    // l10n-scan: off (character references, not UI)
    private static let entities = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{A0}", "colon": ":", "tab": "\t", "newline": "\n", "sol": "/"]
    // l10n-scan: on

    /// Character references in an attribute, before it is looked at: `java&#115;cript:` is `javascript:`.
    private static func decoded(_ s: String) -> String {
        guard s.utf8.contains(38) else { return s }
        var out = "", rest = s[...]
        while let and = rest.firstIndex(of: "&") {
            out += rest[..<and]
            rest = rest[rest.index(after: and)...]
            let name = rest.prefix(32).prefix { $0 != ";" && $0 != "&" && !$0.isWhitespace }
            let scalar = name.hasPrefix("#x") || name.hasPrefix("#X") ? UInt32(name.dropFirst(2), radix: 16) : name.hasPrefix("#") ? UInt32(name.dropFirst()) : nil
            guard let value = scalar.flatMap({ $0 == 0 ? nil : Unicode.Scalar($0) }).map({ String($0) }) ?? entities[name.lowercased()] else { out += "&"; continue }
            out += value
            rest = rest[name.endIndex...]
            if rest.first == ";" { rest = rest.dropFirst() }
        }
        return out + rest
    }
}

/// Small questions about bytes; letters without regard to their case.
enum Bytes {
    static func isLetter(_ c: UInt8) -> Bool { (65 ... 90).contains(c) || (97 ... 122).contains(c) }
    static func isName(_ c: UInt8) -> Bool { isLetter(c) || (48 ... 57).contains(c) || c == 45 || c == 58 || c == 95 }
    static func isSpace(_ c: UInt8) -> Bool { c == 32 || (9 ... 13).contains(c) }
    private static func lower(_ c: UInt8) -> UInt8 { (65 ... 90).contains(c) ? c + 32 : c }

    /// `s` is in small letters.
    static func has(_ b: [UInt8], _ i: Int, _ s: String) -> Bool {
        guard i + s.utf8.count <= b.count else { return false }
        var k = i
        for c in s.utf8 { if lower(b[k]) != c { return false }; k += 1 }
        return true
    }

    static func find(_ b: [UInt8], from: Int, _ s: String) -> Int? {
        guard let first = s.utf8.first else { return nil }
        var i = from
        while i < b.count {
            if lower(b[i]) == first, has(b, i, s) { return i }
            i += 1
        }
        return nil
    }
}
