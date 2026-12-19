import Darwin
import Foundation

/// A part of a text file too big to edit: its last lines, or the lines around one that a mention names. Read-only.
struct BigText: Equatable, Sendable {
    enum Part: Equatable, Sendable { case tail, around(Int) }
    /// The lines shown, as one string.
    var text: String
    /// Line number of the first line shown (1-based).
    var firstLine: Int
    var part: Part
    var fileSize: Int

    static let lines = 5000
    /// However long its lines, no part is larger than this.
    static let maxBytes = 4 << 20

    /// Reads without loading the file: it is mapped, and only newlines are counted.
    static func read(_ url: URL, around line: Int?, lines: Int = BigText.lines) throws(TextFile.Problem) -> BigText {
        let data: Data
        do { data = try Data(contentsOf: url, options: .alwaysMapped) } catch {
            let code = (error as NSError).code
            throw code == NSFileReadNoPermissionError ? .noPermission : code == NSFileReadNoSuchFileError ? .missing : .other(Int32(truncatingIfNeeded: code))
        }
        if data.prefix(8192).contains(0) { throw .binary }
        return data.withUnsafeBytes { raw -> BigText in
            let base = raw.baseAddress!.assumingMemoryBound(to: UInt8.self), count = raw.count
            /// Offset just after the next newline at or after `from`, or `count`.
            func nextLine(_ from: Int) -> Int {
                guard from < count, let p = memchr(base + from, 10, count - from) else { return count }
                return base.distance(to: p.assumingMemoryBound(to: UInt8.self)) + 1
            }
            func newlines(_ range: Range<Int>) -> Int {
                var n = 0, at = range.lowerBound
                while at < range.upperBound, let p = memchr(base + at, 10, range.upperBound - at) {
                    n += 1
                    at = base.distance(to: p.assumingMemoryBound(to: UInt8.self)) + 1
                }
                return n
            }
            var start = 0, end = count, first = 1, part = Part.tail
            if let line, line > 0 {
                // Half before the line, half after.
                let want = max(1, line - lines / 2)
                var at = 0, n = 1
                while n < want, at < count { at = nextLine(at); n += 1 }
                start = at; first = n
                var stop = start, taken = 0
                while taken < lines, stop < count { stop = nextLine(stop); taken += 1 }
                end = stop
                part = .around(line)
            } else {
                // From the end, back over `lines` newlines, no further than `maxBytes`; a last line without a newline counts too.
                var at = count
                if at > 0, base[at - 1] == 10 { at -= 1 }
                let floor = max(0, count - maxBytes)
                var taken = 0, i = at
                while i > floor {
                    i -= 1
                    if base[i] == 10 { taken += 1; if taken == lines { break } }
                }
                start = taken == lines ? i + 1 : i == 0 ? 0 : nextLine(i)
                // One line longer than the limit: its end, cut.
                if start >= end { start = floor }
                first = newlines(0 ..< start) + 1
            }
            if case .around = part, end - start > maxBytes {
                // Very long lines: stop at a line end inside the limit, or cut the first one.
                var stop = start
                while stop < count, nextLine(stop) - start <= maxBytes { stop = nextLine(stop) }
                end = stop > start ? stop : min(count, start + maxBytes)
            }
            let text = String(decoding: UnsafeRawBufferPointer(start: base + start, count: end - start), as: UTF8.self)
            return BigText(text: text, firstLine: first, part: part, fileSize: count)
        }
    }
}
