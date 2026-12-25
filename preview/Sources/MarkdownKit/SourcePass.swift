import cmark_gfm
import Foundation

/// Inline tags that are words of the sentence and no markup.
///
/// - `<style>`, `<script>`, `<title>` swallow everything up to their end tag in HTML; in notes they are mostly a mention
///   ("use the <style> tag"). GitHub shows them as text. So does the card, unless the end tag follows in the same block:
///   then the element goes with what is in it.
/// - `<slug>`, `<T>`, `<button>`: a tag that would be dropped anyway, without attributes and without an end tag, is a
///   placeholder. Dropping it would change the sentence without a word.
struct InlineTags {
    enum Action { case show, hide, literal }

    private let block: CMNode
    /// Start tags whose end tag comes later in the block; nil until the first is asked about.
    private var paired: Set<CMNode>?
    private var hidingUntil: String?

    init(block: CMNode) { self.block = block }

    /// `<details>` needs its end tag here, or it would fold the rest of the line away.
    private static func isMarkup(_ name: String) -> Bool { name != "details" && HTMLSanitizer.allowed.contains(name) }

    /// Asked once for each inline node, in the order of the document.
    mutating func action(for node: CMNode) -> Action {
        guard cmark_node_get_type(node) == CMARK_NODE_HTML_INLINE else { return hidingUntil == nil ? .show : .hide }
        let literal = Walker.literal(node)
        guard let tag = HTMLSanitizer.tag(literal), !Self.isMarkup(tag.name) else { return hidingUntil == nil ? .show : .hide }
        if let name = hidingUntil {
            if tag.isEnd, tag.name == name { hidingUntil = nil }
            return .hide
        }
        let isRaw = HTMLSanitizer.rawText.contains(tag.name)
        if tag.isEnd { return isRaw ? .literal : .show }
        if !isRaw, literal.contains("=") || literal.hasSuffix("/>") { return .show }
        let pairs = paired ?? Self.pairs(in: block)
        paired = pairs
        guard pairs.contains(node) else { return .literal }
        if isRaw { hidingUntil = tag.name; return .hide }
        return .show
    }

    private static func pairs(in block: CMNode) -> Set<CMNode> {
        guard let iter = cmark_iter_new(block) else { return [] }
        defer { cmark_iter_free(iter) }
        var tags: [(node: CMNode, name: String, isEnd: Bool)] = []
        while cmark_iter_next(iter) != CMARK_EVENT_DONE {
            guard cmark_iter_get_event_type(iter) == CMARK_EVENT_ENTER, let n = cmark_iter_get_node(iter),
                  cmark_node_get_type(n) == CMARK_NODE_HTML_INLINE, let tag = HTMLSanitizer.tag(Walker.literal(n)), !isMarkup(tag.name) else { continue }
            tags.append((n, tag.name, tag.isEnd))
        }
        var found: Set<CMNode> = [], ends: Set<String> = []
        for tag in tags.reversed() {
            if tag.isEnd { ends.insert(tag.name) } else if ends.contains(tag.name) { found.insert(tag.node) }
        }
        return found
    }
}

/// Follows fenced code while a document is read line by line.
struct FenceTracker {
    private var open: (mark: UInt8, count: Int)?

    /// The line, without its end, belongs to fenced code; the fences too.
    mutating func isCode(_ line: ArraySlice<UInt8>) -> Bool {
        // Past the indentation, a quote's marks and one bullet.
        var i = line.startIndex
        while i < line.endIndex, line[i] == 32 || line[i] == 9 || line[i] == 62 { i += 1 }
        if i + 1 < line.endIndex, line[i] == 45 || line[i] == 42 || line[i] == 43, line[i + 1] == 32 {
            i += 2
            while i < line.endIndex, line[i] == 32 { i += 1 }
        }
        var j = i
        while j < line.endIndex, line[j] == 96 || line[j] == 126, line[j] == line[i] { j += 1 }
        if let fence = open {
            if j - i >= fence.count, line[i] == fence.mark, line[j...].allSatisfy(Bytes.isSpace) { open = nil }
            return true
        }
        guard j - i >= 3 else { return false }
        open = (line[i], j - i)
        return true
    }
}

