import AppKit
import AccountKit

/// The accounts' menu bar item, drawn: our own glyph (a person inside a gauge whose ring fills with the 5-hour usage, or
/// the week's for an account without a 5-hour limit), the account's name when asked for, and, by the display chosen and
/// the windows the account has, a figure with its tiny caption, two stacked figures or tiny bars. One image per content; a template image unless something warns,
/// so the system tints it for light and dark menu bars and for the selected state.
@MainActor
public enum MenuBarArt {
    /// The image's height: the menu bar's own, so the button centres nothing by guesswork.
    public static let height: CGFloat = 22
    static let glyphBox: CGFloat = 18
    /// Between the glyph's box and the figures (the ring itself sits about 2 pt inside its box).
    static let gap: CGFloat = 3

    /// One line of figures, as large as the menu bar's own text; digits of equal width.
    static var figureFont: NSFont { .monospacedDigitSystemFont(ofSize: 13, weight: .medium) }
    /// Two lines of figures, 5 hours over the week.
    static var stackedFont: NSFont { .monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold) }
    static let barWidth: CGFloat = 20, barHeight: CGFloat = 3.5, barGap: CGFloat = 3.5

    // MARK: colours that warn

    /// Amber and red that stay readable on both menu bars (WCAG ≥ 4.5 : 1 against a light and a dark bar; tested).
    public static func warningColor(_ tone: MenuBarContent.Tone, dark: Bool) -> NSColor? {
        switch tone {
        case .normal: nil
        case .warning: dark ? NSColor(srgbRed: 1.0, green: 0.71, blue: 0.28, alpha: 1) : NSColor(srgbRed: 0.6, green: 0.32, blue: 0.0, alpha: 1)
        case .full: dark ? NSColor(srgbRed: 1.0, green: 0.42, blue: 0.38, alpha: 1) : NSColor(srgbRed: 0.76, green: 0.05, blue: 0.13, alpha: 1)
        }
    }

    // MARK: sizes

    /// The tiny caption that says which window a lone figure or bar is ("5h", "wk").
    static var captionFont: NSFont { .systemFont(ofSize: 9, weight: .semibold) }
    static let captionGap: CGFloat = 2
    /// The account's name, as large as the figures.
    static var nameFont: NSFont { .systemFont(ofSize: 13, weight: .medium) }
    /// Between the name and the figures.
    static let nameGap: CGFloat = 5
    /// The longest a name may be drawn: about 13 characters of an average Latin name at 13 pt ("Personal work" is 88 pt);
    /// a longer one is cut at this width with an ellipsis. Measured, not counted: wide letters and CJK fit fewer.
    public static let nameLimit: CGFloat = 92

    /// The width of the figures' column for what is shown: the widest figure it can hold ("100%" in the language shown),
    /// so the item does not change width while the numbers move. The figure sits at the column's start, close to the
    /// glyph or caption; what a two-digit figure leaves free is at the item's far end, where it reads as the space between
    /// items.
    public static func figuresWidth(_ shown: MenuBarContent.Shown) -> CGFloat {
        let widest = AccountFormat.percent(100)
        switch shown {
        case .glyph, .bars: return 0
        case .single: return ceil(measure(widest, figureFont))
        case .stacked: return ceil(measure(widest, stackedFont))
        }
    }

    /// The caption's column: as wide as the wider of the two, so a 5-hour and a weekly figure take the same room.
    static var captionWidth: CGFloat {
        ceil([AccountStrings.captionFiveHour, AccountStrings.captionWeek].map { measure($0, captionFont) }.max() ?? 0)
    }

    /// How far a caption starts before its column's end: each caption is right-aligned in the column, so both end the
    /// same distance before their figure.
    static func captionOffset(_ words: String) -> CGFloat { measure(words, captionFont) }

    /// What stands right of the glyph and the name, by what is shown; 0 for the glyph alone.
    public static func partWidth(_ shown: MenuBarContent.Shown) -> CGFloat {
        switch shown {
        case .glyph: 0
        case .single: captionWidth + captionGap + figuresWidth(shown)
        case .stacked: figuresWidth(shown)
        case let .bars(kinds): kinds.count == 1 ? captionWidth + captionGap + barWidth : barWidth
        }
    }

    /// The name as drawn: whole when it fits `nameLimit`, else cut at a character boundary with an ellipsis.
    public static func fit(name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard measure(trimmed, nameFont) > nameLimit else { return trimmed }
        var cut = trimmed
        while !cut.isEmpty {
            cut.removeLast()
            let candidate = cut.trimmingCharacters(in: .whitespaces) + "…"
            if measure(candidate, nameFont) <= nameLimit { return candidate }
        }
        return "…"
    }

    /// Without an active account the item is the glyph alone, whatever the display (its panel says how to start). The
    /// width follows what is shown and the name, never the figures.
    public static func width(_ content: MenuBarContent) -> CGFloat {
        guard content.hasActive else { return glyphBox }
        var w = glyphBox
        if let name = content.name { w += gap + ceil(measure(name, nameFont)) }
        let part = partWidth(content.shown)
        if part > 0 { w += (content.name == nil ? gap : nameGap) + part }
        return w
    }

    static func measure(_ text: String, _ font: NSFont) -> CGFloat { (text as NSString).size(withAttributes: [.font: font]).width }

    // MARK: drawing

    /// The item's image for this content. `dark` picks the warning colours when the image is not a template; the parts that
    /// do not warn are drawn in the bar's label colour at draw time.
    public static func image(_ content: MenuBarContent, dark: Bool) -> NSImage {
        let size = NSSize(width: width(content), height: height)
        let template = content.isTemplate
        let image = NSImage(size: size, flipped: true) { _ in
            draw(content, in: NSRect(origin: .zero, size: size), template: template, dark: dark)
            return true
        }
        image.isTemplate = template
        image.accessibilityDescription = content.accessibility
        return image
    }

    /// Draws the content: in black with alpha for a template, in `NSColor.labelColor` and the warning colours otherwise.
    static func draw(_ content: MenuBarContent, in rect: NSRect, template: Bool, dark: Bool) {
        let ink: NSColor = template ? .black : .labelColor
        let glyphRect = NSRect(x: rect.minX, y: rect.minY + (rect.height - glyphBox) / 2, width: glyphBox, height: glyphBox)
        let ringColor = template ? nil : warningColor(content.ringTone, dark: dark)
        func tone(_ kind: UsageWindowKind) -> NSColor? { template ? nil : warningColor(kind == .fiveHour ? content.fiveTone : content.weekTone, dark: dark) }
        func value(_ kind: UsageWindowKind) -> Double? { kind == .fiveHour ? content.fiveHour : content.weekly }
        // A login that is over: the whole ring in red, however little of the limit is used.
        let ringFill = content.loginEnded ? 1 : content.hasActive ? content.ringKind.flatMap(value).map { $0 / 100 } : nil
        glyph(in: glyphRect, fill: ringFill, ink: ink, accent: ringColor)
        guard content.hasActive else { return }
        var x = glyphRect.maxX + gap
        if let name = content.name {
            figure(name, font: nameFont, color: ink, in: NSRect(x: x, y: rect.minY, width: nameLimit, height: rect.height), centerY: rect.midY)
            x += ceil(measure(name, nameFont)) + nameGap
        }
        func caption(_ kind: UsageWindowKind) {
            let words = kind == .fiveHour ? AccountStrings.captionFiveHour : AccountStrings.captionWeek
            // At the column's end, next to its figure: the narrower caption leaves its room on the glyph's side, not as a
            // gap before the figure ("hf %63" beside "5sa %42").
            let start = x + captionWidth - captionOffset(words)
            figure(words, font: captionFont, color: ink.withAlphaComponent(template ? 0.62 : 0.66), in: NSRect(x: start, y: rect.minY, width: captionWidth, height: rect.height),
                   centerY: rect.midY + 0.5)
            x += captionWidth + captionGap
        }
        switch content.shown {
        case .glyph:
            break
        case let .single(kind):
            caption(kind)
            // The figure takes the worse tone of the two: the other window has nothing of its own to warn with.
            let column = NSRect(x: x, y: rect.minY, width: figuresWidth(content.shown), height: rect.height)
            figure(content.figures.first ?? "–", font: figureFont, color: ringColor ?? ink, in: column, centerY: rect.midY)
        case .stacked:
            let column = NSRect(x: x, y: rect.minY, width: figuresWidth(.stacked), height: rect.height)
            let line: CGFloat = 10
            figure(content.figures.first ?? "–", font: stackedFont, color: tone(.fiveHour) ?? ink, in: column, centerY: rect.midY - line / 2)
            figure(content.figures.dropFirst().first ?? "–", font: stackedFont, color: tone(.weekly) ?? ink, in: column, centerY: rect.midY + line / 2)
        case let .bars(kinds):
            if kinds.count == 1, let kind = kinds.first {
                caption(kind)
                bar(NSRect(x: x, y: rect.midY - barHeight / 2, width: barWidth, height: barHeight), value: value(kind), ink: ink, color: tone(kind))
            } else {
                let top = rect.midY - barGap / 2 - barHeight
                bar(NSRect(x: x, y: top, width: barWidth, height: barHeight), value: content.fiveHour, ink: ink, color: tone(.fiveHour))
                bar(NSRect(x: x, y: rect.midY + barGap / 2, width: barWidth, height: barHeight), value: content.weekly, ink: ink, color: tone(.weekly))
            }
        }
    }

    /// At the start of its column, next to the glyph; digits of equal width keep a two-digit figure from moving.
    static func figure(_ text: String, font: NSFont, color: NSColor, in column: NSRect, centerY: CGFloat) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (text as NSString).size(withAttributes: attributes)
        (text as NSString).draw(at: NSPoint(x: column.minX, y: (centerY - size.height / 2).rounded()), withAttributes: attributes)
    }

    static func bar(_ r: NSRect, value: Double?, ink: NSColor, color: NSColor?) {
        ink.withAlphaComponent(0.3).setFill()
        NSBezierPath(roundedRect: r, xRadius: r.height / 2, yRadius: r.height / 2).fill()
        guard let value else { return }
        let w = max(r.height, r.width * min(1, value / 100))
        (color ?? ink).setFill()
        NSBezierPath(roundedRect: NSRect(x: r.minX, y: r.minY, width: w, height: r.height), xRadius: r.height / 2, yRadius: r.height / 2).fill()
    }

    /// The ring's open part: the gauge starts at the lower left and runs clockwise over the top to the lower right.
    static let ringStart: CGFloat = 225, ringSweep: CGFloat = 270

    /// A person (head and shoulders) inside a gauge ring open at the bottom. The ring's lit part is `fill` (0…1) of it,
    /// with a dot where it ends; without a value the ring is evenly quiet. Drawn in a flipped `box`.
    public static func glyph(in box: NSRect, fill: Double?, ink: NSColor, accent: NSColor? = nil) {
        let s = box.width / 18
        let center = NSPoint(x: box.midX, y: box.midY + 0.3 * s)
        let radius = 7.3 * s
        func point(_ degrees: CGFloat) -> NSPoint {
            // Flipped: y grows downwards, so the angle is mirrored.
            let a = degrees * .pi / 180
            return NSPoint(x: center.x + radius * cos(a), y: center.y - radius * sin(a))
        }
        func arc(from a: CGFloat, to b: CGFloat) -> NSBezierPath {
            let path = NSBezierPath()
            path.appendArc(withCenter: center, radius: radius, startAngle: -a, endAngle: -b, clockwise: false)
            path.lineWidth = 1.6 * s
            path.lineCapStyle = .round
            return path
        }
        let end = ringStart - ringSweep
        ink.withAlphaComponent(fill == nil ? 0.55 : 0.32).setStroke()
        arc(from: ringStart, to: end).stroke()
        if let fill {
            let f = CGFloat(min(1, max(0, fill)))
            let stop = ringStart - ringSweep * f
            (accent ?? ink).setStroke()
            if f > 0.01 { arc(from: ringStart, to: stop).stroke() }
            (accent ?? ink).setFill()
            let p = point(stop)
            NSBezierPath(ovalIn: NSRect(x: p.x - 1.45 * s, y: p.y - 1.45 * s, width: 2.9 * s, height: 2.9 * s)).fill()
        }
        // Head and shoulders, set a little low so the ring's opening frames the shoulders.
        ink.setFill()
        let head = NSRect(x: center.x - 2.25 * s, y: center.y - 4.3 * s, width: 4.5 * s, height: 4.5 * s)
        NSBezierPath(ovalIn: head).fill()
        let shoulders = NSBezierPath()
        let base = center.y + 4.9 * s
        shoulders.move(to: NSPoint(x: center.x - 3.9 * s, y: base))
        shoulders.curve(to: NSPoint(x: center.x + 3.9 * s, y: base), controlPoint1: NSPoint(x: center.x - 3.9 * s, y: base - 4.4 * s),
                        controlPoint2: NSPoint(x: center.x + 3.9 * s, y: base - 4.4 * s))
        shoulders.close()
        shoulders.fill()
    }

    // MARK: pictures

    /// The item as the system would show it on a menu bar strip: a template tinted in the bar's label colour, the rest as
    /// drawn. For pictures made without a screen.
    public static func picture(_ content: MenuBarContent, dark: Bool, selected: Bool = false, scale: CGFloat = 2) -> CGImage? {
        let pad: CGFloat = 10
        let w = width(content) + 2 * pad, h = height + 4
        guard let ctx = CGContext(data: nil, width: Int(w * scale), height: Int(h * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)!
        let graphics = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        appearance.performAsCurrentDrawingAppearance {
            // The bar: a dark or light strip, as macOS draws it over a plain wallpaper.
            (dark ? NSColor(white: 0.12, alpha: 1) : NSColor(white: 0.94, alpha: 1)).setFill()
            NSRect(x: 0, y: 0, width: w, height: h).fill()
            if selected {
                (dark ? NSColor(white: 1, alpha: 0.18) : NSColor(white: 0, alpha: 0.12)).setFill()
                NSBezierPath(roundedRect: NSRect(x: pad - 5, y: 2, width: w - 2 * pad + 10, height: h - 4), xRadius: 6, yRadius: 6).fill()
            }
            let frame = NSRect(x: pad, y: 2, width: width(content), height: height)
            let layer = NSImage(size: frame.size, flipped: true) { _ in
                draw(content, in: NSRect(origin: .zero, size: frame.size), template: content.isTemplate, dark: dark)
                return true
            }
            if content.isTemplate {
                // The system tints a template with the bar's label colour.
                let tinted = NSImage(size: frame.size, flipped: false) { r in
                    layer.draw(in: r)
                    NSColor.labelColor.set()
                    r.fill(using: .sourceAtop)
                    return true
                }
                tinted.draw(in: frame)
            } else {
                layer.draw(in: frame)
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }
}
