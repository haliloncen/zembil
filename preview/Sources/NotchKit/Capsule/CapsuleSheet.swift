import AppKit
import QuartzCore

/// Pictures of the capsule drawn without a window on screen. The glass is drawn by the window server and masks are not
/// drawn in the process, so a flat tint stands in for the glass and a plain line for the rim; the ink, the words, the
/// mark and the mascot are the real ones.
@MainActor
public enum CapsuleSheet {
    /// Running work as its time goes on: every row is laid out at `laid` seconds of work, then the clock steps on to
    /// `shown`, the way the island's clock does it; the second column is laid out at `shown` from the start.
    // l10n-scan: off (a developer's picture sheet: sample commands and captions, not shown in the app)
    public static func times(_ rows: [(laid: Double, shown: Double)], screen: CGFloat = 1920, menuBar: CGFloat = 30, backing: CGFloat = 2,
                             what: String = "pnpm test", folder: String = "web", light: Bool = false) -> CGImage? {
    // l10n-scan: on
        let height = CapsuleRoom.height(menuBar: menuBar), room = CapsuleRoom.width(screen: screen)
        let strip = CGSize(width: 300, height: menuBar), label: CGFloat = 150, pad: CGFloat = 10
        let size = CGSize(width: label + 2 * (strip.width + pad) + pad, height: pad + 22 + CGFloat(rows.count) * (strip.height + pad))
        let sheet = FlippedView(frame: CGRect(origin: .zero, size: size))
        sheet.layer?.backgroundColor = NSColor(white: light ? 0.9 : 0.1, alpha: 1).cgColor
        let ink = NSColor(white: light ? 0 : 1, alpha: 0.8)
        func text(_ s: String, _ frame: CGRect) {
            let l = makeLabel(attr(s, .monospacedDigitSystemFont(ofSize: 11, weight: .regular), ink))
            l.frame = frame
            sheet.addSubview(l)
        }
        // l10n-scan: off (a developer's picture sheet: sample commands and captions, not shown in the app)
        text("step by step", CGRect(x: label + pad, y: pad, width: strip.width, height: 16))
        text("laid out at the end", CGRect(x: label + 2 * pad + strip.width, y: pad, width: strip.width, height: 16))
        // l10n-scan: on
        var model = NotchModel()
        model.apply(state: .busy, tab: "1", name: folder, text: what, progress: nil, what: what, started: 0, now: 0)
        let content = CapsuleContent(model)
        let g = ScreenGeometry(kind: .plain, screenFrame: CGRect(x: 0, y: 0, width: screen, height: 1080), notchRect: nil, menuBarHeight: menuBar, centerX: screen / 2)
        func fitted(_ now: Double) -> (CapsuleFit, CapsuleShape) {
            let f = CapsuleFit.make(content, height: height, room: room, mascot: true, now: now)
            let l = IslandLayout.make(.mini, geometry: g, focus: model.focus, listCount: 1, mascot: true, capsule: f)
            return (f, CapsuleShape(l, radius: f.height / 2))
        }
        for (i, row) in rows.enumerated() {
            let y = pad + 22 + CGFloat(i) * (strip.height + pad)
            text("\(RunClock.text(row.laid)) → \(RunClock.text(row.shown))", CGRect(x: pad, y: y + (strip.height - 16) / 2, width: label - pad, height: 16))
            for column in 0..<2 {
                let bar = FlippedView(frame: CGRect(x: label + pad + CGFloat(column) * (strip.width + pad), y: y, width: strip.width, height: strip.height))
                bar.layer?.backgroundColor = NSColor(white: light ? 0.97 : 0.16, alpha: 1).cgColor
                bar.layer?.masksToBounds = true
                let start = column == 0 ? row.laid : row.shown
                let (f, s) = fitted(start)
                let view = CapsuleView(shape: s)
                view.standInForGlass()
                view.setFrameOrigin(CGPoint(x: (strip.width - view.frame.width) / 2, y: 0))
                let mascot = MascotView(kind: .bat, energy: .calm, backing: backing)
                mascot.frame = CGRect(origin: .zero, size: IslandRootView.stageSize)
                view.mascotHost.addSubview(mascot)
                mascot.move(to: MascotPlace(x: f.mascotX, y: 0, stance: .beside(.bat, height: f.height, half: CapsuleFit.mascotHalf), ledge: false), animated: false)
                view.show(content, f, goal: s, now: start, animate: false)
                view.setLive(true)
                // The island's clock: a new text, and a new fit when the text has outgrown its room.
                if start != row.shown, view.refresh(now: row.shown) {
                    let (f, s) = fitted(row.shown)
                    mascot.move(to: MascotPlace(x: f.mascotX, y: 0, stance: .beside(.bat, height: f.height, half: CapsuleFit.mascotHalf), ledge: false), animated: false)
                    view.show(content, f, goal: s, now: row.shown, animate: false)
                }
                bar.addSubview(view)
                sheet.addSubview(bar)
            }
        }
        return image(sheet, backing: backing)
    }

