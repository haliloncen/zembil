/// `http://…` and `https://…` in a row of text. Anything else that looks like an address is left alone.
public enum WebAddress {
    // l10n-scan: off (characters that end an address, not UI)
    private static let stop: Set<Character> = [" ", "\t", "\u{A0}", "\"", "'", "`", "<", ">", "“", "”", "‘", "’", "«", "»", "│", "┃", "|", "{", "}", "\\", "^"]
    // l10n-scan: on
    private static let trailing: Set<Character> = [".", ",", ";", ":", "!", "?", "…", "*", "_"]

    public static func find(in row: String, at index: Int) -> (address: String, range: Range<Int>)? {
        all(in: row).first { $0.range.contains(index) }
    }

    public static func all(in row: String) -> [(address: String, range: Range<Int>)] {
        let text = Array(row)
        var found: [(String, Range<Int>)] = [], at = 0
        while at < text.count {
            let head = ["https://", "http://"].first { text[at...].starts(with: Array($0)) }
            guard let head, at == 0 || !(text[at - 1].isLetter || text[at - 1].isNumber) else { at += 1; continue }
            var end = at + head.count
            while end < text.count, !stop.contains(text[end]) { end += 1 }
            // "(https://x.y/a)." ends before ")", "https://x.y/a_(b)" after it.
            while end > at + head.count {
                let last = text[end - 1]
                if trailing.contains(last) { end -= 1; continue }
                if last == ")" || last == "]" {
                    let open: Character = last == ")" ? "(" : "["
                    let body = text[at ..< end]
                    if body.count(where: { $0 == last }) > body.count(where: { $0 == open }) { end -= 1; continue }
                }
                break
            }
            if end > at + head.count { found.append((String(text[at ..< end]), at ..< end)) }
            at = max(end, at + 1)
        }
        return found
    }
}
