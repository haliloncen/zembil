import AppKit
import PanelKit

/// The glass of the card, the list and the capsule. On screen it is the system's Liquid Glass; with Reduce Transparency a
/// solid body; in pictures made without a screen (the system draws glass only on screen) a drawn stand-in with the same
/// light and rim, so the pictures show the design.
@MainActor
final class GlassSurface: NSView {
    enum Mode: Equatable { case glass, solid, still }
    private var glass: NSGlassEffectView?
    private let fill = CALayer()
    private let shine = CAGradientLayer()
    private let rim = CAGradientLayer()
    private let rimMask = CAShapeLayer()
    private(set) var mode: Mode = .glass
    private var style: CardStyle?
    /// How much of the theme lies in the glass: more for a large surface over text.
    var tintAlpha: CGFloat = 0.55
    var cornerRadius: CGFloat = 20 { didSet { needsLayout = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for l in [fill, shine, rim] as [CALayer] {
            l.actions = ["position": NSNull(), "bounds": NSNull(), "contents": NSNull(), "cornerRadius": NSNull(), "backgroundColor": NSNull()]
            layer?.addSublayer(l)
        }
        fill.cornerCurve = .continuous
        shine.cornerCurve = .continuous
        rim.mask = rimMask
        rimMask.fillColor = nil
        rimMask.strokeColor = NSColor.black.cgColor
        rimMask.lineWidth = 1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    func apply(_ style: CardStyle, still: Bool) {
        self.style = style
        let m: Mode = still ? .still : CardAccessibility.reduceTransparency ? .solid : .glass
        if m != mode || (m == .glass && glass == nil) {
            mode = m
            if m == .glass {
                let g = NSGlassEffectView()
                g.style = .regular
                g.frame = bounds
                g.autoresizingMask = [.width, .height]
                addSubview(g)
                glass = g
            } else {
                glass?.removeFromSuperview()
                glass = nil
            }
        }
        let bg = NSColor(hex: style.theme.background)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        switch mode {
        case .glass:
            glass?.tintColor = bg.withAlphaComponent(tintAlpha)
            fill.backgroundColor = nil
            shine.isHidden = true
            rim.isHidden = true
        case .solid:
            fill.backgroundColor = (bg.blended(withFraction: style.dark ? 0.08 : 0.04, of: style.dark ? .white : .black) ?? bg).cgColor
            shine.isHidden = true
            rim.isHidden = false
        case .still:
            fill.backgroundColor = (bg.blended(withFraction: style.dark ? 0.09 : 0.42, of: .white) ?? bg).withAlphaComponent(0.97).cgColor
            shine.isHidden = false
            rim.isHidden = false
        }
        shine.colors = [NSColor(white: 1, alpha: style.dark ? 0.07 : 0.35).cgColor, NSColor(white: 1, alpha: 0).cgColor]
        shine.startPoint = CGPoint(x: 0.5, y: 0)
        shine.endPoint = CGPoint(x: 0.5, y: 0.5)
        let a: CGFloat = style.contrast ? 1.4 : 1
        rim.colors = [NSColor(white: 1, alpha: min(1, (style.dark ? 0.42 : 0.95) * a)).cgColor,
                      NSColor(white: 1, alpha: style.dark ? 0.10 : 0.45).cgColor,
                      NSColor(white: style.dark ? 1 : 0, alpha: style.dark ? 0.05 : 0.06).cgColor,
                      NSColor(white: 1, alpha: style.dark ? 0.22 : 0.7).cgColor]
        rim.locations = [0, 0.26, 0.6, 1]
        rim.startPoint = CGPoint(x: 0.3, y: 0)
        rim.endPoint = CGPoint(x: 0.7, y: 1)
        CATransaction.commit()
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glass?.cornerRadius = cornerRadius
        for l in [fill, shine, rim] as [CALayer] { l.frame = bounds; l.cornerRadius = cornerRadius }
        rimMask.frame = bounds
        rimMask.path = CGPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerWidth: cornerRadius - 0.5, cornerHeight: cornerRadius - 0.5, transform: nil)
        CATransaction.commit()
    }
}

/// A header control that can shorten to its symbol where the words do not fit (`CardHeader`); its tooltip and VoiceOver
/// then say the words.
@MainActor
protocol Shortening: NSView {
    var isShort: Bool { get set }
    /// Its width as a symbol; the same as in words when it has none.
    var shortWidth: CGFloat { get }
}

/// A capsule button of design B (`.pb`): a quiet fill, or the bright primary one; an optional key hint after the title.
@MainActor
final class PillButton: NSView, Shortening {
    var title: String { didSet { invalidateIntrinsicContentSize(); needsDisplay = true; setAccessibilityLabel(title) } }
    var key: String?
    /// The key that does the same, for the tooltip only.
    var tipKey: String? { didSet { paintTip() } }
    var symbol: String?
    var isShort = false {
        didSet {
            guard isShort != oldValue else { return }
            invalidateIntrinsicContentSize()
            needsDisplay = true
            paintTip()
        }
    }
    var isPrimary: Bool { didSet { needsDisplay = true } }
    var isEnabled = true { didSet { needsDisplay = true; setAccessibilityEnabled(isEnabled) } }
    var height: CGFloat = 28
    var fontSize: CGFloat = 12.5
    var action: (() -> Void)?
    var style: CardStyle? { didSet { needsDisplay = true } }
    let name: String
    private var hover = false, pressed = false

