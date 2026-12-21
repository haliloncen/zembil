import Foundation

/// Cleans untrusted program output (agent messages, tab titles, folder names) before it reaches the notch.
///
/// Rules:
/// - C0 / C1 control characters and DEL are removed; tab, CR, LF and the Unicode line / paragraph separators become a space.
/// - Bidirectional embedding, override, isolate and mark characters are removed, so text cannot reorder itself
///   (e.g. "txt.exe" shown as "exe.txt") or flip the surrounding label.
/// - Invisible spacing characters (zero-width space, word joiner, BOM, interlinear annotation marks) are removed.
///   ZWJ and ZWNJ stay because emoji sequences and some scripts need them.
/// - Runs of whitespace collapse to one space; the result is trimmed.
/// - A grapheme keeps at most `maxScalarsPerGrapheme` scalars (stops "Zalgo" stacks from growing the card).
/// - The result is capped at `limit` graphemes; an ellipsis marks the cut.
public enum StatusText {
    public static let defaultLimit = 140
    /// A tab's own name, whole: one its user gave (48 at most) or an agent's topic (about 40).
    public static let nameLimit = 48
    public static let maxScalarsPerGrapheme = 12

    public static func sanitize(_ raw: String?, limit: Int = defaultLimit) -> String {
        guard let raw, !raw.isEmpty, limit > 0 else { return "" }
        var scalars = String.UnicodeScalarView()
        var lastWasSpace = true  // drops leading whitespace
        // Work on a bounded prefix first so a megabyte of output costs nothing.
        var seen = 0
        for s in raw.unicodeScalars {
            seen += 1
            if seen > limit * 16 + 64 { break }
            if isRemoved(s) { continue }
            if isSpaceLike(s) {
                if !lastWasSpace { scalars.append(" ") }
                lastWasSpace = true
                continue
            }
            scalars.append(s)
            lastWasSpace = false
        }
        var text = String(scalars)
        while text.last == " " { text.removeLast() }

        var out = ""
        var count = 0
        var truncated = false
        for g in text {
            if count == limit { truncated = true; break }
            if g.unicodeScalars.count > maxScalarsPerGrapheme {
                var u = String.UnicodeScalarView()
                for s in g.unicodeScalars.prefix(maxScalarsPerGrapheme) { u.append(s) }
                out.append(String(u))
            } else {
                out.append(g)
            }
            count += 1
        }
        if truncated {
            // Leave room for the ellipsis inside the limit.
            if !out.isEmpty { out.removeLast() }
            while out.last == " " { out.removeLast() }
            out.append("…")
        }
        return out
    }

    static func isSpaceLike(_ s: Unicode.Scalar) -> Bool {
        switch s.value {
        case 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x2028, 0x2029, 0x3000: return true
        case 0x1680, 0x2000...0x200A, 0x202F, 0x205F: return true
        default: return false
        }
    }

    static func isRemoved(_ s: Unicode.Scalar) -> Bool {
        switch s.value {
        case 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x85: return false  // handled as space
        case 0x00...0x1F, 0x7F...0x9F: return true  // C0, DEL, C1
        case 0x061C, 0x200E, 0x200F: return true  // ALM, LRM, RLM
        case 0x202A...0x202E: return true  // LRE RLE PDF LRO RLO
        case 0x2066...0x2069: return true  // LRI RLI FSI PDI
        case 0x200B, 0x2060...0x2064, 0xFEFF: return true  // ZWSP, word joiner, invisible operators, BOM
        case 0x206A...0x206F: return true  // deprecated format characters
        case 0xFFF9...0xFFFB: return true  // interlinear annotation
        case 0xFFFC, 0xFFFD: return s.value == 0xFFFC  // object replacement goes, replacement char stays
        default: return false
        }
    }
}
