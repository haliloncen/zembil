import AppKit
import SwiftHighlight

/// Colours for code, made from the terminal's own 16 colours, so a file looks like the shell next to it.
@MainActor
final class CodeColors {
    let foreground: NSColor, cursor: NSColor, selection: NSColor
    let font: NSFont, rowHeight: CGFloat
    private let ansi: [NSColor]
    private var cache: [UInt32: NSColor?] = [:]

    init(_ style: CardStyle) {
        let theme = style.theme
        foreground = NSColor(hex: theme.foreground)
        cursor = NSColor(hex: theme.cursor)
        ansi = theme.ansi.map { NSColor(hex: $0) }
        selection = NSColor(hex: theme.ansi[4], alpha: theme.isDark ? 0.34 : 0.24)
        font = style.codeFont
        rowHeight = theme.rowHeight
    }

    /// First match wins: from the narrow scope to the wide one.
    private nonisolated static let table: [(Scope, Int)] = [
        ("comment", 8), ("constant.character.escape", 14), ("string.regexp", 14), ("support.type.property-name", 4), ("string", 2),
        ("constant.numeric", 3), ("constant", 11), ("keyword.operator", 7), ("keyword", 5), ("storage.modifier.attribute", 13), ("storage", 5),
        ("entity.name.function", 4), ("support.function", 12), ("entity.name.tag", 1), ("entity.other.attribute-name", 3), ("entity.name", 6), ("support.type", 6),
        ("variable.language", 13), ("meta.preprocessor", 13), ("markup.heading", 4), ("markup.bold", 15), ("markup.inline.raw", 2), ("markup.underline.link", 6),
        ("markup.quote", 8), ("punctuation.definition.list", 5), ("markup.inserted", 2), ("markup.deleted", 1), ("markup.changed", 3), ("meta.diff", 6), ("invalid", 1),
    ]

    /// Which of the terminal's 16 colours a scope has; nil: the ink.
    nonisolated static func index(of scope: Scope) -> Int? { table.first { scope.isWithin($0.0) }?.1 }

    func color(_ scope: Scope) -> NSColor? {
        if let known = cache[scope.id] { return known }
        let found = Self.index(of: scope).map { ansi[$0] }
        cache[scope.id] = found
        return found
    }

    var paragraph: NSParagraphStyle {
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = rowHeight
        p.maximumLineHeight = rowHeight
        p.lineBreakMode = .byWordWrapping
        p.tabStops = []
        p.defaultTabInterval = ("0" as NSString).size(withAttributes: [.font: font]).width * 4
        return p
    }

    /// Width of one column of the font.
    lazy var column: CGFloat = ("0" as NSString).size(withAttributes: [.font: font]).width
    private var hanging: [Int: NSParagraphStyle] = [:]

    /// The paragraph style of a line indented by `columns`: its wrapped rows start under its text, not at column 0.
    func paragraph(indent columns: Int) -> NSParagraphStyle {
        if let known = hanging[columns] { return known }
        let p = paragraph.mutableCopy() as! NSMutableParagraphStyle
        p.headIndent = CGFloat(columns) * column
        hanging[columns] = p
        return p
    }

    var baselineOffset: CGFloat { max(0, (rowHeight - (font.ascender - font.descender + font.leading)) / 2) }
    var attributes: [NSAttributedString.Key: Any] {
        [.font: font, .foregroundColor: foreground, .paragraphStyle: paragraph, .baselineOffset: baselineOffset, .ligature: 0]
    }
}