    init(_ name: String, title: String, key: String? = nil, primary: Bool = false) {
        self.name = name
        self.title = title
        self.key = key
        isPrimary = primary
        super.init(frame: .zero)
        wantsLayer = true
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func accessibilityPerformPress() -> Bool { fire(); return true }

    private var font: NSFont { .systemFont(ofSize: fontSize, weight: isPrimary ? .semibold : .medium) }

    private func paintTip() {
        toolTip = isShort || tipKey != nil ? [title, key ?? tipKey].compactMap(\.self).joined(separator: "  ") : nil
    }

    var shortWidth: CGFloat { symbol == nil ? wordsWidth : height }
    override var intrinsicContentSize: NSSize { NSSize(width: isShort ? shortWidth : wordsWidth, height: height) }

    private var wordsWidth: CGFloat {
        var w = (title as NSString).size(withAttributes: [.font: font]).width + 24
        if let key { w += (key as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: fontSize - 1, weight: .medium)]).width + 6 }
        return ceil(w)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseEntered(with _: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with _: NSEvent) { hover = false; needsDisplay = true }
    override func mouseDown(with _: NSEvent) { guard isEnabled else { return }; pressed = true; needsDisplay = true }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        pressed = false
        needsDisplay = true
        if inside { fire() }
    }

    func fire() { if isEnabled { action?() } }

    override func draw(_: NSRect) {
        guard let style else { return }
        let r = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: r, xRadius: r.height / 2, yRadius: r.height / 2)
        let fill: NSColor = isPrimary ? style.primaryFill : (hover || pressed ? style.fill2 : style.fill)
        (pressed ? fill.blended(withFraction: 0.12, of: style.dark ? .black : .white) ?? fill : fill).setFill()
        path.fill()
        let ink = isPrimary ? style.primaryText : style.label
        let alpha: CGFloat = isEnabled ? 1 : 0.4
        if isShort, let symbol {
            NSImage.drawSymbol(symbol, ink.withAlphaComponent(ink.alphaComponent * alpha), in: bounds)
            return
        }
        let t = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: ink.withAlphaComponent(ink.alphaComponent * alpha)])
        var k: NSAttributedString?
        if let key {
            k = NSAttributedString(string: key, attributes: [.font: NSFont.systemFont(ofSize: fontSize - 1, weight: .medium), .foregroundColor: ink.withAlphaComponent(0.55 * alpha)])
        }
        let w = t.size().width + (k.map { $0.size().width + 6 } ?? 0)
        var x = (bounds.width - w) / 2
        let y = (bounds.height - t.size().height) / 2
        t.draw(at: CGPoint(x: x, y: y))
        x += t.size().width + 6
        if let k { k.draw(at: CGPoint(x: x, y: y + (t.size().height - k.size().height) / 2)) }
    }
}

/// A round icon button (`.ib`): close, and the like.
@MainActor
final class IconButton: NSView {
    let name: String
    var symbol: String { didSet { needsDisplay = true } }
    var action: (() -> Void)?
    var style: CardStyle? { didSet { needsDisplay = true } }
    /// A toggle (the header's "wrap lines"): on, it sits in a lens of glass; nil for a plain button. VoiceOver hears a
    /// button whose label says what a press does (`set(label:)`), and hears the new label after a press.
    var isOn: Bool? { didSet { needsDisplay = true } }
    private var hover = false

