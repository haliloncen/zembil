import AppKit
import NotchKit

/// The top of the page: the basket let down on its rope from the top edge, the name it brought, and the creatures around it.
@MainActor
final class AboutHero: NSView {
    var style: AboutStyle { didSet { apply() } }
    let content: AboutContent

    /// Back to front. Each group moves a little with the pointer, the far ones more.
    let sky = FlipView(), hanging = FlipView(), title = FlipView()
    private let glow = CAGradientLayer(), warm = CAGradientLayer()
    /// The light's layers, and the masks that fade them out towards the page's sides and its top (`fadesEdges`).
    private let skyLight = CALayer(), skyFrame = CALayer(), sideFade = CAGradientLayer(), topFade = CAGradientLayer()
    /// Hosted in a page with a ground of its own (the settings window): the light fades out before the page's edges, so
    /// that it never ends in a hard rectangle there. Alone (a surface of its own), it fills the page as designed.
    var fadesEdges = false { didSet { if fadesEdges != oldValue { needsLayout = true } } }
    /// How far in from the sides and the top the light fades out.
    static let edgeFade: CGFloat = 56
    let basket = MascotFigureView(kind: .zembil, scale: 3.1)
    let bat = MascotFigureView(kind: .bat, scale: 2.3)
    let flame = MascotFigureView(kind: .flame, scale: 1.5)
    let wordmark: Label
    let tagline: Label
    let summary: Label
    let chip: VersionChip
    /// "Check for Updates…", when it was last done, and the switch (docs/v2/updates.md); only while `showsUpdates`.
    let updates: UpdateRows
    var showsUpdates = false { didSet { if showsUpdates != oldValue { updates.isHidden = !showsUpdates; needsLayout = true } } }
    let projectLinks: [LinkControl]

