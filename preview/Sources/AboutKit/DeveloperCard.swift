import AppKit

/// The developer's picture, or while there is none, a monogram on a woven disc in the theme's colours.
@MainActor
final class PortraitView: NSView {
    var style: AboutStyle { didSet { needsDisplay = true } }
    let monogram: String
    private let picture = AboutPortrait.image

    init(monogram: String, style: AboutStyle) {
        self.monogram = monogram
        self.style = style
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        setAccessibilityElement(picture != nil)
        setAccessibilityRole(.image)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let cg = NSGraphicsContext.current?.cgContext else { return }
        let r = bounds.insetBy(dx: 1, dy: 1), circle = CGPath(ellipseIn: r, transform: nil)
        cg.saveGState()
        cg.addPath(circle)
        cg.clip()
        if let picture {
            // Fills the circle, the middle of the picture in the middle.
            let s = picture.size, k = max(r.width / s.width, r.height / s.height)
            picture.draw(in: CGRect(x: r.midX - s.width * k / 2, y: r.midY - s.height * k / 2, width: s.width * k, height: s.height * k))
        } else {
            drawDisc(cg, r)
        }
        cg.restoreGState()
        // Rim: light from the top left.
        let rim = NSGradient(colors: [NSColor(white: 1, alpha: style.dark ? 0.55 : 0.9), NSColor(white: 1, alpha: 0.05), NSColor(white: style.dark ? 1 : 0, alpha: style.dark ? 0.22 : 0.12)])
        cg.saveGState()
        cg.addPath(circle)
        cg.setLineWidth(style.increasedContrast ? 2 : 1)
        cg.replacePathWithStrokedPath()
        cg.clip()
        rim?.draw(in: bounds, angle: -55)
        cg.restoreGState()
    }

    private func drawDisc(_ cg: CGContext, _ r: CGRect) {
        let a = style.accent.usingColorSpace(.sRGB) ?? style.accent, b = style.accent2.usingColorSpace(.sRGB) ?? style.accent2
        let deep = a.blended(withFraction: style.dark ? 0.55 : 0.35, of: .black) ?? a
        let lit = a.blended(withFraction: 0.18, of: b) ?? a
        NSGradient(colors: [lit, deep])?.draw(in: r, angle: -65)
        // A basket weave: rows of short plaits that lean one way, then the other.
        cg.setStrokeColor(NSColor(white: 1, alpha: style.increasedContrast ? 0 : 0.11).cgColor)
        cg.setLineWidth(1.6)
        cg.setLineCap(.round)
        let step: CGFloat = 6.5
        var row = 0
        var y = r.minY - step
        while y < r.maxY + step {
            var x = r.minX - step + (row % 2 == 0 ? 0 : step / 2)
            while x < r.maxX + step {
                if row % 2 == 0 { cg.move(to: CGPoint(x: x, y: y)); cg.addLine(to: CGPoint(x: x + 3.6, y: y + 3.6)) } else { cg.move(to: CGPoint(x: x + 3.6, y: y)); cg.addLine(to: CGPoint(x: x, y: y + 3.6)) }
                x += step
            }
            y += step * 0.72
            row += 1
        }
        cg.strokePath()
        // Light that falls in from the top left.
        if let light = NSGradient(colors: [NSColor(white: 1, alpha: 0.34), NSColor(white: 1, alpha: 0)]) {
            light.draw(fromCenter: CGPoint(x: r.minX + r.width * 0.3, y: r.minY + r.height * 0.22), radius: 0,
                       toCenter: CGPoint(x: r.minX + r.width * 0.3, y: r.minY + r.height * 0.22), radius: r.width * 0.75, options: [])
        }
        let font = AboutStyle.rounded(r.height * 0.36, .semibold)
        let shadow = NSShadow()
        shadow.shadowColor = NSColor(white: 0, alpha: 0.28)
        shadow.shadowOffset = CGSize(width: 0, height: -1)
        shadow.shadowBlurRadius = 2
        let text = NSAttributedString(string: monogram, attributes: [.font: font, .foregroundColor: NSColor(white: 1, alpha: 0.97), .kern: 0.5, .shadow: shadow])
        let s = text.size()
        text.draw(at: CGPoint(x: r.midX - s.width / 2 + 0.25, y: r.midY - s.height / 2 + 0.5))
    }
}