    init(_ name: String, symbol: String, label: String) {
        self.name = name
        self.symbol = symbol
        super.init(frame: NSRect(x: 0, y: 0, width: 28, height: 28))
        wantsLayer = true
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(label)
        toolTip = label
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: 28, height: 28) }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func accessibilityPerformPress() -> Bool { action?(); return true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with _: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with _: NSEvent) { hover = false; needsDisplay = true }
    override func mouseDown(with _: NSEvent) {}
    override func mouseUp(with event: NSEvent) { if bounds.contains(convert(event.locationInWindow, from: nil)) { action?() } }

    /// The label says what a press does; VoiceOver reads it, the tooltip adds the key that does the same.
    func set(label: String, key: String? = nil) {
        let changed = accessibilityLabel() != label
        setAccessibilityLabel(label)
        toolTip = key.map { "\(label)  \($0)" } ?? label
        // VoiceOver says the new label after a press, so the change is heard as well as seen.
        if changed, window != nil { NSAccessibility.post(element: self, notification: .titleChanged) }
    }

    override func draw(_: NSRect) {
        guard let style else { return }
        if isOn == true {
            // The selected segment's lens (`SegmentPill`): a light glass drop with a soft shadow.
            let lens = NSBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2))
            NSGraphicsContext.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = NSColor(white: 0, alpha: style.dark ? 0.22 : 0.13)
            shadow.shadowBlurRadius = 4
            shadow.shadowOffset = NSSize(width: 0, height: -1)
            shadow.set()
            (style.dark ? NSColor(white: 1, alpha: hover ? 0.22 : 0.17) : NSColor(white: 1, alpha: hover ? 0.95 : 0.85)).setFill()
            lens.fill()
            NSGraphicsContext.restoreGraphicsState()
        } else if hover {
            style.fill.setFill()
            NSBezierPath(ovalIn: bounds).fill()
        }
        NSImage.drawSymbol(symbol, hover || isOn == true ? style.label : style.label2, in: bounds)
    }
}

/// Two choices in one capsule (`.seg2`): Markdown and tables show "View" or "Source".
@MainActor
final class SegmentPill: NSView, Shortening, NSViewToolTipOwner {
    let name: String
    let titles: [String]
    let symbols: [String]
    var isShort = false { didSet { if isShort != oldValue { invalidateIntrinsicContentSize(); needsDisplay = true; needsLayout = true } } }
    var selected = 0 { didSet { needsDisplay = true } }
    var onChange: ((Int) -> Void)?
    var style: CardStyle? { didSet { needsDisplay = true } }
    private let font = NSFont.systemFont(ofSize: 12, weight: .medium)

