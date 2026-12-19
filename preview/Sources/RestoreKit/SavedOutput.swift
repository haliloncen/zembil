// What a pane showed, as it is kept for its restored tab: text with its colours and styles (SGR), nothing else. The
// engine's dump also carries its default colours (OSC 10/11), and a file on disk may carry anything: whatever could move
// the cursor, change a mode, set a title, ring, notify or answer is taken out here, before the bytes reach a terminal.

import Foundation

// l10n-scan: off (RestoreKit has no words: file names, escape sequences, a command line, errors for the log)

public enum SavedOutput {
    /// Per pane.
    public static let maxLines = 10_000
    public static let maxBytes = 4 << 20
    /// All panes together, at one quit.
    public static let maxTotalBytes = 32 << 20
    /// A file larger than this is not read at all: what Zembil writes is never larger.
    public static let largestFile = maxBytes

    /// The pane's text ready to be written as output into a new terminal: colours and styles kept, line ends as "\r\n",
    /// trailing empty lines gone, at most `lines` lines and `bytes` bytes (the newest ones), the style that was on where
    /// the cut fell carried to its first line, and a reset at the end. Empty when nothing visible is left.
    public static func prepare(_ raw: Data, lines: Int = maxLines, bytes: Int = maxBytes) -> Data {
        // A huge dump is cut by lines first, cheaply, so that only what can be kept is cleaned.
        let (tail, carried) = lastLines(raw, count: lines + 64)
        var rows = split(clean(carried + tail))
        while let last = rows.last, !hasText(last) { rows.removeLast() }
        // The oldest rows go until both limits hold; their styles carry over to the first one kept.
        var start = max(0, rows.count - lines)
        // Room for the two resets and the carried styles (at most 16 SGRs of at most 99 bytes each).
        let room = bytes - 8 - 16 * 99
        var size = rows[start...].reduce(0) { $0 + $1.count + 2 }
        while start < rows.count, size > room {
            size -= rows[start].count + 2
            start += 1
        }
        guard start < rows.count else { return Data() }
        var out = Data(reset)
        out += carry(rows[..<start])
        for (index, row) in rows[start...].enumerated() {
            if index > 0 { out += Data("\r\n".utf8) }
            out += row
        }
        out += Data(reset)
        return out
    }

    /// What follows the restored text: the end of its line, and one dim line, before the new shell prints its prompt.
    public static func banner(_ words: String) -> Data {
        let text = String(words.unicodeScalars.filter { $0.value >= 0x20 && $0.value != 0x7F && !(0x80 ... 0x9F).contains($0.value) })
        return Data("\u{1B}[0m\r\n\u{1B}[2m— \(text) —\u{1B}[0m\r\n".utf8)
    }

    // MARK: - Cleaning

    static let reset = Array("\u{1B}[0m".utf8)
    private static let esc: UInt8 = 0x1B

    /// Keeps printable text, tabs, line feeds (as "\r\n") and SGR; drops every other control, escape and string sequence,
    /// carriage returns, C1 controls in their UTF-8 form, and invalid UTF-8 (as U+FFFD). Works on the bytes of valid UTF-8:
    /// every byte of a control or a sequence is ASCII, every byte of a character other than C1 is copied as it is.
    ///
    /// The engine's dump writes the blank cells it never filled as cursor moves: `CSI n C` (also where a program moved with
    /// CHA or CUP, measured), and blank cells with a background as `CSI n X` followed by the same move. Those become spaces
    /// (unstyled for a move, in the style in force for an erase), so a right-hand prompt keeps its gap; a move at the end of
    /// a row is dropped, and spaces at the end of a row with no style in force go too. A row grows by moves to
    /// `widestRow` cells at most.
    public static func clean(_ data: Data) -> Data { clean(data, moves: true) }

    /// The most cells a row reaches through moves turned into spaces.
    public static let widestRow = 1024

    /// `moves`: false only where nothing but the styles is wanted (the carry across a cut).
    static func clean(_ data: Data, moves: Bool) -> Data {
        let bytes = Array(String(decoding: data, as: UTF8.self).utf8) // invalid bytes become U+FFFD
        var cleaner = Cleaner(moves: moves, capacity: bytes.count + bytes.count / 16)
        bytes.withUnsafeBufferPointer { cleaner.run($0) }
        return Data(cleaner.out)
    }

    /// One pass of `clean`.
    private struct Cleaner {
        let moves: Bool
        var out: [UInt8] = []
        /// Where the current row starts in `out`.
        var rowStart = 0
        /// Cells written in the current row (a character counts one).
        var column = 0
        /// Unstyled blank cells a move skipped, written only when something follows them in the row.
        var blanks = 0
        /// Cells an erase (`CSI n X`) gave the style in force, waiting for the move over them.
        var erased = 0
        /// The SGRs in force since the last full reset, as written.
        var active: [[UInt8]] = []

