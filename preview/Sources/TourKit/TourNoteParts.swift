import AppKit
import QuartzCore

/// A quiet text button that never takes the keyboard: the terminal keeps it while the user clicks "Later".
final class NoteButton: NSView {
    var title: String { didSet { if title != oldValue { invalidateIntrinsicContentSize(); needsDisplay = true; setAccessibilityLabel(title) } } }
    var action: (() -> Void)?
    var color = NSColor.secondaryLabelColor { didSet { needsDisplay = true } }
    var hoverColor = NSColor.labelColor { didSet { needsDisplay = true } }
    var wash = NSColor(white: 1, alpha: 0.1) { didSet { needsDisplay = true } }
    var emphasized = false { didSet { needsDisplay = true } }
    private var hovering = false { didSet { if hovering != oldValue { needsDisplay = true } } }
    private var pressing = false { didSet { if pressing != oldValue { needsDisplay = true } } }
    private var tracking: NSTrackingArea?

    nonisolated static let height: CGFloat = 22

    init(title: String) {
        self.title = title
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var acceptsFirstResponder: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func accessibilityPerformPress() -> Bool { action?(); return true }

    private var font: NSFont { .systemFont(ofSize: 11, weight: emphasized ? .semibold : .medium) }
    private var attributes: [NSAttributedString.Key: Any] { [.font: font, .foregroundColor: hovering || pressing ? hoverColor : color] }

    override var intrinsicContentSize: NSSize {
        NSSize(width: ceil((title as NSString).size(withAttributes: [.font: font]).width) + 14, height: Self.height)
    }

    override func draw(_ dirtyRect: NSRect) {
        if hovering || pressing {
            wash.withAlphaComponent(wash.alphaComponent * (pressing ? 1.6 : 1)).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
        }
        let text = title as NSString, size = text.size(withAttributes: attributes)
        text.draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2), withAttributes: attributes)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
    override func mouseDown(with event: NSEvent) { pressing = true }
    override func mouseDragged(with event: NSEvent) { pressing = bounds.contains(convert(event.locationInWindow, from: nil)) }
    override func mouseUp(with event: NSEvent) {
        let inside = bounds.contains(convert(event.locationInWindow, from: nil))
        pressing = false
        if inside { action?() }
    }
}

/// A rounded fill or rim that sets its layer in `updateLayer`, so that AppKit cannot lose it when the view joins a window.
final class PaintedLayerView: NSView {
    var fill: NSColor? { didSet { needsDisplay = true } }
    var border: NSColor? { didSet { needsDisplay = true } }
    var borderWidth: CGFloat = 0 { didSet { needsDisplay = true } }
    var radius: CGFloat = 0 { didSet { needsDisplay = true } }
    var shadowOpacity: Float = 0 { didSet { needsDisplay = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var wantsUpdateLayer: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateLayer() {
        guard let layer else { return }
        layer.backgroundColor = fill?.cgColor
        layer.borderColor = border?.cgColor
        layer.borderWidth = borderWidth
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        layer.shadowColor = NSColor.black.cgColor
        layer.shadowOpacity = shadowOpacity
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: -4)
    }
}

/// The quiet progress row: one dot per task. Done dots are filled, the current one wears a ring.
final class DotsView: NSView {
    nonisolated static let pitch: CGFloat = 9.5, size: CGFloat = 5, ring: CGFloat = 10
    private var marks: [CALayer] = []
    private let halo = CALayer()
    private(set) var dots: [TourGuide.Dot] = []
    var accent = NSColor.systemTeal
    var faint = NSColor.tertiaryLabelColor

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        halo.borderWidth = 1.2
        halo.cornerRadius = Self.ring / 2
        halo.bounds = CGRect(x: 0, y: 0, width: Self.ring, height: Self.ring)
        layer?.addSublayer(halo)
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    static func width(for count: Int) -> CGFloat { count == 0 ? 0 : CGFloat(count - 1) * pitch + ring }
    override var intrinsicContentSize: NSSize { NSSize(width: Self.width(for: dots.count), height: Self.ring) }

    /// `pop`: the dot that was just done springs.
    func show(_ new: [TourGuide.Dot], pop: Int?, animated: Bool, reduceMotion: Bool) {
        let fresh = new.count != marks.count
        dots = new
        while marks.count < new.count {
            let dot = CALayer()
            dot.bounds = CGRect(x: 0, y: 0, width: Self.size, height: Self.size)
            dot.cornerRadius = Self.size / 2
            layer?.addSublayer(dot)
            marks.append(dot)
        }
        while marks.count > new.count { marks.removeLast().removeFromSuperlayer() }
        CATransaction.begin()
        CATransaction.setDisableActions(!animated || fresh)
        CATransaction.setAnimationDuration(0.3)
        for (i, dot) in marks.enumerated() {
            dot.position = CGPoint(x: Self.ring / 2 + CGFloat(i) * Self.pitch, y: Self.ring / 2)
            dot.backgroundColor = (new[i] == .todo ? faint : accent).cgColor
        }
        if let current = new.firstIndex(of: .current) {
            halo.position = CGPoint(x: Self.ring / 2 + CGFloat(current) * Self.pitch, y: Self.ring / 2)
            halo.borderColor = accent.withAlphaComponent(0.45).cgColor
            halo.opacity = 1
        } else {
            halo.opacity = 0
        }
        CATransaction.commit()
        if let pop, marks.indices.contains(pop), animated, !reduceMotion {
            let spring = CASpringAnimation(keyPath: "transform.scale")
            spring.fromValue = 1.9
            spring.toValue = 1
            spring.mass = 1
            spring.stiffness = 320
            spring.damping = 14
            spring.duration = spring.settlingDuration
            marks[pop].add(spring, forKey: "pop")
        }
        invalidateIntrinsicContentSize()
    }
}

/// The ring before the title that turns into a check when the task is done.
final class CheckView: NSView {
    private let badge = CALayer()
    private let ring = CAShapeLayer()
    private let tick = CAShapeLayer()
    nonisolated static let size: CGFloat = 14

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        let box = CGRect(x: 0.75, y: 0.75, width: Self.size - 1.5, height: Self.size - 1.5)
        ring.path = CGPath(ellipseIn: box, transform: nil)
        ring.lineWidth = 1.4
        ring.frame = CGRect(x: 0, y: 0, width: Self.size, height: Self.size)
        let path = CGMutablePath()
        // y down (the view is flipped): the short arm, then the long one.
        path.move(to: CGPoint(x: 4.1, y: 7.3))
        path.addLine(to: CGPoint(x: 6.2, y: 9.4))
        path.addLine(to: CGPoint(x: 10, y: 5))
        tick.path = path
        tick.lineWidth = 1.7
        tick.lineCap = .round
        tick.lineJoin = .round
        tick.fillColor = nil
        tick.frame = ring.frame
        tick.strokeEnd = 0
        // Its own layer, so that it can spring around its middle.
        badge.bounds = ring.frame
        badge.position = CGPoint(x: Self.size / 2, y: Self.size / 2)
        badge.addSublayer(ring)
        badge.addSublayer(tick)
        layer?.addSublayer(badge)
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    private(set) var isDone = false

