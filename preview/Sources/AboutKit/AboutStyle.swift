import AppKit

/// Colours and type of the page for one theme and the accessibility settings. Labels follow design B, as the settings do.
@MainActor
struct AboutStyle {
    var theme: AboutTheme
    var increasedContrast: Bool
    var reducedTransparency: Bool
    var reducedMotion: Bool

    var dark: Bool { theme.isDark }
    private var ink: CGFloat { dark ? 1 : 0 }
    var label: NSColor { NSColor(white: ink, alpha: dark ? 0.95 : 0.88) }
    var label2: NSColor { NSColor(white: ink, alpha: dark ? (increasedContrast ? 0.92 : 0.72) : (increasedContrast ? 0.84 : 0.62)) }
    var label3: NSColor { NSColor(white: ink, alpha: dark ? (increasedContrast ? 0.8 : 0.5) : (increasedContrast ? 0.74 : 0.5)) }
    var hairline: NSColor { NSColor(white: ink, alpha: increasedContrast ? 0.5 : (dark ? 0.12 : 0.1)) }
    var accent: NSColor { NSColor(rgb: theme.accent) }
    var accent2: NSColor { NSColor(rgb: theme.accent2) }
    /// Under a hovered or pressed control.
    var hover: NSColor { accent.withAlphaComponent(dark ? 0.16 : 0.11) }
    var well: NSColor { dark ? NSColor(white: 0, alpha: 0.24) : NSColor(white: 0, alpha: 0.06) }
    var wellRim: NSColor { NSColor(white: ink, alpha: increasedContrast ? 0.5 : (dark ? 0.1 : 0.08)) }

    /// The developer's card: raised glass, lit from the top left like the rest of design B.
    var card: NSColor {
        if reducedTransparency { return dark ? NSColor(white: 0.17, alpha: 1) : NSColor(white: 0.97, alpha: 1) }
        return dark ? NSColor(white: 1, alpha: 0.065) : NSColor(white: 1, alpha: 0.5)
    }
    var cardRim: [CGColor] {
        if increasedContrast { return Array(repeating: NSColor(white: ink, alpha: 0.5).cgColor, count: 3) }
        return dark ? [NSColor(white: 1, alpha: 0.34).cgColor, NSColor(white: 1, alpha: 0.06).cgColor, NSColor(white: 1, alpha: 0.14).cgColor]
            : [NSColor(white: 1, alpha: 0.95).cgColor, NSColor(white: 0, alpha: 0.06).cgColor, NSColor(white: 0, alpha: 0.1).cgColor]
    }
    var cardShadow: NSColor { NSColor(white: 0, alpha: dark ? 0.28 : 0.09) }

    /// The light behind the basket. None with Increase Contrast: text first.
    var glow: [CGColor] {
        if increasedContrast { return [NSColor.clear.cgColor, NSColor.clear.cgColor] }
        let a: CGFloat = dark ? 0.30 : 0.18
        return [accent.withAlphaComponent(a).cgColor, accent.withAlphaComponent(a * 0.42).cgColor, accent2.withAlphaComponent(0).cgColor]
    }
    /// Warm light of the basket itself.
    var warm: [CGColor] {
        if increasedContrast { return [NSColor.clear.cgColor, NSColor.clear.cgColor] }
        let c = NSColor(rgb: 0xF2A950)
        return [c.withAlphaComponent(dark ? 0.2 : 0).cgColor, c.withAlphaComponent(0).cgColor]
    }

    // MARK: type

    static func rounded(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        return base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? base
    }

    static let wordmark = rounded(58, .bold)
    static let tagline = NSFont.systemFont(ofSize: 17, weight: .semibold)
    static let summary = NSFont.systemFont(ofSize: 13, weight: .regular)
    static let small = NSFont.systemFont(ofSize: 12, weight: .regular)
    static let smallStrong = NSFont.systemFont(ofSize: 12, weight: .medium)
    static let eyebrow = NSFont.systemFont(ofSize: 12, weight: .medium)
    static let name = NSFont.systemFont(ofSize: 25, weight: .semibold)
    static let role = NSFont.systemFont(ofSize: 13, weight: .regular)
    static let link = NSFont.systemFont(ofSize: 13, weight: .medium)
    static let row = NSFont.systemFont(ofSize: 13, weight: .semibold)
    static let caption = NSFont.systemFont(ofSize: 11, weight: .semibold)
    static let chip = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    static let licence = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
}

/// A line of text that is only read.
@MainActor
final class Label: NSTextField {
    init(_ text: String, font: NSFont, kern: CGFloat = 0) {
        super.init(frame: .zero)
        // A layer of its own: the opening and the licence texts animate it. Without one AppKit may draw the text into
        // the parent's layer, and `layer` stays nil.
        wantsLayer = true
        isEditable = false
        isSelectable = false
        isBordered = false
        drawsBackground = false
        lineBreakMode = .byWordWrapping
        maximumNumberOfLines = 0
        self.font = font
        stringValue = text
        self.kern = kern
        cell?.truncatesLastVisibleLine = true
        setAccessibilityRole(.staticText)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    var kern: CGFloat = 0
    func paint(_ color: NSColor) {
        // The label's own alignment goes into the text, else a wrapped centred line comes out left-aligned.
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byWordWrapping
        attributedStringValue = NSAttributedString(string: stringValue, attributes: [.font: font!, .foregroundColor: color, .kern: kern, .paragraphStyle: paragraph])
    }

    /// Size of the text on one line, or wrapped at `width`.
    func fit(width: CGFloat = 10000) -> CGSize {
        // Measured by the cell that draws it, so that wrapping and line height agree with the drawing.
        let s = cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: width, height: 10000)) ?? .zero
        return CGSize(width: ceil(s.width), height: ceil(s.height))
    }
}