        init(moves: Bool, capacity: Int) {
            self.moves = moves
            out.reserveCapacity(capacity)
        }

        mutating func run(_ s: UnsafeBufferPointer<UInt8>) {
            var i = 0
            while i < s.count {
                let c = s[i]
                switch c {
                case esc:
                    i = escape(s, from: i)
                    continue
                case 0x0A: endRow(lineFeed: true)
                case 0x09: text(c)
                case 0x00 ..< 0x20, 0x7F: break
                case 0xC2 where i + 1 < s.count && (0x80 ... 0x9F).contains(s[i + 1]):
                    i += 2 // a C1 control
                    continue
                default: text(c)
                }
                i += 1
            }
            endRow(lineFeed: false)
        }

        /// A byte of text: the blanks before it first.
        mutating func text(_ byte: UInt8) {
            erased = 0
            if blanks > 0 { writeBlanks() }
            out.append(byte)
            if byte & 0xC0 != 0x80 { column += 1 } // not a continuation byte
        }

        mutating func writeBlanks() {
            if active.isEmpty {
                out += repeatElement(0x20, count: blanks)
            } else {
                // Skipped cells have no style: off for them, back on after.
                out += SavedOutput.reset
                out += repeatElement(0x20, count: blanks)
                for sequence in active { out += sequence }
            }
            column += blanks
            blanks = 0
        }

        /// A line feed (or the end): skipped cells at the end of the row go, and spaces there when no style is in force.
        mutating func endRow(lineFeed: Bool) {
            blanks = 0
            erased = 0
            if active.isEmpty {
                while out.count > rowStart, out[out.count - 1] == 0x20 { out.removeLast() }
            }
            if lineFeed { out += [0x0D, 0x0A] }
            rowStart = out.count
            column = 0
        }

        mutating func sgr(_ parameters: Slice<UnsafeBufferPointer<UInt8>>) {
            erased = 0
            let sequence = [esc, 0x5B] + parameters + [0x6D]
            out += sequence
            if parameters.allSatisfy({ $0 == 0x30 }) {
                active.removeAll()
            } else {
                active.append(sequence)
                if active.count > 32 { active.removeFirst() }
            }
        }

        /// `CSI n C`: cells skipped. After `CSI n X`, the erased cells first, in the style in force.
        mutating func moveForward(_ n: Int) {
            var n = n
            if erased > 0 {
                if blanks > 0 { writeBlanks() }
                let painted = min(erased, n, max(0, widestRow - column))
                out += repeatElement(0x20, count: painted)
                column += painted
                n -= min(erased, n)
                erased = 0
            }
            blanks += min(n, max(0, widestRow - column - blanks))
        }

        /// One escape sequence starting at `start` (an ESC): an SGR is kept, a forward move or an erase becomes blanks,
        /// anything else is skipped. Returns where the text goes on.
        mutating func escape(_ s: UnsafeBufferPointer<UInt8>, from start: Int) -> Int {
            var i = start + 1
            guard i < s.count else { return i }
            switch s[i] {
            case 0x5B: // [ CSI: parameters, intermediates, one final byte
                i += 1
                let first = i
                while i < s.count, (0x30 ... 0x3F).contains(s[i]) { i += 1 }
                let parameters = first ..< i
                var intermediates = 0
                while i < s.count, (0x20 ... 0x2F).contains(s[i]) {
                    intermediates += 1
                    i += 1
                }
                // Cut short (a control, an ESC or the end where the final byte belongs): the sequence is dropped, what
                // stopped it is read again.
                guard i < s.count, (0x40 ... 0x7E).contains(s[i]) else { return i }
                let final = s[i]
                i += 1
                // Only plain numbers: no private markers ("<", "=", ">", "?"), nothing in between.
                guard intermediates == 0, parameters.count <= 96,
                      parameters.allSatisfy({ (0x30 ... 0x39).contains(s[$0]) || s[$0] == 0x3B || s[$0] == 0x3A })
                else { return i }
                switch final {
                case 0x6D: sgr(s[parameters])
                case 0x43 where moves: moveForward(Self.count(s[parameters]))
                case 0x58 where moves:
                    if blanks > 0 { writeBlanks() }
                    erased = Self.count(s[parameters])
                default: break
                }
                return i
            case 0x5D, 0x50, 0x58, 0x5E, 0x5F: // OSC, DCS, SOS, PM, APC: skipped to their terminator (BEL or ESC \)
                i += 1
                while i < s.count {
                    let v = s[i]
                    if v == 0x07 || v == 0x18 || v == 0x1A { return i + 1 }
                    // ESC \ ends it; an ESC of anything else ends it too and starts a sequence of its own.
                    if v == esc { return i + 1 < s.count && s[i + 1] == 0x5C ? i + 2 : i }
                    i += 1
                }
                return i
            default:
                // ESC with intermediates (charset designations and the like) up to its final byte; a lone ESC x is dropped.
                while i < s.count, (0x20 ... 0x2F).contains(s[i]) { i += 1 }
                return min(i + 1, s.count)
            }
        }