    func set(done: Bool, accent: NSColor, mark: NSColor, animated: Bool, reduceMotion: Bool) {
        let changed = done != isDone
        isDone = done
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ring.strokeColor = accent.cgColor
        tick.strokeColor = mark.cgColor
        ring.fillColor = done ? accent.cgColor : NSColor.clear.cgColor
        tick.strokeEnd = done ? 1 : 0
        CATransaction.commit()
        guard changed, done, animated else { return }
        let fill = CABasicAnimation(keyPath: "fillColor")
        fill.fromValue = NSColor.clear.cgColor
        fill.duration = 0.18
        ring.add(fill, forKey: "fill")
        let draw = CABasicAnimation(keyPath: "strokeEnd")
        draw.fromValue = 0
        // In the layer's own time, so that a held clock (the demo's frames) sees the same delay.
        draw.beginTime = tick.convertTime(CACurrentMediaTime(), from: nil) + (reduceMotion ? 0 : 0.08)
        draw.duration = reduceMotion ? 0.01 : 0.3
        draw.timingFunction = CAMediaTimingFunction(name: .easeOut)
        draw.fillMode = .backwards
        tick.add(draw, forKey: "draw")
        guard !reduceMotion else { return }
        let pop = CASpringAnimation(keyPath: "transform.scale")
        pop.fromValue = 0.72
        pop.toValue = 1
        pop.stiffness = 300
        pop.damping = 15
        pop.duration = pop.settlingDuration
        badge.add(pop, forKey: "pop")
    }
}

/// Text with keys drawn as small caps: "Press ⌘T" shows ⌘T on a key.
enum KeyCaps {
    /// Keys the notes mention, longest first so that "⌘T" wins over "⌘".
    static func tokens(keyLabel: String) -> [String] {
        Array(Set(["⌘T", "⌘D", "⌘,", keyLabel].filter { !$0.isEmpty })).sorted { $0.count > $1.count }
    }

    static func text(_ string: String, keys: [String], font: NSFont, color: NSColor, look: TourLook) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = 1.5
        let base: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: paragraph]
        let out = NSMutableAttributedString()
        var rest = Substring(string)
        while !rest.isEmpty {
            let hit = keys.compactMap { key in rest.range(of: key).map { ($0, key) } }.min { $0.0.lowerBound < $1.0.lowerBound }
            guard let (range, key) = hit else {
                out.append(NSAttributedString(string: String(rest), attributes: base))
                break
            }
            out.append(NSAttributedString(string: String(rest[rest.startIndex ..< range.lowerBound]), attributes: base))
            out.append(cap(key, font: font, look: look, base: base))
            rest = rest[range.upperBound...]
        }
        return out
    }

    private static func cap(_ key: String, font: NSFont, look: TourLook, base: [NSAttributedString.Key: Any]) -> NSAttributedString {
        let capFont = NSFont.systemFont(ofSize: font.pointSize - 1.5, weight: .medium)
        let label = look.label, fill = look.keycapFill, rim = look.keycapRim
        let attributes: [NSAttributedString.Key: Any] = [.font: capFont, .foregroundColor: label]
        let textSize = (key as NSString).size(withAttributes: attributes)
        let size = NSSize(width: ceil(textSize.width) + 9, height: ceil(font.capHeight) + 8)
        let image = NSImage(size: size, flipped: false) { rect in
            let box = rect.insetBy(dx: 0.5, dy: 0.5)
            let path = NSBezierPath(roundedRect: box, xRadius: 4, yRadius: 4)
            fill.setFill()
            path.fill()
            rim.setStroke()
            path.lineWidth = 0.75
            path.stroke()
            (key as NSString).draw(at: NSPoint(x: (rect.width - textSize.width) / 2, y: (rect.height - textSize.height) / 2 + 0.5), withAttributes: attributes)
            return true
        }
        let attachment = NSTextAttachment()
        attachment.image = image
        attachment.bounds = CGRect(x: 0, y: (font.capHeight - size.height) / 2, width: size.width, height: size.height)
        let text = NSMutableAttributedString(attachment: attachment)
        text.addAttributes(base, range: NSRange(location: 0, length: text.length))
        return text
    }
}
