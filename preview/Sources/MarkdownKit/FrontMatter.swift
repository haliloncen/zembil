import Foundation

/// The block between two lines of `---` (YAML) or `+++` (TOML) at the head of a file. `key: value`, lists of plain values
/// and folded text become rows; anything richer is shown as it is written, so nothing is lost or guessed.
struct FrontMatter {
    let label: String
    let source: String
    /// Nil: not only keys and plain values.
    let rows: [(key: String, value: String)]?

    /// Longer than this it is no front matter: a rule at the head of a text and another one far below.
    private static let limit = 64 << 10

    static func split(_ text: String) -> (FrontMatter?, String) {
        guard text.hasPrefix("---") || text.hasPrefix("+++") else { return (nil, text) }
        let b = Array(text.utf8.prefix(limit)), mark = b[0]
        var start = 0, content = 0
        while start < b.count {
            let end = b[start...].firstIndex(of: 10) ?? b.count
            // A line the limit cut in two.
            if end == b.count, b.count == limit { break }
            let isFence = b[start ..< end].count >= 3 && b[start ..< end].prefix(3).allSatisfy { $0 == mark } && b[start ..< end].dropFirst(3).allSatisfy(Bytes.isSpace)
            if start == 0 {
                guard isFence else { break }
                content = end + 1
            } else if isFence {
                let source = String(decoding: b[min(content, start) ..< start], as: UTF8.self), isYAML = mark == 45
                let rows = isYAML ? yaml(source) : nil
                // Two rules with a paragraph between them.
                if rows == nil, !source.contains(isYAML ? ":" : "=") { break }
                return (FrontMatter(label: isYAML ? "yaml" : "toml", source: source, rows: rows), String(decoding: text.utf8.dropFirst(end + 1), as: UTF8.self))
            }
            start = end + 1
        }
        return (nil, text)
    }

    private static func yaml(_ source: String) -> [(key: String, value: String)]? {
        var rows: [(key: String, value: String)] = []
        var lines = source.split(separator: "\n", omittingEmptySubsequences: false)[...]
        while let line = lines.popFirst() {
            if line.allSatisfy(\.isWhitespace) || line.hasPrefix("#") { continue }
            guard let first = line.first, first.isLetter || first.isNumber || first == "_" || first == "\"" || first == "'",
                  let colon = line.firstIndex(of: ":"), line.distance(from: line.startIndex, to: colon) <= 80 else { return nil }
            let after = line[line.index(after: colon)...]
            guard after.isEmpty || after.first == " " || after.first == "\t" else { return nil }
            // What belongs to the key: indented lines, and list items also at the margin.
            var more: [String] = []
            while let next = lines.first, next.allSatisfy(\.isWhitespace) || next.first == " " || next.first == "\t" || next.hasPrefix("- ") {
                more.append(next.trimmingCharacters(in: .whitespaces))
                lines.removeFirst()
            }
            guard let value = value(after.trimmingCharacters(in: .whitespaces), more) else { return nil }
            rows.append((line[..<colon].trimmingCharacters(in: CharacterSet(charactersIn: " \"'")), value))
        }
        return rows
    }

    private static func value(_ text: String, _ more: [String]) -> String? {
        let filled = more.filter { !$0.isEmpty }
        switch text.first {
        case "|", ">":
            guard text.count <= 2 else { return nil }
            return text.first == "|" ? more.joined(separator: "\n").trimmingCharacters(in: .newlines) : filled.joined(separator: " ")
        case nil:
            guard filled.first?.hasPrefix("- ") == true else { return filled.isEmpty ? "" : filled.contains { $0.contains(":") } ? nil : filled.joined(separator: " ") }
            let items = filled.map { $0.hasPrefix("- ") ? item($0.dropFirst(2)) : nil }
            return items.contains(nil) ? nil : items.compactMap(\.self).joined(separator: ", ")
        case "[":
            let inner = text.dropFirst().dropLast()
            guard text.hasSuffix("]"), filled.isEmpty, !inner.contains(where: { "[]{}".contains($0) }) else { return nil }
            // A comma inside quotes leaves half a word on each side: not plain, shown as written.
            let items = inner.split(separator: ",").map { item($0) }
            return items.contains(nil) ? nil : items.compactMap(\.self).joined(separator: ", ")
        case "{", "&", "*", "!", "%", "@", "`": return nil
        default:
            return unquoted(([text] + filled).joined(separator: " "))
        }
    }

    /// One plain value of a list; nil for a list or a map in it.
    private static func item(_ text: some StringProtocol) -> String? {
        let t = text.trimmingCharacters(in: .whitespaces)
        if t.first == "\"" || t.first == "'" { return unquoted(t) }
        return t.isEmpty || t.contains(": ") || t.hasSuffix(":") || t.hasPrefix("- ") || "[{&*!|>".contains(t.first!) ? nil : t
    }

    /// Without its quotes; nil when they do not close.
    private static func unquoted(_ text: String) -> String? {
        guard let quote = text.first, quote == "\"" || quote == "'" else { return text }
        guard text.count >= 2, text.last == quote else { return nil }
        let inner = text.dropFirst().dropLast()
        return quote == "'" ? inner.replacingOccurrences(of: "''", with: "'")
            : inner.replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\\"", with: "\"").replacingOccurrences(of: "\\\\", with: "\\")
    }
}