        /// The count of a move or an erase: its one number, 1 when there is none or it is 0, `widestRow` at most.
        static func count(_ parameters: Slice<UnsafeBufferPointer<UInt8>>) -> Int {
            var n = 0
            for byte in parameters {
                guard (0x30 ... 0x39).contains(byte) else { return 1 }
                n = min(n * 10 + Int(byte - 0x30), widestRow)
            }
            return max(n, 1)
        }
    }

    // MARK: - Lines

    /// Cleaned bytes split at "\r\n".
    static func split(_ data: Data) -> [Data] {
        var rows: [Data] = []
        var start = data.startIndex
        var i = data.startIndex
        while i < data.endIndex {
            if data[i] == 0x0D, i + 1 < data.endIndex, data[i + 1] == 0x0A {
                rows.append(data[start ..< i])
                i += 2
                start = i
            } else {
                i += 1
            }
        }
        rows.append(data[start ..< data.endIndex])
        return rows.map { Data($0) }
    }

    /// Something other than spaces and styles.
    static func hasText(_ row: Data) -> Bool {
        var i = row.startIndex
        while i < row.endIndex {
            let byte = row[i]
            if byte == esc {
                // An SGR (the only sequence left): up to its "m".
                while i < row.endIndex, row[i] != 0x6D { i += 1 }
            } else if byte != 0x20, byte != 0x09 {
                return true
            }
            i += 1
        }
        return false
    }

    /// The SGRs still in effect at the end of `rows`: everything since the last full reset, at most the last 16.
    static func carry(_ rows: ArraySlice<Data>) -> Data {
        var active: [Data] = []
        for row in rows {
            var i = row.startIndex
            while i < row.endIndex {
                guard row[i] == esc else {
                    i += 1
                    continue
                }
                var end = i
                while end < row.endIndex, row[end] != 0x6D { end += 1 }
                guard end < row.endIndex else { break }
                let sequence = Data(row[i ... end])
                let parameters = sequence.dropFirst(2).dropLast()
                if parameters.isEmpty || parameters.allSatisfy({ $0 == 0x30 }) { active.removeAll() } else { active.append(sequence) }
                i = end + 1
            }
        }
        return active.suffix(16).reduce(Data(), +)
    }

    /// The last `count` lines of a raw dump (split at "\n"), and the SGRs of the part left out that the cut would lose, so
    /// that cleaning can stay with what is kept.
    static func lastLines(_ raw: Data, count: Int) -> (tail: Data, carried: Data) {
        var seen = 0
        var cut = raw.startIndex
        var i = raw.endIndex
        while i > raw.startIndex {
            i -= 1
            if raw[i] == 0x0A {
                seen += 1
                if seen > count {
                    cut = i + 1
                    break
                }
            }
        }
        guard cut > raw.startIndex else { return (raw, Data()) }
        // The styles in effect at the cut, from the part left out: from its last full reset on (the engine writes one
        // before every change of style), at most the last 64 KB, cleaned the same way so that nothing else travels.
        let from = lastReset(in: raw, before: cut) ?? max(raw.startIndex, cut - 65536)
        let before = clean(raw[from ..< cut], moves: false)
        return (Data(raw[cut...]), carry(split(before)[...]))
    }

    /// Where the last `ESC [ 0 m` or `ESC [ m` before `end` starts, looking back at most 1 MB.
    static func lastReset(in raw: Data, before end: Data.Index) -> Data.Index? {
        let floor = max(raw.startIndex, end - (1 << 20))
        var i = end - 1
        while i >= floor + 2 {
            if raw[i] == 0x6D {
                if raw[i - 1] == 0x5B, raw[i - 2] == esc { return i - 2 }
                if i >= floor + 3, raw[i - 1] == 0x30, raw[i - 2] == 0x5B, raw[i - 3] == esc { return i - 3 }
            }
            i -= 1
        }
        return nil
    }
}
