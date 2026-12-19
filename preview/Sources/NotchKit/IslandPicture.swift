import AppKit

/// The island and the capsule drawn without the window server, for pictures on a locked Mac: no window is ever ordered in,
/// the layers are rendered into a bitmap. Glass does not render this way: a plate of its tint stands in for it.
@MainActor
public enum IslandPicture {
    public enum Look: Sendable { case rest, card, list }

    /// - Parameters:
    ///   - plain: the capsule of a display without a notch, else the island of a 14-inch notch display
    ///   - size: the part of the stage, from its top centre
    ///   - telling: something just happened and the capsule says it in words (`IslandScene.telling`)
    ///   - foot: a line under the hover list that is about no tab (`NotchIsland.listFoot`)
    public static func render(_ model: NotchModel, look: Look, plain: Bool = false, telling: Bool = false, keyLabel: String = "F1",
                              size: CGSize = CGSize(width: 560, height: 200), scale: CGFloat = 2, foot: NSView? = nil) -> CGImage? {
        let screen = plain ? CGRect(x: -40000, y: 0, width: 1920, height: 1080) : CGRect(x: -40000, y: 0, width: 1512, height: 982)
        let bar: CGFloat = plain ? 30 : 37
        let visible = CGRect(x: screen.minX, y: 0, width: screen.width, height: screen.height - bar)
        let geometry = plain
            ? ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 0, left: nil, right: nil)
            : ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 32,
                                  left: CGRect(x: screen.minX, y: screen.maxY - 32, width: 664, height: 32),
                                  right: CGRect(x: screen.minX + 664 + 185, y: screen.maxY - 32, width: 663, height: 32))
        let p: IslandPresenter = plain ? CapsulePresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
            : IslandPresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
        p.offscreen = true
        defer { p.tearDown() }
        if look == .list { p.setHoverForTesting(true) }
        p.update(IslandScene(model: model, peek: look == .card, telling: telling, keyLabel: keyLabel, details: true, foot: foot), animated: false)
        let stage = p.root.stage
        stage.layoutSubtreeIfNeeded()
        let plates = standIn(for: stage, in: stage)
        stage.display()
        CATransaction.flush()
        let px = (width: Int(size.width * scale), height: Int(size.height * scale))
        func bitmap() -> CGContext? {
            let c = CGContext(data: nil, width: px.width, height: px.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            // The stage is y down with its top at the screen's top; the bitmap is y up.
            c?.translateBy(x: 0, y: size.height * scale)
            c?.scaleBy(x: scale, y: -scale)
            c?.translateBy(x: -(stage.bounds.width - size.width) / 2, y: 0)
            return c
        }
        // The layers render on their own (the glass clears what is under it), then go over the plates.
        guard let layer = stage.layer, let drawn = bitmap(), let context = bitmap() else { return nil }
        layer.render(in: drawn)
        for (rect, radius, color) in plates {
            context.setFillColor(color)
            context.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
            context.fillPath()
        }
        guard let image = drawn.makeImage() else { return nil }
        context.saveGState()
        context.concatenate(context.ctm.inverted())
        context.draw(image, in: CGRect(x: 0, y: 0, width: px.width, height: px.height))
        context.restoreGState()
        return context.makeImage()
    }

    /// Hides what every glass under `view` draws itself, keeping its content, and returns the plates of its tint to draw
    /// in its place (in `stage` coordinates).
    private static func standIn(for view: NSView, in stage: NSView) -> [(CGRect, CGFloat, CGColor)] {
        var plates: [(CGRect, CGFloat, CGColor)] = []
        for sub in view.subviews {
            guard let glass = sub as? NSGlassEffectView else { plates += standIn(for: sub, in: stage); continue }
            let content = glass.contentView?.layer
            for layer in glass.layer?.sublayers ?? [] {
                var inner = content, holds = false
                while let l = inner { if l === layer { holds = true; break }; inner = l.superlayer }
                if !holds { layer.isHidden = true }
            }
            let rect = glass.convert(glass.bounds, to: stage)
            plates.append((rect, min(glass.cornerRadius, rect.height / 2), (glass.tintColor ?? NSColor(white: 0.1, alpha: 0.6)).cgColor))
            if let inside = glass.contentView { plates += standIn(for: inside, in: stage) }
        }
        return plates
    }
}
