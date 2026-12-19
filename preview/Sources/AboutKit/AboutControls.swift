import AppKit

/// Something on the page that does a thing: reached by Tab, pressed by a click, Return or Space, read by VoiceOver.
/// A click does not take the keyboard; only Tab shows the ring.
@MainActor
class PageControl: NSView {
    var style: AboutStyle { didSet { needsDisplay = true } }
    var action: (() -> Void)?
    /// Tab and ⇧Tab: the page decides where the keyboard goes next (the panel's own key view loop does not know the page).
    var onTab: ((PageControl, Bool) -> Void)?
    private(set) var isHovered = false
    private(set) var isPressed = false
    var cornerRadius: CGFloat { bounds.height / 2 }
    private var tracking: NSTrackingArea?

    init(style: AboutStyle) {
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        setAccessibilityElement(true)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var focusRingMaskBounds: NSRect { bounds }
    override func drawFocusRingMask() { NSBezierPath(roundedRect: bounds, xRadius: cornerRadius, yRadius: cornerRadius).fill() }

    var hasFocus: Bool { window?.firstResponder === self }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let t = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect, .cursorUpdate], owner: self, userInfo: nil)
        addTrackingArea(t)
        tracking = t
    }

    override func cursorUpdate(with event: NSEvent) { NSCursor.pointingHand.set() }
    override func mouseEntered(with event: NSEvent) { setHovered(true) }
    override func mouseExited(with event: NSEvent) { setHovered(false) }

    func setHovered(_ on: Bool) {
        guard on != isHovered else { return }
        isHovered = on
        needsDisplay = true
        hoverChanged()
    }

    func hoverChanged() {}

    override func mouseDown(with event: NSEvent) {
        isPressed = true
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        isPressed = false
        needsDisplay = true
        if bounds.contains(convert(event.locationInWindow, from: nil)) { activate() }
    }

    override func keyDown(with event: NSEvent) {
        let plain = event.modifierFlags.intersection([.command, .control, .option]).isEmpty
        switch event.keyCode {
        case 36 where plain, 76 where plain, 49 where plain: activate()
        case 48 where plain:
            let forward = !event.modifierFlags.contains(.shift)
            if let onTab { onTab(self, forward) } else if forward { window?.selectKeyView(following: self) } else { window?.selectKeyView(preceding: self) }
        default: super.keyDown(with: event)
        }
    }

    func activate() { action?() }

    override func accessibilityPerformPress() -> Bool { activate(); return true }

    /// The capsule under a hovered or pressed control, and the ring of the keyboard.
    func drawPlate(_ rect: CGRect? = nil) {
        let r = rect ?? bounds
        let path = NSBezierPath(roundedRect: r.insetBy(dx: 1, dy: 1), xRadius: min(cornerRadius, r.height / 2) - 1, yRadius: min(cornerRadius, r.height / 2) - 1)
        if isPressed {
            style.hover.withAlphaComponent(style.hover.alphaComponent * 1.6).setFill()
            path.fill()
        } else if isHovered {
            style.hover.setFill()
            path.fill()
        }
        if hasFocus {
            style.accent.setStroke()
            path.lineWidth = 2
            path.stroke()
        }
    }

    static func symbol(_ name: String, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight).applying(.init(paletteColors: [color]))
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(config)
    }
}

/// A place on the web: its name and a small arrow out.
@MainActor
final class LinkControl: PageControl {
    let link: AboutLink
    var font = AboutStyle.link

    init(_ link: AboutLink, style: AboutStyle) {
        self.link = link
        super.init(style: style)
        setAccessibilityRole(.link)
        setAccessibilityLabel(link.spoken)
        setAccessibilityValue(link.url.absoluteString)
        action = { [link] in AboutLinks.open(link.url) }
    }

    private var text: NSAttributedString { NSAttributedString(string: link.title, attributes: [.font: font, .foregroundColor: style.accent]) }
    var fittingWidth: CGFloat { ceil(text.size().width) + 8 + 5 + 9 + 8 }

    override func draw(_ dirtyRect: NSRect) {
        drawPlate()
        let t = text, s = t.size()
        t.draw(at: CGPoint(x: 8, y: (bounds.height - s.height) / 2))
        if let arrow = Self.symbol("arrow.up.right", font.pointSize * 0.62, .bold, style.accent) {
            let a = arrow.size
            arrow.draw(in: CGRect(x: 8 + ceil(s.width) + 4, y: (bounds.height - a.height) / 2 - 0.5, width: a.width, height: a.height))
        }
    }
}

/// Version and build. A click copies them, with the macOS version, for a bug report.
@MainActor
final class VersionChip: PageControl {
    let version: AboutVersion
    var onCopy: ((String) -> Void)?
    private(set) var copied = false
    private var reset: Timer?

    init(_ version: AboutVersion, style: AboutStyle) {
        self.version = version
        super.init(style: style)
        setAccessibilityRole(.button)
        setAccessibilityLabel(version.spoken)
        setAccessibilityHelp(AboutKitStrings.copiesVersion)
        action = { [weak self] in self?.copy() }
    }

