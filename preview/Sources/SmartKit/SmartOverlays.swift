// What ⌘ draws over the terminal: a quiet mark under the target and one glass chip with the resolved path.
// Neither takes a click, neither touches the engine's grid, and nothing moves while nothing changes.
import AppKit

public struct SmartTheme: Equatable, Sendable {
    public var dark: Bool
    public init(dark: Bool) { self.dark = dark }
    public static let dark = SmartTheme(dark: true)
    public static let light = SmartTheme(dark: false)

    /// Zembil's mint on dark themes, a deeper teal that keeps its contrast on light ones.
    var accent: NSColor { dark ? NSColor(srgbRed: 0.384, green: 0.902, blue: 0.776, alpha: 1) : NSColor(srgbRed: 0.0, green: 0.50, blue: 0.42, alpha: 1) }
    var local: NSColor { dark ? NSColor(srgbRed: 1.0, green: 0.70, blue: 0.36, alpha: 1) : NSColor(srgbRed: 0.72, green: 0.38, blue: 0.0, alpha: 1) }
    var appearance: NSAppearance? { NSAppearance(named: dark ? .darkAqua : .aqua) }

    /// Text that steps back (the folder before a name, the chip's hint, the app in the link question) and still reads:
    /// about 6:1 on the chip in both themes (SmartKitTests measure it), full label strength with Increase Contrast.
    func quietText(strong: Bool) -> NSColor {
        if strong { return dark ? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.9) : NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.88) }
        return dark ? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.64) : NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.62)
    }

    /// The chip's drawn stand-in for glass (pictures without a window server).
    var chipStandIn: NSColor { dark ? NSColor(srgbRed: 0.16, green: 0.16, blue: 0.18, alpha: 0.86) : NSColor(srgbRed: 0.97, green: 0.97, blue: 0.98, alpha: 0.9) }
}

/// Tint and underline over cells. Never animates: it is there or it is not.
@MainActor
final class MarkView: NSView {
    override var isFlipped: Bool { false }
    override func hitTest(_: NSPoint) -> NSView? { nil }
    private(set) var frames: [NSRect] = []
    var theme = SmartTheme.dark { didSet { if theme != oldValue { let f = frames; frames = []; show(f) } } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        setAccessibilityElement(false)
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError() }

    func show(_ rects: [NSRect]) {
        guard rects != frames else { return }
        frames = rects
        let strong = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.sublayers = rects.flatMap { r -> [CALayer] in
            let tint = CALayer(), line = CALayer()
            tint.frame = r.insetBy(dx: -2, dy: 1)
            tint.cornerRadius = 4
            tint.backgroundColor = theme.accent.withAlphaComponent(theme.dark ? (strong ? 0.22 : 0.13) : (strong ? 0.20 : 0.12)).cgColor
            let thickness: CGFloat = strong ? 2 : 1.5
            line.frame = NSRect(x: r.minX, y: r.minY + 1, width: r.width, height: thickness)
            line.cornerRadius = thickness / 2
            line.backgroundColor = theme.accent.cgColor
            return [tint, line]
        }
        CATransaction.commit()
    }
}

/// The glass capsule that says where a target leads: the full path (home as ~), the line, what a click does.
@MainActor
final class ChipView: NSView {
    struct Content: Equatable {
        enum Icon: String { case file = "doc.text", folder = "folder", app = "app.dashed", image = "photo", web = "globe", done = "checkmark.circle", remote = "network", refused = "hand.raised" }
        var icon: Icon
        var local = false
        /// Shown dimmer, then the name in full strength.
        var lead = ""
        var name = ""
        var badge: String?
        var hint = ""
        var accessibility = ""
    }

    /// Pictures without a window server draw a stand-in instead of the system glass, which needs one.
    static var drawsStandIn = false
    /// Tests: Increase Contrast without changing the system setting.
    static var increaseContrastOverride: Bool?

