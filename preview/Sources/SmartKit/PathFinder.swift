// Finds paths that really exist in rows of terminal text. Pure: text and a file check in, spans out.
//
// The file system is the judge. A regular expression says "looks like a path", so it underlines what is not there and
// misses what has spaces; here every reading of the text around the point is tried and only an existing file counts.
import Foundation

public struct TextSpan: Equatable, Sendable {
    public var row: Int
    public var characters: Range<Int> // offsets in the row's text, not cells
    public init(row: Int, characters: Range<Int>) { self.row = row; self.characters = characters }
}

public struct FoundPath: Equatable, Sendable {
    public var path: String // absolute
    public var isFolder: Bool
    public var line: Int?
    public var column: Int?
    public var spans: [TextSpan]
}

public struct PathFinder: Sendable {
    public enum Kind: Sendable { case file, folder }

    /// Tried in this order: the program's own folder, then the shell's.
    public var folders: [String]
    public var home: String
    public var kind: @Sendable (String) -> Kind?
    /// A path may contain this many spaces on each side of the pointed word.
    public var spaces = 6
    /// Only `/…` and `~/…`: inside tmux the folder of the pane is not known.
    public var absoluteOnly = false
    public private(set) var checks = 0
    private var tried: Set<String> = []

    public init(folders: [String], home: String = NSHomeDirectory(), kind: @escaping @Sendable (String) -> Kind? = PathFinder.onDisk) {
        self.folders = folders
        self.home = home
        self.kind = kind
    }

    @Sendable public static func onDisk(_ path: String) -> Kind? {
        var info = stat()
        guard stat(path, &info) == 0 else { return nil }
        switch info.st_mode & S_IFMT {
        case S_IFDIR: return .folder
        case S_IFREG: return .file
        default: return nil // sockets, devices: nothing to preview
        }
    }

    // MARK: - Characters

    private static let quotes: Set<Character> = ["\"", "'", "`", "“", "”", "‘", "’", "«", "»"]
    private static func isBox(_ c: Character) -> Bool {
        guard let v = c.unicodeScalars.first?.value else { return false }
        return (0x2500 ... 0x259F).contains(v) || c == "⎿" || c == "|"
    }
    private static func isBreak(_ c: Character) -> Bool { c == " " || c == "\t" || c == "\u{A0}" || isBox(c) || quotes.contains(c) }

    // MARK: - One point

    /// The path under a character, or nil. `rows` are visible rows, top to bottom, as the terminal shows them.
    public mutating func path(at row: Int, character: Int, in rows: [String]) -> FoundPath? {
        guard rows.indices.contains(row) else { return nil }
        let text = Array(rows[row])
        guard text.indices.contains(character), !Self.isBreak(text[character]) || text[character] == " " else { return nil }
        tried = []
        let alone = find(in: Line(rows: [(row, text)]), at: character, spaces: spaces)
        guard text[character] != " " else { return alone }
        // The program or the terminal may have broken the path: at the end of the row, at a box, or at the edge of one column of a
        // screen with a pane beside it. A longer path that exists beats the piece in this row ("/w/src" + "/a.swift").
        for line in joined(row, character, rows) {
            guard let at = line.index(row: row, character: character) else { continue }
            if let found = find(in: line, at: at, spaces: 2), found.spans.count > 1 { return found }
        }
        return alone
    }

    /// Every path on the screen, top to bottom, for hint labels. Plain words count only with an extension.
    public mutating func paths(in rows: [String]) -> [FoundPath] {
        var found: [FoundPath] = []
        for (row, string) in rows.enumerated() {
            let text = Array(string)
            var at = 0
            while at < text.count {
                guard !Self.isBreak(text[at]) else { at += 1; continue }
                var end = at
                while end < text.count, !Self.isBreak(text[end]) { end += 1 }
                defer { at = end }
                let word = text[at ..< end]
                guard word.contains("/") || Self.hasExtension(word),
                      !found.contains(where: { $0.spans.contains { $0.row == row && $0.characters.contains(at + word.count / 2) } }),
                      let hit = path(at: row, character: at + word.count / 2, in: rows)
                else { continue }
                found.append(hit)
            }
        }
        return found
    }

    private static func hasExtension(_ word: ArraySlice<Character>) -> Bool {
        guard let dot = word.lastIndex(of: "."), dot > word.startIndex else { return false }
        let rest = word[(dot + 1)...].prefix { $0.isLetter || $0.isNumber }
        return (1 ... 8).contains(rest.count) && rest.contains { $0.isLetter }
    }

    // MARK: - Lines