    /// Frames of a movement one under the other, stepped by hand: `grow` (at 59:59 the capsule makes room for "1 sa …"),
    /// `close` and `open` with Reduce Motion (from the words to the mascot's home and back). The mascot does not move.
    public static func film(_ kind: String, frames: Int = 16, fps: Double = 60, screen: CGFloat = 1920, menuBar: CGFloat = 30, backing: CGFloat = 2) -> CGImage? {
        let height = CapsuleRoom.height(menuBar: menuBar), room = CapsuleRoom.width(screen: screen)
        let strip = CGSize(width: 300, height: menuBar), label: CGFloat = 64, pad: CGFloat = 6
        let g = ScreenGeometry(kind: .plain, screenFrame: CGRect(x: 0, y: 0, width: screen, height: 1080), notchRect: nil, menuBarHeight: menuBar, centerX: screen / 2)
        var model = NotchModel()
        // l10n-scan: off (a developer's picture sheet: sample commands and captions, not shown in the app)
        if kind == "grow" {
            model.apply(state: .busy, tab: "1", name: "web", text: "pnpm test", progress: nil, what: "pnpm test", started: 0, now: 0)
        } else {
            model.apply(state: .busy, tab: "1", name: "zembil", text: "", progress: nil, headline: NotchKitStrings.working("Claude Code"), what: "Claude Code", started: 0, now: 0)
        }
        // l10n-scan: on
        let busy = CapsuleContent(model), home = CapsuleContent()
        func fitted(_ c: CapsuleContent, _ now: Double) -> (CapsuleFit, CapsuleShape) {
            let f = CapsuleFit.make(c, height: height, room: room, mascot: true, now: now)
            let l = IslandLayout.make(c.state == .idle ? .perch : .mini, geometry: g, focus: c.state == .idle ? nil : model.focus, listCount: 1, mascot: true, capsule: f)
            return (f, CapsuleShape(l, radius: f.height / 2))
        }
        let saved = CapsuleView.options
        CapsuleView.options.motion = kind != "grow"
        defer { CapsuleView.options = saved }
        let bar = FlippedView(frame: CGRect(origin: .zero, size: strip))
        bar.layer?.backgroundColor = NSColor(white: 0.16, alpha: 1).cgColor
        bar.layer?.masksToBounds = true
        let (first, start) = kind == "open" ? fitted(home, 0) : fitted(busy, kind == "grow" ? 3598 : 42)
        let view = CapsuleView(shape: start)
        view.standInForGlass()
        view.setFrameOrigin(CGPoint(x: (strip.width - view.frame.width) / 2, y: 0))
        let mascot = MascotView(kind: .bat, energy: .calm, backing: backing)
        mascot.frame = CGRect(origin: .zero, size: IslandRootView.stageSize)
        view.mascotHost.addSubview(mascot)
        func perch(_ f: CapsuleFit) {
            mascot.move(to: MascotPlace(x: f.mascotX, y: 0, stance: .beside(.bat, height: f.height, half: CapsuleFit.mascotHalf), ledge: false), animated: false)
        }
        perch(first)
        bar.addSubview(view)
        let window = NSWindow(contentRect: bar.bounds, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = bar
        view.show(kind == "open" ? home : busy, first, goal: start, now: kind == "grow" ? 3598 : 42, animate: false)
        view.setLive(true)
        switch kind {
        case "grow":
            if view.refresh(now: 3599) {
                let (f, s) = fitted(busy, 3599)
                view.show(busy, f, goal: s, now: 3599, animate: true)
            }
        case "close":
            let (f, s) = fitted(home, 43)
            perch(f)
            view.show(home, f, goal: s, now: 43, animate: true)
        default:
            let (f, s) = fitted(busy, 42)
            perch(f)
            view.show(busy, f, goal: s, now: 42, animate: true)
        }
        let rowH = strip.height + pad, w = Int((label + strip.width + 2 * pad) * backing), h = Int((CGFloat(frames) * rowH + pad) * backing)
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setFillColor(NSColor(white: 0.1, alpha: 1).cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: backing, y: -backing)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        for i in 0..<frames {
            if i > 0 { view.advance(1 / fps) }
            bar.layoutSubtreeIfNeeded()
            bar.display()
            CATransaction.flush()
            let y = pad + CGFloat(i) * rowH
            // l10n-scan: off (a developer's picture sheet: sample commands and captions, not shown in the app)
            (String(format: "%3.0f ms", Double(i) / fps * 1000) as NSString).draw(at: CGPoint(x: pad, y: y + (strip.height - 14) / 2),
            // l10n-scan: on
                                                                             withAttributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular), .foregroundColor: NSColor(white: 1, alpha: 0.7)])
            ctx.saveGState()
            ctx.translateBy(x: label + pad, y: y)
            bar.layer?.render(in: ctx)
            ctx.restoreGState()
        }
        NSGraphicsContext.restoreGraphicsState()
        view.stop()
        return ctx.makeImage()
    }

    static func image(_ view: NSView, backing: CGFloat) -> CGImage? {
        let window = NSWindow(contentRect: view.bounds, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        view.display()
        CATransaction.flush()
        let w = Int(view.bounds.width * backing), h = Int(view.bounds.height * backing)
        guard let layer = view.layer, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.translateBy(x: 0, y: CGFloat(h))
        ctx.scaleBy(x: backing, y: -backing)
        layer.render(in: ctx)
        return ctx.makeImage()
    }
}