    private var text: NSAttributedString {
        NSAttributedString(string: copied ? AboutKitStrings.copied : version.label, attributes: [.font: AboutStyle.chip, .foregroundColor: copied ? style.accent : style.label2])
    }
    var fittingWidth: CGFloat {
        let wide = max(NSAttributedString(string: version.label, attributes: [.font: AboutStyle.chip]).size().width,
                       NSAttributedString(string: AboutKitStrings.copied, attributes: [.font: AboutStyle.chip]).size().width)
        return ceil(wide) + 14 + 18 + 12
    }

    func copy() {
        AboutLinks.copy(version.report)
        onCopy?(version.report)
        swap(copied: true)
        reset?.invalidate()
        let t = Timer(timeInterval: 1.6, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.swap(copied: false) } }
        RunLoop.main.add(t, forMode: .common)
        reset = t
        NSAccessibility.post(element: self, notification: .announcementRequested,
                             userInfo: [.announcement: AboutKitStrings.copied, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    private func swap(copied: Bool) {
        self.copied = copied
        // A cross-fade, with Reduce Motion as well.
        let fade = CATransition()
        fade.type = .fade
        fade.duration = 0.18
        layer?.add(fade, forKey: "swap")
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 0.5, dy: 0.5)
        let capsule = NSBezierPath(roundedRect: r, xRadius: r.height / 2, yRadius: r.height / 2)
        (isHovered || isPressed ? style.hover : style.well).setFill()
        capsule.fill()
        style.wellRim.setStroke()
        capsule.lineWidth = style.increasedContrast ? 1 : 0.5
        capsule.stroke()
        if hasFocus {
            style.accent.setStroke()
            let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: bounds.height / 2 - 1, yRadius: bounds.height / 2 - 1)
            ring.lineWidth = 2
            ring.stroke()
        }
        let t = text, s = t.size()
        let symbolName = copied ? "checkmark" : "doc.on.doc"
        let glyph = Self.symbol(symbolName, 10, .semibold, copied ? style.accent : style.label3)
        let total = ceil(s.width) + 6 + 12
        let x = (bounds.width - total) / 2
        t.draw(at: CGPoint(x: x, y: (bounds.height - s.height) / 2))
        if let glyph {
            let g = glyph.size
            glyph.draw(in: CGRect(x: x + ceil(s.width) + 6 + (12 - g.width) / 2, y: (bounds.height - g.height) / 2, width: g.width, height: g.height))
        }
    }
}

/// A quiet line that opens into a list.
@MainActor
final class DisclosureLine: PageControl {
    let title: String, detail: String
    var isOpen = false { didSet { needsDisplay = true; setAccessibilityExpanded(isOpen) } }

    init(title: String, detail: String, style: AboutStyle) {
        self.title = title
        self.detail = detail
        super.init(style: style)
        setAccessibilityRole(.disclosureTriangle)
        setAccessibilityLabel("\(title): \(detail)")
        setAccessibilityExpanded(false)
    }

    private var titleText: NSAttributedString {
        NSAttributedString(string: title, attributes: [.font: AboutStyle.smallStrong, .foregroundColor: isHovered ? style.label : style.label2])
    }
    private func detailText(centred: Bool = false) -> NSAttributedString {
        var attributes: [NSAttributedString.Key: Any] = [.font: AboutStyle.small, .foregroundColor: isHovered ? style.label2 : style.label3]
        if centred {
            let p = NSMutableParagraphStyle()
            p.alignment = .center
            attributes[.paragraphStyle] = p
        }
        return NSAttributedString(string: detail, attributes: attributes)
    }
    private var text: NSAttributedString {
        let t = NSMutableAttributedString(attributedString: titleText)
        t.append(NSAttributedString(string: "  ·  " + detail, attributes: [.font: AboutStyle.small, .foregroundColor: isHovered ? style.label2 : style.label3]))
        return t
    }

    var fittingWidth: CGFloat { ceil(text.size().width) + 12 + 6 + 10 + 12 }

    /// The title and the detail on one line when they fit in `width`; otherwise the title with its chevron over the
    /// detail, which wraps as it needs.
    func isOneLine(width: CGFloat) -> Bool { fittingWidth <= width }

    func height(width: CGFloat) -> CGFloat {
        guard !isOneLine(width: width) else { return 28 }
        return 6 + ceil(titleText.size().height) + 2 + detailHeight(width: width) + 7
    }

    private func detailHeight(width: CGFloat) -> CGFloat {
        ceil(detailText(centred: true).boundingRect(with: CGSize(width: width - 24, height: 1000), options: [.usesLineFragmentOrigin]).height)
    }