    /// Characters of one or more rows put in a line, each with the place it came from.
    private struct Line {
        var text: [Character] = []
        var places: [(row: Int, character: Int)] = []
        init(rows: [(Int, [Character])]) { for (row, characters) in rows { append(row, characters, from: 0) } }
        mutating func append(_ row: Int, _ characters: [Character], from: Int) {
            for (i, c) in characters.enumerated().dropFirst(from) { text.append(c); places.append((row, i)) }
        }
        var rows: Int { (places.last?.row ?? 0) - (places.first?.row ?? 0) }
        func index(row: Int, character: Int) -> Int? { places.firstIndex { $0.row == row && $0.character == character } }
        func spans(_ range: Range<Int>) -> [TextSpan] {
            var spans: [TextSpan] = []
            for place in places[range] {
                if spans.last?.row == place.row { spans[spans.count - 1].characters = spans[spans.count - 1].characters.lowerBound ..< place.character + 1 }
                else { spans.append(TextSpan(row: place.row, characters: place.character ..< place.character + 1)) }
            }
            return spans
        }
    }

    /// This row's text glued to up to two rows above and below, without indentation and box lines between them. Where a column ends is
    /// not known, so the likely edges are tried; the file check decides which one is meant.
    private func joined(_ row: Int, _ at: Int, _ rows: [String]) -> [Line] {
        let near = Dictionary(uniqueKeysWithValues: (max(0, row - 2) ... min(rows.count - 1, row + 2)).map { ($0, Array(rows[$0])) })
        let text = near[row]!
        var start = at, end = at
        while start > 0, !Self.isBreak(text[start - 1]) { start -= 1 }
        while end < text.count, !Self.isBreak(text[end]) { end += 1 }
        // Left edges: the row's first text, and the start of the column the word is in (after a box line or a gap).
        var column = start
        while column > 0, !Self.isBox(text[column - 1]), !(text[column - 1] == " " && (column < 2 || text[column - 2] == " ")) { column -= 1 }
        let lefts = column == 0 ? [0] : [0, column]
        // Right edges: the end of the row, the end of this word, and for the last piece of a path the ends of the pieces above it.
        var rights = [Int.max, end]
        if let above = near[row - 1] {
            var k = 0
            while k < above.count {
                guard !Self.isBreak(above[k]) else { k += 1; continue }
                var e = k
                while e < above.count, !Self.isBreak(above[e]) { e += 1 }
                if above[k ..< e].contains("/"), !rights.contains(e) { rights.append(e) }
                k = e
            }
        }
        var lines: [Line] = [], seen: Set<[Int]> = []
        for left in lefts {
            for right in rights where right >= end {
                func body(_ r: Int) -> (Int, [Character], Int)? {
                    guard var text = near[r] else { return nil }
                    if text.count > right { text.removeLast(text.count - right) }
                    while let last = text.last, last == " " || Self.isBox(last) { text.removeLast() }
                    guard text.count > left, let start = text[left...].firstIndex(where: { $0 != " " && !Self.isBox($0) }) else { return nil }
                    return (r, text, start)
                }
                guard let middle = body(row) else { continue }
                let last = middle.1.count == end, first = middle.2 == start
                guard last || first else { continue }
                var up: [(Int, [Character], Int)] = [], down: [(Int, [Character], Int)] = []
                for r in [row - 1, row - 2] where first { guard let b = body(r) else { break }; up.insert(b, at: 0) }
                for r in [row + 1, row + 2] where last { guard let b = body(r) else { break }; down.append(b) }
                for u in stride(from: up.count, through: 0, by: -1) {
                    for d in stride(from: down.count, through: 0, by: -1) where u + d > 0 {
                        let parts = up.suffix(u) + [middle] + down.prefix(d)
                        guard seen.insert(parts.flatMap { [$0.0, $0.1.count, $0.2] }).inserted else { continue }
                        var line = Line(rows: [])
                        for part in parts { line.append(part.0, part.1, from: part.2) }
                        lines.append(line)
                    }
                }
            }
        }
        return lines.sorted { $0.rows > $1.rows }
    }

    // MARK: - Readings

    private mutating func find(in line: Line, at: Int, spaces: Int) -> FoundPath? {
        let text = line.text
        // 1. Between quotes, spaces and all.
        if let open = text[..<at].lastIndex(where: Self.quotes.contains), let close = text[at...].firstIndex(where: Self.quotes.contains), close - open > 1,
           let hit = read(line, open + 1 ..< close, at) { return hit }
        // 2. Words around the point, longest reading first.
        var starts: [Int] = [], ends: [Int] = []
        var i = at
        while i > 0, !Self.isBreak(text[i - 1]) { i -= 1 }
        starts.append(i)
        var j = at
        while j < text.count, !Self.isBreak(text[j]) { j += 1 }
        ends.append(j)
        for _ in 0 ..< spaces {
            guard let s = starts.last, s >= 2, text[s - 1] == " ", !Self.isBreak(text[s - 2]) || text[s - 2] == "\\" else { break }
            var k = s - 1
            while k > 0, !Self.isBreak(text[k - 1]) { k -= 1 }
            starts.append(k)
        }
        for _ in 0 ..< spaces {
            guard let e = ends.last, e + 1 < text.count, text[e] == " ", !Self.isBreak(text[e + 1]) else { break }
            var k = e + 1
            while k < text.count, !Self.isBreak(text[k]) { k += 1 }
            ends.append(k)
        }
        let readings = starts.flatMap { s in ends.map { s ..< $0 } }.sorted { $0.count > $1.count }
        for range in readings { if let hit = read(line, range, at) { return hit } }
        return nil
    }

