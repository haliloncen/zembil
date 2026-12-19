import AgentKit
import AgentPanelKit
import AppKit
@testable import PanelKit
import Testing
@testable import SplitKit

/// Pictures of a pane's handle and close mark under a pointer, drawn without a window on screen. Glass is drawn by the
/// window server, so a flat plate stands in for it; the pointer is the system cursor the rig recorded, drawn where the
/// test put it, its hot spot on the point.
///
///     ZEMBIL_PANE_ART=/tmp/panes swift test --filter PaneChromeArt
///
/// `pane-film-<look>.png` and `.txt`: a slow trip handle → gap → mark → out, back within the grace, then away for good.
/// Mint dashed: the zone; amber dotted: the strip the chrome owns. `pane-cursors-<look>.png` and `.txt`: what a move
/// sets at every point near the top of a pane in the top row and of one under a divider, with the cursor log of a pass,
/// and at the bottom end of a divider, where the sheet's resize grip owns its band. `pane-quiet-<look>.png`: the focused
/// pane's quiet bar, in the top row and under a divider, beside an open chrome. `pane-dashboard-<look>.png`: the agents'
/// dashboard with its theme and made-up numbers as the right pane.
@MainActor @Suite struct PaneChromeArt {
    nonisolated private static let out = ProcessInfo.processInfo.environment["ZEMBIL_PANE_ART"]
    private static let scale: CGFloat = 2

    nonisolated enum Look: String, CaseIterable, Sendable { case dark, light }

    // MARK: Drawing

    private static func effectiveAlpha(_ view: NSView) -> CGFloat {
        var alpha: CGFloat = 1, current: NSView? = view
        while let view = current {
            if view.isHidden { return 0 }
            alpha *= view.alphaValue
            current = view.superview
        }
        return alpha
    }

    /// The whole window as it would look, in window coordinates, with the tab capsule's band above the grid.
    private static func picture(_ rig: PaneRig, dark: Bool, pointer: CGPoint?, cursor: String, marks: (CGContext) -> Void = { _ in }) throws -> CGImage {
        let size = PaneRig.size
        let ctx = try #require(CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.scaleBy(x: scale, y: scale)
        ctx.setFillColor((dark ? NSColor(hex: 0x171717) : NSColor(hex: 0xF7F7F5)).cgColor)
        ctx.fill(CGRect(origin: .zero, size: size))
        // The tab capsule: 8 pt under the sheet's top, 36 pt high.
        let capsule = CGRect(x: 18, y: size.height - 8 - 36, width: size.width - 36, height: 36)
        ctx.setFillColor((dark ? NSColor(white: 1, alpha: 0.07) : NSColor(white: 0, alpha: 0.05)).cgColor)
        ctx.addPath(CGPath(roundedRect: capsule, cornerWidth: 18, cornerHeight: 18, transform: nil))
        ctx.fillPath()
        rig.root.layoutSubtreeIfNeeded()
        // Never shown, the window draws nothing by itself: the terminals' text is drawn into their layers here.
        for view in rig.panes.values where view is TextPane {
            guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
            view.cacheDisplay(in: view.bounds, to: rep)
            view.layer?.contents = rep.cgImage
        }
        func plates(_ view: NSView) {
            guard !view.isHidden else { return }
            if let glass = view as? NSGlassEffectView {
                let alpha = effectiveAlpha(glass)
                if alpha > 0.02 {
                    let f = glass.convert(glass.bounds, to: nil)
                    ctx.setFillColor((dark ? NSColor(white: 1, alpha: 0.16 * alpha) : NSColor(white: 0, alpha: 0.08 * alpha)).cgColor)
                    ctx.setStrokeColor((dark ? NSColor(white: 1, alpha: 0.24 * alpha) : NSColor(white: 0, alpha: 0.16 * alpha)).cgColor)
                    ctx.setLineWidth(1)
                    let radius = min(glass.cornerRadius, min(f.width, f.height) / 2)
                    ctx.addPath(CGPath(roundedRect: f.insetBy(dx: 0.5, dy: 0.5), cornerWidth: radius, cornerHeight: radius, transform: nil))
                    ctx.drawPath(using: .fillStroke)
                }
            }
            view.subviews.forEach(plates)
        }
        plates(rig.root)
        var glassLayers: [CALayer] = [], onGlass: [NSView] = []
        func collect(_ view: NSView) {
            if view is NSGlassEffectView, let layer = view.layer, !layer.isHidden {
                glassLayers.append(layer)
                if let glass = view as? NSGlassEffectView, let content = glass.contentView { onGlass.append(content) }
            }
            view.subviews.forEach(collect)
        }
        collect(rig.root)
        glassLayers.forEach { $0.isHidden = true }
        rig.root.layer?.render(in: ctx)
        glassLayers.forEach { $0.isHidden = false }
        for view in onGlass where !view.isHiddenOrHasHiddenAncestor {
            let alpha = effectiveAlpha(view)
            guard alpha > 0.02 else { continue }
            let f = view.convert(view.bounds, to: nil)
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.translateBy(x: f.minX, y: f.minY)
            if view.isFlipped {
                ctx.translateBy(x: 0, y: f.height)
                ctx.scaleBy(x: 1, y: -1)
            }
            view.layer?.render(in: ctx)
            ctx.restoreGState()
        }
        marks(ctx)
        if let pointer { draw(cursor: cursor, at: pointer, in: ctx) }
        return try #require(ctx.makeImage())
    }