    override func draw(_ dirtyRect: NSRect) {
        drawPlate()
        let chevron = Self.symbol(isOpen ? "chevron.up" : "chevron.down", 9, .semibold, isHovered ? style.label2 : style.label3)
        func drawChevron(after x: CGFloat, middle y: CGFloat) {
            guard let chevron else { return }
            let c = chevron.size
            chevron.draw(in: CGRect(x: x + 6, y: y - c.height / 2, width: c.width, height: c.height))
        }
        if isOneLine(width: bounds.width) {
            let t = text, s = t.size()
            let x = (bounds.width - (ceil(s.width) + 6 + 10)) / 2
            t.draw(at: CGPoint(x: x, y: (bounds.height - s.height) / 2))
            drawChevron(after: x + ceil(s.width), middle: bounds.height / 2)
        } else {
            let t = titleText, s = t.size()
            let x = (bounds.width - (ceil(s.width) + 6 + 10)) / 2
            t.draw(at: CGPoint(x: x, y: 6))
            drawChevron(after: x + ceil(s.width), middle: 6 + s.height / 2)
            detailText(centred: true).draw(with: CGRect(x: 12, y: 6 + ceil(s.height) + 2, width: bounds.width - 24, height: detailHeight(width: bounds.width)),
                                           options: [.usesLineFragmentOrigin])
        }
    }
}

/// One credit: name and what it does, licence and holder. A click shows the licence text.
@MainActor
final class CreditRow: PageControl {
    let credit: AboutCredit
    var isOpen = false { didSet { needsDisplay = true; setAccessibilityExpanded(isOpen) } }
    override var cornerRadius: CGFloat { 12 }

    init(_ credit: AboutCredit, style: AboutStyle) {
        self.credit = credit
        super.init(style: style)
        setAccessibilityRole(.disclosureTriangle)
        let notice = credit.notice
        // Without its licence file (a build without the resources) the row has only the name and what it does.
        setAccessibilityLabel(notice.map { AboutKitStrings.credit(credit.name, role: credit.role, licence: $0.licence, holder: $0.holder) }
            ?? [credit.name, credit.role].joined(separator: ", "))
        setAccessibilityHelp(AboutKitStrings.showsLicence)
        setAccessibilityExpanded(false)
    }

    /// The row's height at a width: one line for the name and what it does when both fit before the chevron (as designed);
    /// otherwise what it does goes on lines of its own under the name, as many as it needs.
    func height(width: CGFloat) -> CGFloat { 46 + roleDrop(width: width) }

    private var nameText: NSAttributedString { NSAttributedString(string: credit.name, attributes: [.font: AboutStyle.row, .foregroundColor: style.label]) }
    private var roleText: NSAttributedString { NSAttributedString(string: credit.role, attributes: [.font: AboutStyle.small, .foregroundColor: style.label2]) }
    /// Room for text: 12 pt in from the left, the chevron and its margin on the right.
    private static func room(_ width: CGFloat) -> CGFloat { width - 12 - 34 }

    /// How far the licence line moves down because what the work does has lines of its own; 0 when it fits beside the name.
    private func roleDrop(width: CGFloat) -> CGFloat {
        let room = Self.room(width)
        guard ceil(nameText.size().width) + 8 + ceil(roleText.size().width) > room else { return 0 }
        return ceil(roleText.boundingRect(with: CGSize(width: room, height: 1000), options: [.usesLineFragmentOrigin]).height) + 1
    }

    override func draw(_ dirtyRect: NSRect) {
        drawPlate()
        let x: CGFloat = 12
        let name = nameText
        let ns = name.size()
        name.draw(at: CGPoint(x: x, y: 7))
        let role = roleText, drop = roleDrop(width: bounds.width)
        if drop == 0 {
            role.draw(at: CGPoint(x: x + ceil(ns.width) + 8, y: 7 + (ns.height - role.size().height) / 2 + 0.5))
        } else {
            role.draw(with: CGRect(x: x, y: 7 + ceil(ns.height), width: Self.room(bounds.width), height: drop), options: [.usesLineFragmentOrigin])
        }
        if let notice = credit.notice {
            let tag = NSAttributedString(string: notice.licence, attributes: [.font: AboutStyle.caption, .foregroundColor: style.label2])
            let ts = tag.size()
            let pill = CGRect(x: x, y: 27 + drop, width: ceil(ts.width) + 10, height: 15)
            let p = NSBezierPath(roundedRect: pill.insetBy(dx: 0.5, dy: 0.5), xRadius: 4, yRadius: 4)
            style.wellRim.setStroke()
            p.lineWidth = 1
            p.stroke()
            tag.draw(at: CGPoint(x: pill.minX + 5, y: pill.minY + (pill.height - ts.height) / 2))
            NSAttributedString(string: notice.holder, attributes: [.font: AboutStyle.small, .foregroundColor: style.label3])
                .draw(at: CGPoint(x: pill.maxX + 7, y: 26.5 + drop))
        }
        if let chevron = Self.symbol(isOpen ? "chevron.up" : "chevron.down", 9, .semibold, style.label3) {
            let c = chevron.size
            chevron.draw(in: CGRect(x: bounds.width - 14 - c.width, y: (bounds.height - c.height) / 2, width: c.width, height: c.height))
        }
    }
}