/// What is put right in the text before cmark reads it.
enum SourcePass {
    /// - A line that begins with `<style>`, `<script>`, `<pre>`, `<textarea>` or `<!--` starts an HTML block that runs to
    ///   the end of the document when its own end is missing. Such a line is a sentence about HTML: its `<` becomes `&lt;`.
    /// - A formula between two lines of `$$` becomes a block of code. Read as Markdown it would lose its `\\` and `_`.
    static func prepare(_ text: String) -> String {
        guard isNeeded(text) else { return text }
        let b = Array(text.utf8)
        // -1: there is none.
        lazy var lastRaw = last(["</script>", "</style>", "</textarea>", "</pre>"], b)
        lazy var lastComment = last(["-->"], b)
        var changes: [(at: Range<Int>, with: String)] = [], fence = FenceTracker(), start = 0
        while start < b.count {
            let from = start, end = b[from...].firstIndex(of: 10) ?? b.count, line = b[from ..< end]
            start = end + 1
            guard !fence.isCode(line), let i = line.firstIndex(where: { $0 != 32 }), i - from < 4 else { continue }
            if isFormula(line[i...]) {
                guard let close = closing(b, from: start) else { continue }
                changes += [(i ..< end, "~~~~~~~~ math"), (close, "~~~~~~~~")]
                start = close.upperBound + 1
            } else if b[i] == 60, Bytes.has(b, i, "<!--") ? lastComment < i : startsRaw(b, i, end) && lastRaw < i {
                changes.append((i ..< i + 1, "&lt;"))
            }
        }
        if changes.isEmpty { return text }
        var out: [UInt8] = [], copied = 0
        out.reserveCapacity(b.count + changes.count * 16)
        for change in changes {
            out += b[copied ..< change.at.lowerBound]
            out += change.with.utf8
            copied = change.at.upperBound
        }
        return String(decoding: out + b[copied...], as: UTF8.self)
    }

    /// Hardly a document has one: no line of it is looked at then.
    private static func isNeeded(_ text: String) -> Bool {
        var before: UInt8 = 10
        for c in text.utf8 {
            // At the head of a line: `<!`, `<p`, `<s`, `<t`, or `$$`.
            if before == 60, c == 33 || c | 32 == 112 || c | 32 == 115 || c | 32 == 116 { return true }
            if before == 36, c == 36 { return true }
            before = c
        }
        return false
    }

    /// A line of `$$` and nothing else.
    private static func isFormula(_ line: ArraySlice<UInt8>) -> Bool {
        line.count >= 2 && line.prefix(2).allSatisfy { $0 == 36 } && line.dropFirst(2).allSatisfy(Bytes.isSpace)
    }

    /// The end of a formula, not far below: two lone `$$` at the two ends of a document are none.
    private static func closing(_ b: [UInt8], from: Int) -> Range<Int>? {
        var start = from
        for _ in 0 ..< 200 where start < b.count {
            let end = b[start...].firstIndex(of: 10) ?? b.count
            if let i = b[start ..< end].firstIndex(where: { !Bytes.isSpace($0) }), isFormula(b[i ..< end]) { return i ..< end }
            start = end + 1
        }
        return nil
    }

    private static func startsRaw(_ b: [UInt8], _ i: Int, _ end: Int) -> Bool {
        ["script", "style", "textarea", "pre"].contains { name in
            let after = i + 1 + name.utf8.count
            return Bytes.has(b, i + 1, name) && (after >= end || b[after] == 62 || Bytes.isSpace(b[after]))
        }
    }

    private static func last(_ words: [String], _ b: [UInt8]) -> Int {
        b.indices.last { i in (b[i] == 60 || b[i] == 45) && words.contains { Bytes.has(b, i, $0) } } ?? -1
    }
}