/// The developer, as a card of its own: picture, name, links, and the other work that is public.
@MainActor
final class DeveloperCard: NSView {
    var style: AboutStyle { didSet { apply() } }
    let person: AboutPerson
    let made: Label
    let portrait: PortraitView
    let name: Label
    let role: Label
    let links: [LinkControl]
    let caption: Label
    private let rule = NSView()
    let works: [(name: Label, summary: Label, links: [LinkControl])]
    private let rim = CAGradientLayer(), rimMask = CAShapeLayer()

    static let radius: CGFloat = 22

    init(person: AboutPerson, made: String, style: AboutStyle) {
        self.person = person
        self.style = style
        self.made = Label(made, font: AboutStyle.eyebrow)
        portrait = PortraitView(monogram: person.monogram, style: style)
        name = Label(person.name, font: AboutStyle.name, kern: -0.3)
        role = Label(person.role, font: AboutStyle.role)
        links = person.links.map { LinkControl($0, style: style) }
        caption = Label(AboutKitStrings.otherWork, font: AboutStyle.caption)
        works = person.works.map { w in (Label(w.name, font: AboutStyle.row), Label(w.summary, font: AboutStyle.small), w.links.map { LinkControl($0, style: style) }) }
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        portrait.setAccessibilityLabel(person.name)
        rule.wantsLayer = true
        for v in [portrait, self.made, name, role] as [NSView] { addSubview(v) }
        links.forEach { addSubview($0) }
        addSubview(rule)
        addSubview(caption)
        for w in works {
            addSubview(w.name)
            addSubview(w.summary)
            w.links.forEach { addSubview($0) }
        }
        rim.mask = rimMask
        layer?.addSublayer(rim)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(AboutKitStrings.developer)
        apply()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    var controls: [PageControl] { links + works.flatMap(\.links) }

    private func apply() {
        portrait.style = style
        made.paint(style.label3)
        name.paint(style.label)
        role.paint(style.label2)
        caption.paint(style.label3)
        for w in works { w.name.paint(style.label); w.summary.paint(style.label2) }
        controls.forEach { $0.style = style }
        rule.layer?.backgroundColor = style.hairline.cgColor
        rim.colors = style.cardRim
        layer?.shadowColor = style.cardShadow.cgColor
        layer?.shadowOpacity = 1
        layer?.shadowRadius = style.dark ? 18 : 14
        layer?.shadowOffset = CGSize(width: 0, height: -6)
        needsDisplay = true
        needsLayout = true
    }

    /// Where everything goes at one width, and how tall that makes the card.
    struct Plan {
        var portrait = CGRect.zero, made = CGRect.zero, name = CGRect.zero, role = CGRect.zero, rule = CGRect.zero, caption = CGRect.zero
        var links: [CGRect] = []
        var works: [(name: CGRect, summary: CGRect, links: [CGRect])] = []
        var height: CGFloat = 0
    }

    /// Where the line over the name has to end: the cat lies on the card's top edge there. nil: as far as the card goes.
    var madeEnd: CGFloat? { didSet { if madeEnd != oldValue { needsLayout = true } } }

    static let pad: CGFloat = 20
    /// Where the lines beside the picture start.
    var madeStart: CGFloat { Self.pad + 70 + 16 }

    /// The card's lines at `width`. Wide, every work is one row: name, what it is, links on the right. When the links do
    /// not fit beside what it is, that goes on a line of its own under the name; when they do not fit beside the name
    /// either, they go under it as well. The person's links wrap the same way.
    func plan(width w: CGFloat, madeEnd: CGFloat?) -> Plan {
        let pad = Self.pad
        var p = Plan()
        p.portrait = CGRect(x: pad, y: 22, width: 70, height: 70)
        let x = madeStart, column = max(40, w - x - pad)
        let madeWidth = max(40, min(madeEnd ?? (w - pad), w - pad) - x)
        p.made = CGRect(x: x, y: 18, width: madeWidth, height: made.fit(width: madeWidth).height)
        p.name = CGRect(x: x, y: p.made.maxY, width: column, height: name.fit(width: column).height)
        p.role = CGRect(x: x, y: p.name.maxY - 1, width: column, height: role.fit(width: column).height)
        // Links: their text lines up with the name; the plates reach 8 pt past it on both sides. One that does not fit
        // beside the picture at all puts them all under it, from the card's edge.
        let beside = links.allSatisfy { x - 8 + $0.fittingWidth <= w - pad + 8 }
        let left = beside ? x - 8 : pad - 8
        var lx = left, ly = beside ? p.role.maxY + 6 : max(p.role.maxY, p.portrait.maxY) + 8
        for l in links {
            if lx > left, lx + l.fittingWidth > w - pad + 8 { lx = left; ly += 26 }
            p.links.append(CGRect(x: lx, y: ly, width: l.fittingWidth, height: 24))
            lx += l.fittingWidth + 4
        }
        let top = max(124, (p.links.last?.maxY ?? p.role.maxY) + 16, p.portrait.maxY + 16)
        p.rule = CGRect(x: pad, y: top, width: w - 2 * pad, height: 1)
        p.caption = CGRect(x: pad, y: top + 10, width: w - 2 * pad, height: caption.fit().height)
        var y = top + 28
        for work in works {
            let ns = work.name.fit(), ss = work.summary.fit()
            let linksWidth = work.links.reduce(CGFloat(0)) { $0 + $1.fittingWidth } + CGFloat(max(0, work.links.count - 1)) * 2
            let linksLeft = w - pad + 8 - linksWidth
            let nameFrame = CGRect(x: pad, y: y + (24 - ns.height) / 2, width: ns.width, height: ns.height)
            var summary: CGRect, linksY = y, next: CGFloat
            if nameFrame.maxX + 4 + ss.width + 8 <= linksLeft + 8 {
                // One row.
                summary = CGRect(x: nameFrame.maxX + 4, y: y + (24 - ss.height) / 2 + 0.5, width: ss.width, height: ss.height)
                next = y + 30
            } else {
                let sh = work.summary.fit(width: w - 2 * pad).height
                // Under the row of the name and the links' plates.
                summary = CGRect(x: pad, y: y + 24, width: min(ss.width, w - 2 * pad), height: sh)
                next = summary.maxY + 8
                if nameFrame.maxX + 8 > linksLeft + 8 {
                    // Not even beside the name: the links get a line of their own under what it is.
                    linksY = summary.maxY + 2
                    next = linksY + 30
                }
            }
            var frames: [CGRect] = []
            if linksY == y {
                var rx = w - pad + 8
                for l in work.links.reversed() {
                    rx -= l.fittingWidth
                    frames.insert(CGRect(x: rx, y: y, width: l.fittingWidth, height: 24), at: 0)
                    rx -= 2
                }
            } else {
                var rx = pad - 8
                for l in work.links {
                    frames.append(CGRect(x: rx, y: linksY, width: l.fittingWidth, height: 24))
                    rx += l.fittingWidth + 2
                }
            }
            p.works.append((nameFrame, summary, frames))
            y = next
        }
        p.height = y + 8
        return p
    }

    /// Height for a width.
    func height(width: CGFloat, madeEnd: CGFloat?) -> CGFloat { plan(width: width, madeEnd: madeEnd).height }

    override func layout() {
        super.layout()
        let p = plan(width: bounds.width, madeEnd: madeEnd)
        portrait.frame = p.portrait
        made.frame = p.made
        name.frame = p.name
        role.frame = p.role
        zip(links, p.links).forEach { $0.frame = $1 }
        let px = 1 / (window?.backingScaleFactor ?? 2)
        rule.frame = CGRect(x: p.rule.minX, y: p.rule.minY, width: p.rule.width, height: px)
        caption.frame = p.caption
        for (work, f) in zip(works, p.works) {
            work.name.frame = f.name
            work.summary.frame = f.summary
            zip(work.links, f.links).forEach { $0.frame = $1 }
        }
        let path = CGPath(roundedRect: bounds, cornerWidth: Self.radius, cornerHeight: Self.radius, transform: nil)
        layer?.shadowPath = path
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        rim.frame = bounds
        rim.startPoint = CGPoint(x: 0, y: 0)
        rim.endPoint = CGPoint(x: 1, y: 1)
        rim.locations = [0, 0.55, 1]
        rimMask.frame = bounds
        rimMask.path = CGPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerWidth: Self.radius - 0.5, cornerHeight: Self.radius - 0.5, transform: nil)
        rimMask.fillColor = nil
        rimMask.strokeColor = NSColor.white.cgColor
        rimMask.lineWidth = style.increasedContrast ? 1.5 : 1
        CATransaction.commit()
    }

    override func draw(_ dirtyRect: NSRect) {
        style.card.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: Self.radius, yRadius: Self.radius).fill()
    }

    override func accessibilityChildren() -> [Any]? {
        var out: [Any] = [made, name, role]
        if AboutPortrait.image != nil { out.insert(portrait, at: 1) }
        out += links
        out.append(caption)
        for w in works { out += [w.name, w.summary] + w.links }
        return out
    }
}
