import Foundation

/// Cleans text that comes from a settings file (values, the file's name) before it is shown. SettingsKit does not depend
/// on NotchKit, so this is the twin of `StatusText.sanitize` (docs/v2.md, "Text from outside"), with the same rules:
/// - control characters go; tab, line breaks and the Unicode line and paragraph separators become a space;
/// - format characters go: bidirectional marks, embeddings, overrides and isolates (U+202E would turn the rest of the
///   sentence around), zero-width space, word joiner, BOM, tags. ZWJ and ZWNJ stay: emoji and some scripts need them;
/// - runs of whitespace become one space, and the ends are trimmed;
/// - a character keeps at most `maxScalarsPerGrapheme` scalars, so stacked marks cannot grow a line;
/// - longer than `limit` characters, the middle gives way to "…": the start and the end of a name say the most.
enum TransferText {
    /// A value inside a sentence: “…” teması bu sürümde yok.
    static let valueLimit = 32
    /// The file's name above the preview.
    static let nameLimit = 60
    static let maxScalarsPerGrapheme = 12

    static func clean(_ raw: String, limit: Int = valueLimit) -> String {
        guard !raw.isEmpty, limit > 0 else { return "" }
        var scalars = String.UnicodeScalarView()
        var pendingSpace = false
        for s in raw.unicodeScalars {
            if isSpaceLike(s) {
                pendingSpace = !scalars.isEmpty
                continue
            }
            if isRemoved(s) { continue }
            if pendingSpace { scalars.append(" ") }
            pendingSpace = false
            scalars.append(s)
        }
        let characters = String(scalars).map { g -> String in
            g.unicodeScalars.count > maxScalarsPerGrapheme ? String(String.UnicodeScalarView(g.unicodeScalars.prefix(maxScalarsPerGrapheme))) : String(g)
        }
        guard characters.count > limit else { return characters.joined() }
        // The ellipsis counts: `limit` characters in all.
        let head = limit / 2, tail = limit - 1 - head
        let start = characters.prefix(head).joined().trimmingCharacters(in: .whitespaces)
        let end = characters.suffix(tail).joined().trimmingCharacters(in: .whitespaces)
        return start + "…" + end
    }

    /// Does the text survive `clean` unchanged? Names that do not cannot be a real font or character.
    static func isClean(_ raw: String, limit: Int) -> Bool { clean(raw, limit: limit) == raw }

    static func isSpaceLike(_ s: Unicode.Scalar) -> Bool {
        switch s.properties.generalCategory {
        case .spaceSeparator, .lineSeparator, .paragraphSeparator: return true
        case .control: return s.properties.isWhitespace // tab, line feed, CR, NEL…
        default: return false
        }
    }

    static func isRemoved(_ s: Unicode.Scalar) -> Bool {
        switch s.properties.generalCategory {
        case .control: return true
        case .format: return s.value != 0x200C && s.value != 0x200D
        default: return s.value == 0xFFFC // object replacement: an attachment that is not there
        }
    }
}