    init(content: AboutContent, version: AboutVersion, style: AboutStyle) {
        self.content = content
        self.style = style
        wordmark = Label(content.name, font: AboutStyle.wordmark, kern: -0.8)
        tagline = Label(content.tagline, font: AboutStyle.tagline, kern: -0.1)
        summary = Label(content.summary, font: AboutStyle.summary)
        chip = VersionChip(version, style: style)
        updates = UpdateRows(update: AboutUpdate(), style: style)
        updates.isHidden = true
        projectLinks = content.projectLinks.map { LinkControl($0, style: style) }
        super.init(frame: .zero)
        // Centred also when a long language wraps them.
        tagline.alignment = .center
        summary.alignment = .center
        for g in [sky, hanging, title] {
            g.wantsLayer = true
            addSubview(g)
        }
        glow.type = .radial
        warm.type = .radial
        sky.layer?.addSublayer(skyFrame)
        skyFrame.addSublayer(skyLight)
        skyLight.addSublayer(glow)
        skyLight.addSublayer(warm)
        sideFade.startPoint = CGPoint(x: 0, y: 0.5)
        sideFade.endPoint = CGPoint(x: 1, y: 0.5)
        topFade.startPoint = CGPoint(x: 0.5, y: 0)
        topFade.endPoint = CGPoint(x: 0.5, y: 1)
        for fade in [sideFade, topFade] { fade.colors = [NSColor.clear.cgColor, NSColor.black.cgColor, NSColor.black.cgColor, NSColor.clear.cgColor] }
        hanging.addSubview(bat)
        hanging.addSubview(basket)
        for v in [wordmark, flame, tagline, summary, chip, updates] as [NSView] { title.addSubview(v) }
        projectLinks.forEach { title.addSubview($0) }
        wordmark.setAccessibilityLabel(content.name)
        apply()
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    override var isFlipped: Bool { true }

    var figures: [MascotFigureView] { [basket, bat, flame] }
    var controls: [PageControl] { [chip] + (showsUpdates ? updates.controls : []) + projectLinks }

    static func height(links: Bool) -> CGFloat { links ? 362 : 336 }
    /// Between the version chip and the update rows.
    static let updatesGap: CGFloat = 10

    /// The widest thing centred over the card's top edge: the chip, or the update rows under it.
    func centreWidth(pageWidth w: CGFloat) -> CGFloat { showsUpdates ? max(chip.fittingWidth, updates.lineWidth(w - 64)) : chip.fittingWidth }

    /// The height at a width: the designed one, plus the lines the tagline and the summary take when they wrap (a long
    /// language in a narrow panel). Their room is the width less 32 pt on each side.
    func height(width w: CGFloat) -> CGFloat {
        let room = w - 64
        let wrapped = tagline.fit(width: room).height - tagline.fit().height + summary.fit(width: room).height - summary.fit().height
        return Self.height(links: !projectLinks.isEmpty) + max(0, wrapped) + (showsUpdates ? Self.updatesGap + updates.height(width: room) : 0)
    }

    private func apply() {
        wordmark.paint(style.label)
        tagline.paint(style.label)
        summary.paint(style.label2)
        controls.forEach { $0.style = style }
        updates.style = style
        glow.colors = style.glow
        glow.locations = style.glow.count == 3 ? [0, 0.45, 1] : nil
        warm.colors = style.warm
        // On a light ground the cream rope is lost: a thin dark edge around the basket and its rope. The art stays as it is.
        basket.shadow = style.dark ? nil : {
            let edge = NSShadow()
            edge.shadowColor = NSColor(rgb: 0x5A3510).withAlphaComponent(style.increasedContrast ? 0.9 : 0.62)
            edge.shadowOffset = .zero
            edge.shadowBlurRadius = 1.2
            return edge
        }()
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let w = bounds.width, mid = (w / 2).rounded()
        for g in [sky, hanging, title] { g.frame = bounds }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        skyFrame.frame = bounds
        skyLight.frame = bounds
        if fadesEdges, w > 0, bounds.height > 0 {
            let side = min(0.45, Self.edgeFade / w), top = min(0.45, Self.edgeFade / bounds.height)
            sideFade.frame = bounds
            sideFade.locations = [0, NSNumber(value: Double(side)), NSNumber(value: Double(1 - side)), 1]
            // The top fades in (the light comes from above the page); the bottom stays as the light ends by itself.
            topFade.frame = bounds
            topFade.locations = [0, NSNumber(value: Double(top)), 1, 1]
            skyLight.mask = sideFade
            skyFrame.mask = topFade
        } else {
            skyLight.mask = nil
            skyFrame.mask = nil
        }
        // Light that falls from above along the rope, in the theme's colours.
        glow.frame = CGRect(x: mid - 330, y: -300, width: 660, height: 640)
        glow.startPoint = CGPoint(x: 0.5, y: 0.5)
        glow.endPoint = CGPoint(x: 1, y: 1)
        warm.frame = CGRect(x: mid - 120, y: 46, width: 240, height: 170)
        warm.startPoint = CGPoint(x: 0.5, y: 0.5)
        warm.endPoint = CGPoint(x: 1, y: 1)
        CATransaction.commit()

        // The basket hangs from the top edge on its rope; the art draws the rope up to 30 units above its support.
        basket.frame = CGRect(x: mid - 120, y: 0, width: 240, height: 210)
        basket.place(at: CGPoint(x: 120, y: 62), onDark: style.dark)
        // The bat hangs beside it from the same edge, as it hangs from the notch.
        bat.frame = CGRect(x: mid - 128 - 60, y: 0, width: 120, height: 100)
        bat.place(at: CGPoint(x: 60, y: 0), onDark: style.dark)
        placeName(centeredAt: mid, baseline: 226)
        let ts = tagline.fit(width: w - 64)
        tagline.frame = CGRect(x: mid - ts.width / 2, y: 226 + 17, width: ts.width, height: ts.height)
        let ss = summary.fit(width: w - 64)
        summary.frame = CGRect(x: mid - ss.width / 2, y: tagline.frame.maxY + 2, width: ss.width, height: ss.height)
        let cw = chip.fittingWidth
        chip.frame = CGRect(x: mid - cw / 2, y: summary.frame.maxY + 14, width: cw, height: 26)
        var below = chip.frame.maxY
        if showsUpdates {
            updates.frame = CGRect(x: 32, y: below + Self.updatesGap, width: w - 64, height: updates.height(width: w - 64))
            below = updates.frame.maxY
        }
        placeLinks(centeredAt: mid, y: below + 6)
    }

    /// The name, with the flame standing after it like a cursor.
    private func placeName(centeredAt mid: CGFloat, baseline: CGFloat) {
        let ws = wordmark.fit(), flameRoom: CGFloat = 30
        let x0 = (mid - (ws.width + flameRoom) / 2).rounded()
        wordmark.frame = CGRect(x: x0, y: baseline - wordmark.font!.ascender - 1, width: ws.width, height: ws.height)
        flame.frame = CGRect(x: x0 + ws.width - 30, y: baseline - 80, width: 80, height: 96)
        flame.place(at: CGPoint(x: 40 + flameRoom / 2 + 2, y: 80 + 1), onDark: style.dark)
    }

    private func placeLinks(centeredAt mid: CGFloat, y: CGFloat) {
        let lw = projectLinks.reduce(CGFloat(0)) { $0 + $1.fittingWidth } + CGFloat(max(0, projectLinks.count - 1)) * 8
        var lx = mid - lw / 2
        for l in projectLinks {
            l.frame = CGRect(x: lx, y: y, width: l.fittingWidth, height: 24)
            lx = l.frame.maxX + 8
        }
    }

    /// Top of the capitals of the name, in this view: where something that falls out of the basket lands.
    var wordmarkTop: (y: CGFloat, from: CGFloat, to: CGFloat) {
        let f = wordmark.frame, font = wordmark.font!
        let baseline = f.minY + font.ascender + 1
        return (baseline - font.capHeight, f.minX + 4, f.maxX - 6)
    }
}

/// A group of views laid out from the top left, as everything on the page.
final class FlipView: NSView {
    override var isFlipped: Bool { true }
}