    /// The system's cursor of that name, its hot spot on the point.
    private static func draw(cursor name: String, at point: CGPoint, in ctx: CGContext, size: CGFloat = 1) {
        let cursor = PanePointer.cursor(named: name)
        let image = cursor.image
        var rect = CGRect(origin: .zero, size: image.size)
        guard let cg = image.cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return }
        let w = image.size.width * size, h = image.size.height * size
        let hot = CGPoint(x: cursor.hotSpot.x * size, y: cursor.hotSpot.y * size)
        ctx.draw(cg, in: CGRect(x: point.x - hot.x, y: point.y - (h - hot.y), width: w, height: h))
    }

    private static func outline(_ ctx: CGContext, _ rect: CGRect, _ color: NSColor, dash: [CGFloat]) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(1)
        ctx.setLineDash(phase: 0, lengths: dash)
        ctx.stroke(rect.insetBy(dx: 0.5, dy: 0.5))
        ctx.restoreGState()
    }

    private static func crop(_ image: CGImage, _ rect: CGRect) -> CGImage? {
        image.cropping(to: CGRect(x: rect.minX * scale, y: (PaneRig.size.height - rect.maxY) * scale, width: rect.width * scale, height: rect.height * scale))
    }

    /// A pane-relative rectangle (from its top centre, y down) in window coordinates.
    private static func region(_ rig: PaneRig, _ pane: PaneID, x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> CGRect {
        let a = rig.at(pane, x, y), b = rig.at(pane, x + width, y + height)
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
    }

    private static func windowRect(_ rig: PaneRig, _ rect: CGRect) -> CGRect { rig.host.controls.convert(rect, to: nil) }

    /// Cells side by side in rows, each with a caption under it.
    private static func sheet(_ cells: [(CGImage, String)], columns: Int, dark: Bool, title: String, caption: CGFloat = 46) throws -> Data {
        let w = CGFloat(cells[0].0.width) / scale, h = CGFloat(cells[0].0.height) / scale, pad: CGFloat = 10, head: CGFloat = 30
        let rows = (cells.count + columns - 1) / columns
        let size = CGSize(width: pad + CGFloat(columns) * (w + pad), height: head + pad + CGFloat(rows) * (h + caption + pad))
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
                                                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = size
        let context = try #require(NSGraphicsContext(bitmapImageRep: rep))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        NSColor(white: dark ? 0.08 : 0.86, alpha: 1).setFill()
        CGRect(origin: .zero, size: size).fill()
        let ink = dark ? NSColor(white: 0.86, alpha: 1) : NSColor(white: 0.12, alpha: 1)
        (title as NSString).draw(at: CGPoint(x: pad, y: size.height - head + 4), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: ink])
        let words: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: ink]
        for (i, cell) in cells.enumerated() {
            let x = pad + CGFloat(i % columns) * (w + pad), top = size.height - head - CGFloat(i / columns) * (h + caption + pad)
            context.cgContext.draw(cell.0, in: CGRect(x: x, y: top - h, width: w, height: h))
            (cell.1 as NSString).draw(in: CGRect(x: x + 2, y: top - h - caption, width: w - 4, height: caption - 4), withAttributes: words)
        }
        NSGraphicsContext.restoreGraphicsState()
        return try #require(rep.representation(using: .png, properties: [:]))
    }

    private static let mint = NSColor(hex: 0x5EE6B8), amber = NSColor(hex: 0xF5A524)

    private static func place(_ rig: PaneRig, _ point: CGPoint) -> String {
        let p = rig.host.controls.convert(point, from: nil)
        guard let tree = rig.host.tree else { return "dışarı" }
        if let decision = rig.host.controls.cursorDecision(at: p), [PaneCursor.rowResize, .columnResize].contains(decision) { return "bölücü" }
        for pane in tree.panes {
            guard let geometry = rig.host.controls.geometry(of: pane) else { continue }
            if geometry.handle.contains(p) { return "tutamaç" }
            if geometry.close.contains(p) { return "işaret" }
            if geometry.zone.contains(p) { return "bölge" }
        }
        return "dışarı"
    }

    // MARK: Pictures

    @Test(.enabled(if: out != nil), arguments: Look.allCases) func film(_ look: Look) throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dark = look == .dark
        let rig = PaneRig(.pair, dark: dark)
        rig.wireClaims()
        let pane = rig.b
        // (dx, dy from the top centre, frames to get there, frames to rest)
        let legs: [(CGPoint, Int, Int, String)] = [
            (CGPoint(x: 0, y: 120), 1, 0, "metnin içinde"),
            (CGPoint(x: 0, y: 10), 24, 12, "tutamağa"),
            (CGPoint(x: -29.5, y: 10), 20, 4, "boşluğa"),
            (CGPoint(x: -41.5, y: 10), 12, 12, "işarete"),
            (CGPoint(x: -95, y: 12), 24, 2, "dışarı (tolerans sürüyor)"),
            (CGPoint(x: 0, y: 10), 24, 12, "toleransta geri"),
            (CGPoint(x: 0, y: 200), 12, 60, "uzağa"),
        ]
        var frame = 0, cells: [(CGImage, String)] = [], log: [String] = []
        var from = CGPoint(x: 0, y: 120)
        let crop = Self.region(rig, pane, x: -150, y: -46, width: 300, height: 120)
        let zone = Self.windowRect(rig, rig.host.controls.geometry(of: pane)!.zone)
        let strip = Self.windowRect(rig, rig.host.controls.geometry(of: pane)!.strip)
        for (to, moves, rest, name) in legs {
            for index in 0 ..< moves + rest {
                let t = min(1, CGFloat(index + 1) / CGFloat(moves))
                let p = CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)
                let point = rig.at(pane, p.x, p.y)
                if index < moves { rig.pointer.move(to: point) }
                rig.step(1.0 / 60)
                rig.pointer.turn()
                frame += 1
                let alpha = rig.chrome(pane), state = rig.host.controls.chromeState
                let grace = state.closesAt.map { String(format: "tolerans %.0f ms", max(0, ($0 - rig.host.now) * 1000)) } ?? ""
                let place = Self.place(rig, point)
                let line = String(format: "kare %3d %5.0f ms  %@  (%.1f, %.1f)  %@  tutamaç %.2f işaret %.2f  imleç %@  %@", frame, Double(frame) * 1000 / 60,
                                  name, p.x, p.y, place, alpha.handle, alpha.close, rig.pointer.cursor, grace)
                log.append(line)
                guard frame % 8 == 1 else { continue }
                let image = try Self.picture(rig, dark: dark, pointer: point, cursor: rig.pointer.cursor) { ctx in
                    Self.outline(ctx, zone, Self.mint, dash: [4, 3])
                    Self.outline(ctx, strip, Self.amber, dash: [1.5, 2])
                }
                let words = String(format: "%d · %.0f ms · %@ · %@\ntutamaç %.2f · işaret %.2f · imleç %@\n%@", frame, Double(frame) * 1000 / 60, name, place,
                                   alpha.handle, alpha.close, rig.pointer.cursor, grace)
                cells.append((try #require(Self.crop(image, crop)), words))
            }
            from = to
        }
        log.append("")
        log.append("imleç kaydı (kim, ne):")
        log += rig.pointer.cursorLog
        try Self.sheet(cells, columns: 4, dark: dark, title: "Bölme tutamacı ve kapatma işareti: yavaş bir geçiş (nane: bölge, kehribar: tutamaç + boşluk + işaret)")
            .write(to: folder.appendingPathComponent("pane-film-\(look.rawValue).png"))
        try log.joined(separator: "\n").write(to: folder.appendingPathComponent("pane-film-\(look.rawValue).txt"), atomically: true, encoding: .utf8)
    }

    @Test(.enabled(if: out != nil), arguments: Look.allCases) func cursors(_ look: Look) throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dark = look == .dark
        let rig = PaneRig(.trio, dark: dark)
        rig.wireClaims()
        let controls = rig.host.controls
        var cells: [(CGImage, String)] = [], log: [String] = []
        let tints: [String: NSColor] = ["openHand": NSColor(hex: 0x5EE6B8), "arrow": NSColor(hex: 0xF5A524), "rowResize": NSColor(hex: 0x7AA2F7),
                                        "columnResize": NSColor(hex: 0x7AA2F7), "pointingHand": NSColor(hex: 0xE879F9)]
        for (pane, caption) in [(rig.b, "üst sıradaki bölme: tutamaç sayfanın kenar payına sarkıyor"), (rig.c, "bölücünün altındaki bölme: bölücünün ortası, sonra işaret ve tutamaç")] {
            rig.pointer.move(to: rig.at(pane, 0, 10))
            rig.step(0.5)
            let crop = Self.region(rig, pane, x: -150, y: -30, width: 300, height: 80)
            var samples: [(CGPoint, String)] = []
            let image = try Self.picture(rig, dark: dark, pointer: nil, cursor: "arrow") { ctx in
                for x in stride(from: crop.minX, to: crop.maxX, by: 1) {
                    for y in stride(from: crop.minY, to: crop.maxY, by: 1) {
                        let local = controls.convert(CGPoint(x: x + 0.5, y: y + 0.5), from: nil)
                        guard let decision = controls.cursorDecision(at: local) else { continue }
                        ctx.setFillColor(tints[PanePointer.name(decision.cursor)]!.withAlphaComponent(0.28).cgColor)
                        ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
                    }
                }
                if let geometry = controls.geometry(of: pane) { Self.outline(ctx, Self.windowRect(rig, geometry.zone), Self.mint, dash: [4, 3]) }
                // A pass along the handle's middle line and one down through it, as the rig's pointer saw them.
                for dx in stride(from: CGFloat(-120), through: 120, by: 30) {
                    let point = rig.at(pane, dx, 10)
                    rig.pointer.move(to: point)
                    rig.pointer.turn()
                    samples.append((point, rig.pointer.cursor))
                }
                for dy in [CGFloat(-6), 0, 34] {
                    let point = rig.at(pane, 0, dy)
                    rig.pointer.move(to: point)
                    rig.pointer.turn()
                    samples.append((point, rig.pointer.cursor))
                }
                for (point, name) in samples { Self.draw(cursor: name, at: point, in: ctx, size: 0.6) }
            }
            log.append("\(caption):")
            log += samples.map { String(format: "  (%.0f, %.0f) %@  %@", $0.0.x, $0.0.y, Self.place(rig, $0.0), $0.1) }
            cells.append((try #require(Self.crop(image, crop)), caption + "\nyeşil: açık el · turuncu: ok (işaret) · mavi: bölücü · boş: terminalin"))
        }
        // The bottom end of the divider between a and the others: the sheet's grip owns its 11 pt band along the bottom.
        let area = rig.host.area, end = controls.convert(CGPoint(x: rig.tile(rig.a).maxX, y: area.maxY), to: nil)
        let bottom = CGRect(x: end.x - 150, y: end.y, width: 300, height: 80)
        let grip = Self.windowRect(rig, CGRect(x: area.minX, y: area.maxY - PanelMetrics.resizeBand, width: area.width, height: PanelMetrics.resizeBand))
        let image = try Self.picture(rig, dark: dark, pointer: nil, cursor: "arrow") { ctx in
            for x in stride(from: bottom.minX, to: bottom.maxX, by: 1) {
                for y in stride(from: bottom.minY, to: bottom.maxY, by: 1) {
                    let local = controls.convert(CGPoint(x: x + 0.5, y: y + 0.5), from: nil)
                    guard let decision = controls.cursorDecision(at: local) else { continue }
                    ctx.setFillColor(tints[PanePointer.name(decision.cursor)]!.withAlphaComponent(0.28).cgColor)
                    ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            Self.outline(ctx, grip, Self.amber, dash: [3, 2])
        }
        log.append("bölücünün alt ucu:")
        for up: CGFloat in [30, 14, 11.5, 10.5, 6, 1] {
            let local = CGPoint(x: rig.tile(rig.a).maxX, y: area.maxY - up)
            log.append(String(format: "  sayfanın kenarından %.1f pt yukarıda: %@", up, controls.cursorDecision(at: local)?.rawValue ?? "bizim değil (sayfanın tutamağı)"))
        }
        cells.append((try #require(Self.crop(image, bottom)), "bölücünün alt ucu: kehribar şerit sayfanın yeniden boyutlandırma tutamağının (11 pt), orada biçim de basış da onun"))
        log.append("")
        log.append("imleç kaydı (kim, ne):")
        log += rig.pointer.cursorLog
        try Self.sheet(cells, columns: 3, dark: dark, title: "İmleç kararları: her nokta bir hareketin kurduğu biçim", caption: 66)
            .write(to: folder.appendingPathComponent("pane-cursors-\(look.rawValue).png"))
        try log.joined(separator: "\n").write(to: folder.appendingPathComponent("pane-cursors-\(look.rawValue).txt"), atomically: true, encoding: .utf8)
    }

    /// The app's light theme as the dashboard gets it.
    private static let lightTheme = AgentPanelTheme(
        background: 0xF7F7F5, foreground: 0x1F1F1F,
        ansi: [0x1F1F1F, 0xC4372D, 0x2E8540, 0x9A6700, 0x1F6FD0, 0x8E44AD, 0x0E7C86, 0x6E6E6E,
               0x8A8A8A, 0xD9534F, 0x3FA34D, 0xB8860B, 0x3B82F6, 0xA45EE5, 0x14919B, 0x1F1F1F],
        isDark: false)

    /// Numbers made up for the picture: two weeks of one agent, a running session, a model and a project.
    private static func madeUpNumbers() -> AgentSnapshot {
        var s = AgentSnapshot(date: Date())
        let calendar = Calendar.current, today = calendar.startOfDay(for: s.date)
        s.days = (0 ..< AgentSnapshot.windowDays).map { i in
            DayUsage(start: calendar.date(byAdding: .day, value: i - (AgentSnapshot.windowDays - 1), to: today)!,
                     tokens: TokenCounts(input: 1200 + Int64(i) * 90, output: 2400 + Int64(i % 5) * 300, cacheRead: Int64(i % 7) * 60000, cacheWrite: 500, messages: 4))
        }
        s.today = s.days.last!.tokens
        s.window = s.days.map(\.tokens).reduce(TokenCounts(), +)
        s.agents = [AgentPresence(kind: .claude, sessions: 6, windowTokens: s.window.total, running: 1, hasTokens: true)]
        s.models = [ModelUsage(model: "demo-model", agent: .claude, tokens: s.window, cost: 2.4)]
        s.projects = [ProjectUsage(name: "demo", tokens: s.window, sessions: 6, last: s.date, agents: [.claude])]
        s.running = [RunningSession(kind: .claude, pid: 1, folder: "demo", since: s.date.addingTimeInterval(-900), tokensToday: 6400, model: "demo-model")]
        s.sessionsTotal = 6
        s.sessionsToday = 1
        s.progress = ScanProgress(filesDone: 6, filesTotal: 6, isFinished: true)
        return s
    }

    /// The focused pane's quiet bar: what says where the handle is while nothing is open.
    @Test(.enabled(if: out != nil), arguments: Look.allCases) func quiet(_ look: Look) throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dark = look == .dark
        var cells: [(CGImage, String)] = []
        let pair = PaneRig(.pair, dark: dark)
        pair.pointer.move(to: pair.at(pair.b, 120, 300))
        pair.step(0.6)
        cells.append((try #require(Self.crop(try Self.picture(pair, dark: dark, pointer: nil, cursor: "arrow"), Self.region(pair, pair.a, x: -150, y: -46, width: 300, height: 110))),
                      String(format: "üst sıra, odakta, imleç uzakta: sessiz çubuk (tutamaç %.2f · işaret %.2f)", pair.chrome(pair.a).handle, pair.chrome(pair.a).close)))
        pair.pointer.move(to: pair.at(pair.b, 0, 10))
        pair.step(0.6)
        pair.pointer.turn()
        cells.append((try #require(Self.crop(try Self.picture(pair, dark: dark, pointer: pair.at(pair.b, 0, 10), cursor: pair.pointer.cursor), Self.region(pair, pair.b, x: -150, y: -46, width: 300, height: 110))),
                      String(format: "yanındaki bölme açık, karşılaştırma için (tutamaç %.2f · işaret %.2f)", pair.chrome(pair.b).handle, pair.chrome(pair.b).close)))
        let stacked = PaneRig(.stacked, dark: dark)
        stacked.focus(stacked.b)
        stacked.pointer.move(to: stacked.at(stacked.b, 200, 120))
        stacked.step(0.6)
        cells.append((try #require(Self.crop(try Self.picture(stacked, dark: dark, pointer: nil, cursor: "arrow"), Self.region(stacked, stacked.b, x: -150, y: -46, width: 300, height: 110))),
                      String(format: "bölücünün altında, odakta: sessiz çubuk (tutamaç %.2f · işaret %.2f)", stacked.chrome(stacked.b).handle, stacked.chrome(stacked.b).close)))
        try Self.sheet(cells, columns: 3, dark: dark, title: "Odaktaki bölmenin sessiz çubuğu: kapalıyken tutamacın yerini söylüyor, fazlasını değil")
            .write(to: folder.appendingPathComponent("pane-quiet-\(look.rawValue).png"))
    }

    /// The agents' dashboard as the right pane: the same chrome over it.
    @Test(.enabled(if: out != nil), arguments: Look.allCases) func dashboard(_ look: Look) throws {
        let folder = URL(fileURLWithPath: Self.out!)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dark = look == .dark
        let dashboard = AgentDashboardView(theme: dark ? .standard : Self.lightTheme)
        dashboard.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        dashboard.show(Self.madeUpNumbers())
        let rig = PaneRig(.pair, dark: dark, contents: [PaneID("b"): dashboard])
        rig.window.appearance = dashboard.appearance
        var cells: [(CGImage, String)] = []
        let crop = Self.region(rig, rig.b, x: -210, y: -46, width: 420, height: 150)
        for (dx, dy, wait, words) in [(CGFloat(0), CGFloat(120), 0.5, "panonun içinde: yalnız odaktaysa sessiz çubuk"), (0, 10, 0.4, "tutamağın üstünde"),
                                      (-41.5, 10, 0.4, "işaretin üstünde"), (0, 160, 0.3, "çıktı: tolerans sürüyor"), (0, 160, 0.6, "tolerans bitti")] {
            rig.pointer.move(to: rig.at(rig.b, dx, dy))
            rig.step(wait)
            rig.pointer.turn()
            let alpha = rig.chrome(rig.b)
            let image = try Self.picture(rig, dark: dark, pointer: rig.at(rig.b, dx, dy), cursor: rig.pointer.cursor)
            cells.append((try #require(Self.crop(image, crop)), String(format: "%@\ntutamaç %.2f · işaret %.2f · imleç %@", words, alpha.handle, alpha.close, rig.pointer.cursor)))
        }
        try Self.sheet(cells, columns: 3, dark: dark, title: "Ajan panosu bir bölme: aynı bölge, aynı tolerans, aynı el")
            .write(to: folder.appendingPathComponent("pane-dashboard-\(look.rawValue).png"))
    }
}