    private let glass = NSGlassEffectView()
    private let standIn = CALayer()
    private let box = NSView()
    private let icon = NSImageView()
    let localField = NSTextField(labelWithString: "")
    let leadField = NSTextField(labelWithString: "")
    let nameField = NSTextField(labelWithString: "")
    let badge = NSTextField(labelWithString: "")
    let hint = NSTextField(labelWithString: "")
    private(set) var content: Content?
    var theme = SmartTheme.dark { didSet { if theme != oldValue { restyle() } } }
    static let height: CGFloat = 24

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        glass.style = .regular
        glass.cornerRadius = Self.height / 2
        standIn.cornerRadius = Self.height / 2
        standIn.cornerCurve = .continuous
        standIn.borderWidth = 0.5
        // The folder gives way from its start, so the part next to the name stays; the name only as a last resort.
        for (field, mode) in [(localField, NSLineBreakMode.byClipping), (leadField, .byTruncatingHead), (nameField, .byTruncatingMiddle), (badge, .byClipping), (hint, .byTruncatingTail)] {
            field.lineBreakMode = mode
            field.maximumNumberOfLines = 1
            field.cell?.truncatesLastVisibleLine = true
        }
        badge.wantsLayer = true
        badge.layer?.cornerRadius = 5
        badge.alignment = .center
        // Cut at its start, the folder keeps its end against the name.
        leadField.alignment = .right
        icon.imageScaling = .scaleProportionallyDown
        [icon, localField, leadField, nameField, badge, hint].forEach(box.addSubview)
        glass.contentView = box
        addSubview(glass)
        alphaValue = 0
        isHidden = true
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        restyle()
    }

    @available(*, unavailable) required init?(coder _: NSCoder) { fatalError() }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    private func restyle() {
        appearance = theme.appearance
        standIn.backgroundColor = theme.chipStandIn.cgColor
        standIn.borderColor = (theme.dark ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.10)).cgColor
        if let content { fill(content) }
    }

    /// Sets the text and returns the width it needs.
    @discardableResult
    func fill(_ content: Content) -> CGFloat {
        self.content = content
        let strong = Self.increaseContrastOverride ?? NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        let quiet = theme.quietText(strong: strong)
        localField.isHidden = !content.local
        localField.stringValue = content.local ? SmartKitStrings.local : ""
        localField.font = .systemFont(ofSize: 11.5, weight: .semibold)
        localField.textColor = theme.local
        leadField.stringValue = content.lead
        leadField.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        leadField.textColor = quiet
        nameField.stringValue = content.name
        nameField.font = .monospacedSystemFont(ofSize: 11.5, weight: .semibold)
        nameField.textColor = .labelColor
        badge.stringValue = content.badge ?? ""
        badge.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        badge.textColor = .labelColor
        badge.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(theme.dark ? 0.12 : 0.08).cgColor
        // Alone, the hint is the message and reads a little heavier.
        hint.stringValue = content.hint
        hint.font = .systemFont(ofSize: 11.5, weight: isHintAlone ? .medium : .regular)
        hint.textColor = quiet
        let symbol = NSImage(systemSymbolName: content.icon.rawValue, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 12, weight: .medium))
        icon.image = symbol
        icon.contentTintColor = content.icon == .refused ? theme.local : theme.accent
        setAccessibilityLabel(content.accessibility)
        needsLayout = true
        return idealWidth
    }

    private var isHintAlone: Bool { content.map { $0.lead.isEmpty && $0.name.isEmpty && !$0.local && $0.badge == nil } ?? true }

    /// Widths of the parts, in their order; zero for a part that is not shown.
    struct Parts: Equatable {
        var local: CGFloat = 0, lead: CGFloat = 0, name: CGFloat = 0, badge: CGFloat = 0, hint: CGFloat = 0
        var text: CGFloat { local + (local > 0 ? 4 : 0) + lead + name }
    }

    static let start: CGFloat = 8 + 15 + 6, end: CGFloat = 10, textInset: CGFloat = 2

    private func width(_ field: NSTextField) -> CGFloat { field.stringValue.isEmpty ? 0 : ceil(field.intrinsicContentSize.width) }

    var natural: Parts {
        Parts(local: width(localField), lead: width(leadField), name: width(nameField), badge: content?.badge == nil ? 0 : width(badge) + 10, hint: width(hint))
    }

    static func span(_ p: Parts) -> CGFloat {
        var w = start + p.text
        if p.badge > 0 { w += (p.text > 0 ? 6 : 0) + p.badge }
        if p.hint > 0 { w += (p.text + p.badge > 0 ? 8 : 0) + p.hint }
        return w + end
    }

    var idealWidth: CGFloat { Self.span(natural) }

    /// What gives way when the chip is narrower than it would like: the hint first, then the folder before the name,
    /// cut at its start. The name and the line badge stay whole while anything else can give.
    func fit(_ width: CGFloat) -> Parts {
        var p = natural
        var over = Self.span(p) - width
        guard over > 0 else { return p }
        if p.text + p.badge == 0 {
            p.hint = max(0, p.hint - over)
            return p
        }
        if p.hint > 0 {
            let without = Parts(local: p.local, lead: p.lead, name: p.name, badge: p.badge)
            over -= Self.span(p) - Self.span(without)
            p = without
        }
        guard over > 0 else { return p }
        let cut = min(p.lead, over)
        p.lead -= cut
        over -= cut
        // A sliver of a folder says nothing: then none at all.
        if p.lead > 0, p.lead < 28 { over -= p.lead; p.lead = 0 }
        guard over > 0 else { return p }
        p.name = max(24, p.name - over)
        return p
    }

    override func layout() {
        super.layout()
        glass.frame = bounds
        standIn.frame = bounds
        box.frame = bounds
        let mid = (bounds.height / 2).rounded()
        icon.frame = NSRect(x: 8, y: mid - 7.5, width: 15, height: 15)
        let p = fit(bounds.width)
        var x = Self.start
        // Widths are the text's; a label draws its text 2 pt inside its frame, so each frame reaches 2 pt further on both
        // sides (without that the name would be cut by a hair). The badge is a box of its own.
        func put(_ field: NSTextField, _ width: CGFloat, gap: CGFloat = 0) {
            field.isHidden = width == 0
            guard width > 0 else { field.frame = NSRect(x: x, y: mid, width: 0, height: 0); return }
            x += gap
            if field === badge {
                field.frame = NSRect(x: x, y: mid - 8, width: width, height: 16)
            } else {
                let h = ceil(field.intrinsicContentSize.height)
                field.frame = NSRect(x: x - Self.textInset, y: mid - h / 2, width: width + Self.textInset * 2, height: h)
            }
            x += width
        }
        put(localField, p.local)
        put(leadField, p.lead, gap: p.local > 0 ? 4 : 0)
        put(nameField, p.name)
        put(badge, p.badge, gap: p.text > 0 ? 6 : 0)
        put(hint, p.hint, gap: p.text + p.badge > 0 ? 8 : 0)
    }

    func present(_ visible: Bool) {
        if Self.drawsStandIn {
            if standIn.superlayer == nil { layer?.insertSublayer(standIn, at: 0) }
            glass.isHidden = false
        }
        guard visible != (!isHidden && alphaValue > 0.5) else { return }
        if visible { isHidden = false }
        let duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0.1 : 0.14
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().alphaValue = visible ? 1 : 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { if let self, self.alphaValue < 0.01 { self.isHidden = true } }
        }
    }

    /// For pictures: shown at once, no fade.
    func showNow() {
        if Self.drawsStandIn, standIn.superlayer == nil { layer?.insertSublayer(standIn, at: 0) }
        isHidden = false
        alphaValue = 1
    }

    /// Gone at once, also in the middle of a fade (the pointer moved off what it spoke about).
    func hideNow() {
        layer?.removeAllAnimations()
        alphaValue = 0
        isHidden = true
    }
}