    init(_ name: String, titles: [String], symbols: [String]) {
        self.name = name
        self.titles = titles
        self.symbols = symbols
        super.init(frame: .zero)
        wantsLayer = true
        setAccessibilityElement(true)
        setAccessibilityRole(.radioGroup)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    private var widths: [CGFloat] {
        isShort ? symbols.map { _ in 30 } : titles.map { ceil(($0 as NSString).size(withAttributes: [.font: font]).width) + 20 }
    }
    var shortWidth: CGFloat { 4 + 30 * CGFloat(symbols.count) }
    override var intrinsicContentSize: NSSize { NSSize(width: widths.reduce(4, +), height: 28) }

    /// Each half where it is drawn.
    private var halves: [CGRect] {
        var x: CGFloat = 2
        return widths.map { w in
            defer { x += w }
            return CGRect(x: x, y: 2, width: w, height: 24)
        }
    }

    // As symbols, each half says its word under the pointer.
    override func layout() {
        super.layout()
        removeAllToolTips()
        if isShort { halves.forEach { addToolTip($0, owner: self, userData: nil) } }
    }

    func view(_: NSView, stringForToolTip _: NSView.ToolTipTag, point: NSPoint, userData _: UnsafeMutableRawPointer?) -> String {
        zip(titles, halves).first { point.x < $1.maxX }?.0 ?? titles.last ?? ""
    }

    /// VoiceOver finds a radio button per half, named by its word.
    override func accessibilityChildren() -> [Any]? {
        zip(titles, halves).enumerated().map { i, half in
            let e = SegmentElement()
            e.setAccessibilityRole(.radioButton)
            e.setAccessibilityLabel(half.0)
            e.setAccessibilityValue(i == selected ? 1 : 0)
            e.setAccessibilityParent(self)
            e.setAccessibilityFrameInParentSpace(isFlipped ? CGRect(x: half.1.minX, y: bounds.height - half.1.maxY, width: half.1.width, height: half.1.height) : half.1)
            e.onPress = { [weak self] in self?.select(i) }
            return e
        }
    }

    /// The accessibility client asks on the main thread, as for every element of the app.
    private final class SegmentElement: NSAccessibilityElement {
        var onPress: (() -> Void)?
        override func accessibilityPerformPress() -> Bool { onPress?(); return onPress != nil }
    }

    override func mouseDown(with _: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        let x = convert(event.locationInWindow, from: nil).x - 2
        var edge: CGFloat = 0
        for (i, w) in widths.enumerated() {
            edge += w
            if x < edge { select(i); return }
        }
    }

    func select(_ i: Int) {
        guard i != selected, titles.indices.contains(i) else { return }
        selected = i
        onChange?(i)
    }

    override func draw(_: NSRect) {
        guard let style else { return }
        style.fill.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
        var x: CGFloat = 2
        for (i, w) in widths.enumerated() {
            let r = CGRect(x: x, y: 2, width: w, height: bounds.height - 4)
            if i == selected {
                let lens = NSBezierPath(roundedRect: r, xRadius: r.height / 2, yRadius: r.height / 2)
                NSGraphicsContext.saveGraphicsState()
                let shadow = NSShadow()
                shadow.shadowColor = NSColor(white: 0, alpha: style.dark ? 0.22 : 0.13)
                shadow.shadowBlurRadius = 4
                shadow.shadowOffset = NSSize(width: 0, height: -1)
                shadow.set()
                (style.dark ? NSColor(white: 1, alpha: 0.17) : NSColor(white: 1, alpha: 0.85)).setFill()
                lens.fill()
                NSGraphicsContext.restoreGraphicsState()
            }
            x += w
            if isShort {
                NSImage.drawSymbol(symbols[i], i == selected ? style.label : style.label2, in: r)
                continue
            }
            let t = NSAttributedString(string: titles[i], attributes: [.font: font, .foregroundColor: i == selected ? style.label : style.label2])
            t.draw(at: CGPoint(x: r.midX - t.size().width / 2, y: r.midY - t.size().height / 2))
        }
    }
}

extension NSImage {
    /// A symbol of a header button, centred in `rect`.
    @MainActor static func drawSymbol(_ name: String, _ color: NSColor, in rect: CGRect) {
        let config = NSImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)?.tinted(color) else { return }
        let s = image.size
        image.draw(in: CGRect(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2, width: s.width, height: s.height))
    }

    /// A template symbol in one colour.
    func tinted(_ color: NSColor) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            self.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        image.isTemplate = false
        return image
    }
}

/// The edge of the card and of the list: a hairline, mint while they hold the keys. A view above all the others, so
/// neither the glass nor the body covers it (a sublayer of the card's own layer ends up under the subviews' layers).
@MainActor
final class KeyRing: NSView {
    var cornerRadius: CGFloat = 20 { didSet { layer?.cornerRadius = cornerRadius } }
    var color: NSColor = .clear { didSet { layer?.borderColor = color.cgColor } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.borderWidth = 1
        layer?.cornerCurve = .continuous
        layer?.cornerRadius = cornerRadius
        layer?.actions = ["borderColor": NSNull(), "position": NSNull(), "bounds": NSNull()]
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_: NSPoint) -> NSView? { nil }

    /// Mint with the keys; otherwise a hairline that light cards on a light sheet need.
    static func color(keys: Bool, _ style: CardStyle) -> NSColor {
        keys ? style.mint.withAlphaComponent(style.contrast ? 0.9 : 0.6)
            : NSColor(white: style.dark ? 1 : 0, alpha: style.contrast ? 0.35 : style.dark ? 0.08 : 0.09)
    }
}