    private static let opening: Set<Character> = ["(", "[", "{", "<", "@", "="]
    private static let closing: Set<Character> = [")", "]", "}", ">", ".", ",", ";", ":", "!", "?", "…", "*", "_"]
    /// Markdown emphasis around a word: `**path**`, `_path_`.
    private static let emphasis: Set<Character> = ["*", "_"]

    /// Tries one stretch of text as a path: as it is, without brackets and punctuation, without `:12:3`, after `=` or `(`.
    private mutating func read(_ line: Line, _ range: Range<Int>, _ at: Int) -> FoundPath? {
        var tried = Set<Range<Int>>()
        var low = [range.lowerBound]
        var edge = range.lowerBound
        while edge < at, Self.emphasis.contains(line.text[edge]) { edge += 1 }
        if edge > range.lowerBound { low.append(edge) }
        for k in range.lowerBound ..< min(at + 1, range.upperBound) where Self.opening.contains(line.text[k]) { low.append(k + 1) }
        for start in low.reversed() where start <= at {
            var end = range.upperBound
            while end > at {
                let part = start ..< end
                if tried.insert(part).inserted, let hit = check(line, part, nil, nil) { return hit }
                if let (name, l, c) = Self.place(line.text[part]), name.upperBound > at, tried.insert(name).inserted, let hit = check(line, name, l, c) { return hit }
                guard end - 1 > at, Self.closing.contains(line.text[end - 1]) else { break }
                end -= 1
            }
        }
        return nil
    }

    /// `name:12`, `name:12:3`, `name:12:rest of a grep line`, `name(12,3)`, `name#L12`.
    static func place(_ text: ArraySlice<Character>) -> (Range<Int>, Int, Int?)? {
        func number(_ from: Int) -> (Int, Int)? {
            var k = from, value = 0
            while k < text.endIndex, let d = text[k].wholeNumberValue, text[k].isASCII, value < 10_000_000 { value = value * 10 + d; k += 1 }
            return k > from ? (value, k) : nil
        }
        for k in text.indices.dropFirst() {
            let c = text[k]
            if c == ":" || c == "(", let (l, next) = number(k + 1) {
                let separator: Character = c == ":" ? ":" : ","
                if next < text.endIndex, text[next] == separator, let (col, _) = number(next + 1) { return (text.startIndex ..< k, l, col) }
                return (text.startIndex ..< k, l, nil)
            }
            if c == "#", k + 1 < text.endIndex, text[k + 1] == "L", let (l, _) = number(k + 2) { return (text.startIndex ..< k, l, nil) }
        }
        return nil
    }

    private mutating func check(_ line: Line, _ range: Range<Int>, _ l: Int?, _ c: Int?) -> FoundPath? {
        var name = String(line.text[range])
        guard name.count > 1 || name == "~", name != "..", name.count < 1024, name.contains(where: { $0.isLetter || $0.isNumber }) else { return nil }
        if name.hasPrefix("file://") {
            guard let url = URL(string: name), url.host() == nil || url.host() == "" || url.host() == "localhost" else { return nil }
            name = url.path(percentEncoded: false)
        }
        if name.contains("://") { return nil }
        name = name.replacingOccurrences(of: "\\ ", with: " ")
        var candidates: [String]
        if name.hasPrefix("/") { candidates = [name] }
        else if name == "~" || name.hasPrefix("~/") { candidates = [home + name.dropFirst()] }
        else if absoluteOnly { return nil }
        else {
            candidates = folders.map { $0 + "/" + name }
            if name.hasPrefix("a/") || name.hasPrefix("b/") { candidates += folders.map { $0 + "/" + name.dropFirst(2) } } // git diff
        }
        for candidate in candidates where tried.insert(candidate).inserted {
            checks += 1
            guard let kind = kind(candidate) else { continue }
            tried.remove(candidate)
            if kind == .folder, !name.contains("/"), name != "~" { continue } // a plain word that happens to be a folder
            let clean = (candidate as NSString).standardizingPath
            return FoundPath(path: clean, isFolder: kind == .folder, line: kind == .file ? l : nil, column: kind == .file ? c : nil, spans: line.spans(range))
        }
        return nil
    }
}
