import AppKit

/// How wide a text file's lines are, from its beginning: the card opens wide enough for them (2026-12-19).
///
/// Read on the main thread in `show`, before the card has a frame, so it reads little: at most `maxBytes` (64 KB, about
/// 2,000 lines of code; a slow network disk pays for it at every card and every ↑ ↓ in the list) and `maxLines`.
/// Columns are counted in code points (a tab to the next multiple of 4) without decoding; the few widest lines are then
/// measured in the card's font, so wide letters (CJK, emoji) count as they are drawn.
@MainActor
enum CodeWidth {
    struct Measure: Equatable {
        /// The widest line in points, in the card's font.
        var width: CGFloat
        /// Lines seen, and an estimate of the file's last line number (for the gutter's width).
        var lines: Int
        var lastLine: Int
    }

    static let maxLines = 2000
    static let maxBytes = 64 << 10

    /// Nil when the file cannot be read or is not 8-bit text this way (UTF-16 with its mark).
    static func measure(_ url: URL, size: Int, font: NSFont) -> Measure? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: maxBytes) else { return nil }
        return measure(data, size: size, font: font)
    }

    static func measure(_ data: Data, size: Int, font: NSFont) -> Measure? {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) { return nil }
        // The widest lines by columns: their byte ranges.
        var best: [(columns: Int, range: Range<Int>)] = []
        var lines = 0, start = 0, columns = 0, end = data.count
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let bytes = raw.bindMemory(to: UInt8.self)
            func finish(_ upTo: Int) {
                lines += 1
                if best.count < 3 || columns > best[best.count - 1].columns {
                    best.append((columns, start ..< upTo))
                    best.sort { $0.columns > $1.columns }
                    if best.count > 3 { best.removeLast() }
                }
            }
            var i = 0
            while i < bytes.count {
                let b = bytes[i]
                if b == 10 {
                    finish(i)
                    if lines >= maxLines { end = i; break }
                    start = i + 1
                    columns = 0
                } else if b == 9 {
                    columns = (columns / 4 + 1) * 4
                } else if b != 13, b & 0xC0 != 0x80 {
                    columns += 1
                }
                i += 1
            }
            if i >= bytes.count, start < bytes.count { finish(bytes.count) }
        }
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .ligature: 0]
        var width: CGFloat = 0
        for line in best where line.columns > 0 {
            let text = String(decoding: data[line.range], as: UTF8.self)
            width = max(width, ceil((expandTabs(text) as NSString).size(withAttributes: attributes).width))
        }
        // The file's last line number: exact when all of it was read, else from the lines' average length.
        let read = min(end, data.count)
        let lastLine = read >= size || lines == 0 ? max(1, lines) : Int((Double(size) / Double(max(1, read)) * Double(lines)).rounded(.up))
        return Measure(width: width, lines: lines, lastLine: lastLine)
    }

    /// Tabs as spaces to the next multiple of 4, as the card draws them.
    static func expandTabs(_ text: String) -> String {
        guard text.contains("\t") else { return text.replacingOccurrences(of: "\r", with: "") }
        var out = "", column = 0
        for c in text where c != "\r" {
            if c == "\t" {
                let n = 4 - column % 4
                out += String(repeating: " ", count: n)
                column += n
            } else {
                out.append(c)
                column += 1
            }
        }
        return out
    }

    /// The card's width for lines `textWidth` points wide: the body's inset, the gutter, the gap, the room kept for the
    /// scroller (as `CodePane` lays them out), and a little for rounding.
    static func cardWidth(text textWidth: CGFloat, lastLine: Int, font: NSFont) -> CGFloat {
        let gutter = LineGutter.width(lastLine: lastLine, font: font)
        return ceil(textWidth + 2 * SmartCardView.inset + gutter + CodePane.gap + CodePane.scrollerRoom + 4)
    }
}
