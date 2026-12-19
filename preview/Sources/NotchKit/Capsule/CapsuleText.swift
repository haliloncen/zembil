import AppKit

/// The capsule's type and how a long name gets shorter.
enum CapsuleText {
    enum Style { case lead, sub, value, more }
    typealias Measure = (String, Style) -> CGFloat

    static func font(_ style: Style) -> NSFont {
        switch style {
        case .lead: return .systemFont(ofSize: 12, weight: .semibold)
        case .sub: return .systemFont(ofSize: 12, weight: .regular)
        case .value: return .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        case .more: return .monospacedDigitSystemFont(ofSize: 10, weight: .semibold)
        }
    }

    static func width(_ text: String, _ style: Style) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font(style)]).width)
    }

    /// The width a value keeps while its digits change: "0:42" takes as much as "0:00".
    static func steady(_ value: String) -> String { String(value.map { $0.isNumber ? "0" : $0 }) }

    /// The longest form of a command or title that fits: without the folders of its program, then whole words from the
    /// front. Only where one word is too long it loses its folders, and then its middle: the end of a file name says more
    /// than a gap. Nil: not even that.
    static func shorten(_ text: String, to width: CGFloat, _ style: Style = .lead, measure: Measure = CapsuleText.width) -> String? {
        func fits(_ s: String) -> Bool { measure(s, style) <= width }
        func name(_ word: String) -> String { word.contains("://") ? word : word.split(separator: "/").last.map(String.init) ?? word }
        if fits(text) { return text }
        var words = text.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return nil }
        words[0] = name(words[0])
        if fits(words.joined(separator: " ")) { return words.joined(separator: " ") }
        func front(_ n: Int) -> String { words[..<n].joined(separator: " ") }
        var kept = 0
        while kept < words.count - 1, fits(front(kept + 1) + "…") { kept += 1 }
        let short = front(kept) + "…"
        if kept > 0, measure(short, style) > width * 0.6 { return short }
        let before = kept > 0 ? front(kept) + " " : "", more = kept < words.count - 1 ? "…" : ""
        let word = name(words[kept])
        if fits(before + word + more) { return before + word + more }
        let letters = Array(word)
        for length in stride(from: letters.count - 1, through: 5, by: -1) {
            let tail = min(length * 2 / 5, 8)
            let cut = before + String(letters.prefix(length - tail)) + "…" + String(letters.suffix(tail))
            if fits(cut) { return cut }
        }
        return kept > 0 ? short : nil
    }
}
