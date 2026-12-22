import AppKit
import SwiftUI

/// The way around the sheet's outline, `inset` points inside, once around from the middle of the bottom edge: to the right, up,
/// back along the top, down the left side. The grip travels on it; a place a whole round further is the same place.
/// Pure geometry in the sheet's coordinates (origin at the bottom left).
struct RimTrack: Equatable {
    var size: CGSize
    var radius: CGFloat
    var inset: CGFloat

    private var r: CGFloat { max(1, min(radius - inset, min(size.width, size.height) / 2 - inset)) }
    private var flat: CGFloat { max(0, size.width - 2 * inset - 2 * r) }
    private var side: CGFloat { max(0, size.height - 2 * inset - 2 * r) }
    var length: CGFloat { 2 * flat + 2 * side + 2 * .pi * r }

    private enum Part {
        case line(from: CGPoint, to: CGPoint)
        case arc(centre: CGPoint, start: CGFloat)
    }

    private var parts: [(length: CGFloat, part: Part)] {
        let left = inset + r, right = size.width - inset - r, low = inset + r, high = size.height - inset - r, middle = size.width / 2
        let arc = .pi / 2 * r
        return [
            (flat / 2, .line(from: CGPoint(x: middle, y: inset), to: CGPoint(x: right, y: inset))),
            (arc, .arc(centre: CGPoint(x: right, y: low), start: -.pi / 2)),
            (side, .line(from: CGPoint(x: size.width - inset, y: low), to: CGPoint(x: size.width - inset, y: high))),
            (arc, .arc(centre: CGPoint(x: right, y: high), start: 0)),
            (flat, .line(from: CGPoint(x: right, y: size.height - inset), to: CGPoint(x: left, y: size.height - inset))),
            (arc, .arc(centre: CGPoint(x: left, y: high), start: .pi / 2)),
            (side, .line(from: CGPoint(x: inset, y: high), to: CGPoint(x: inset, y: low))),
            (arc, .arc(centre: CGPoint(x: left, y: low), start: .pi)),
            (flat / 2, .line(from: CGPoint(x: left, y: inset), to: CGPoint(x: middle, y: inset))),
        ]
    }

    /// The same place, at most half a round from the middle of the bottom edge.
    func nearest(_ distance: CGFloat) -> CGFloat { distance - length * (distance / length).rounded() }

    func point(at distance: CGFloat) -> CGPoint {
        var s = nearest(distance)
        if s < 0 { s += length }
        for (length, part) in parts {
            if s <= length { return point(part, length, at: s) }
            s -= length
        }
        return CGPoint(x: size.width / 2, y: inset)
    }

    private func point(_ part: Part, _ length: CGFloat, at s: CGFloat) -> CGPoint {
        switch part {
        case let .line(from, to):
            let q = length > 0 ? s / length : 0
            return CGPoint(x: lerp(from.x, to.x, q), y: lerp(from.y, to.y, q))
        case let .arc(centre, start): return CGPoint(x: centre.x + r * cos(start + s / r), y: centre.y + r * sin(start + s / r))
        }
    }

    /// The place on the track nearest to a point, at most half a round from the middle of the bottom edge.
    func distance(nearest p: CGPoint) -> CGFloat {
        var best = (gap: CGFloat.infinity, at: CGFloat(0)), before: CGFloat = 0
        for (length, part) in parts {
            let s: CGFloat
            switch part {
            case let .line(from, to):
                s = length > 0 ? min(length, max(0, ((p.x - from.x) * (to.x - from.x) + (p.y - from.y) * (to.y - from.y)) / length)) : 0
            case let .arc(centre, start):
                // Seen from the middle of the arc, so that the angle never jumps inside it.
                let half = CGFloat.pi / 4, angle = atan2(p.y - centre.y, p.x - centre.x) - start - half
                s = r * (min(half, max(-half, atan2(sin(angle), cos(angle)))) + half)
            }
            let q = point(part, length, at: s), gap = hypot(p.x - q.x, p.y - q.y)
            if gap < best.gap { best = (gap, before + s) }
            before += length
        }
        return nearest(best.at)
    }

    /// The piece of the track `span` points long around `centre`, relative to `origin`: straight lines and true arcs.
    func piece(centre: CGFloat, span: CGFloat, origin: CGPoint) -> Path {
        let from = centre - span / 2, to = centre + span / 2, round = length
        func local(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - origin.x, y: p.y - origin.y) }
        return Path { path in
            path.move(to: local(point(at: from)))
            var start = round * (from / round).rounded(.down)
            while start < to {
                for (length, part) in parts {
                    let a = max(from, start), b = min(to, start + length)
                    if b - a > 0.01 {
                        switch part {
                        case let .arc(centre, angle):
                            path.addRelativeArc(center: local(centre), radius: r, startAngle: .radians(angle + (a - start) / r), delta: .radians((b - a) / r))
                        case .line: path.addLine(to: local(point(part, length, at: b - start)))
                        }
                    }
                    start += length
                }
            }
        }
    }
}

/// The grip: a drop of glass that slides along the sheet's edge to the pointer and bends around the corners.
private struct GripShape: Shape {
    /// In the hosting view, y upwards.
    var way: Path
    var thickness: CGFloat

    func path(in rect: CGRect) -> Path {
        way.strokedPath(StrokeStyle(lineWidth: thickness, lineCap: .round, lineJoin: .round))
            .normalized(eoFill: false)
            .applying(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: rect.height))
    }
}

private struct GripView: View {
    var shape: GripShape
    var glass: Double
    var dark: Bool

    var body: some View {
        // At rest only a hint; under the pointer glass. The tone lies over the glass: below it, the lens of such a thin
        // shape would pull it into a hard dark line at the inner edge.
        ZStack {
            if glass > 0.02 {
                Color.clear.glassEffect(.regular, in: shape).opacity(glass)
            }
            shape.fill(tone)
            shape.stroke(
                LinearGradient(colors: [.white.opacity(dark ? 0.55 : 0.9), .white.opacity(dark ? 0.10 : 0.35)], startPoint: .top, endPoint: .bottom),
                lineWidth: 0.5)
                .opacity(glass)
        }
    }

    private var tone: Color {
        dark ? .white.opacity(0.26 + 0.20 * glass) : .black.opacity(0.20 + 0.16 * glass)
    }
}

/// Lies over the sheet and takes the pointer only where nothing else does: in the empty margins at its edges, which resize the
/// panel, and in the empty part of its top bar, which carries it.
final class ResizeOverlay: NSView {
    weak var chrome: NSView?
    weak var terminal: NSView?
    var cornerRadius = PanelMetrics.sheetRadius { didSet { placeGrip() } }
    /// Global coordinates.
    var onBegin: ((PanelGrip, CGPoint) -> Void)?
    /// With ⌥ both sides move.
    var onPull: ((CGPoint, _ bothSides: Bool) -> Void)?
    var onEnd: (() -> Void)?
    var onDoubleClick: (() -> Void)?

    private(set) var held: PanelGrip?
    private(set) var hovered: ResizeEdge?
    private var isPulling: Bool { held != nil && held != .body }
    private var pointerInside = false
    private var dark = true

    private var centre = Spring(0, response: 0.30, damping: 0.78)
    private var span = Spring(44, response: 0.28, damping: 0.74)
    private var thickness = Spring(4, response: 0.24, damping: 0.8)
    private var glass = Spring(0, response: 0.22, damping: 0.95)
    private var presence = Spring(0, response: 0.25, damping: 1)
    private var link: CADisplayLink?
    private var lastTarget: CFTimeInterval?
    private static let box = CGSize(width: 190, height: 190)
    private let grip = NSHostingView(rootView: GripView(shape: GripShape(way: Path(), thickness: 4), glass: 0, dark: true))

    private let readout = ReadoutView()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        grip.sizingOptions = []
        grip.isHidden = true
        addSubview(grip)
        addSubview(readout)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func apply(dark: Bool) {
        self.dark = dark
        readout.dark = dark
        placeGrip()
    }

    override func setFrameSize(_ newSize: NSSize) {
        let old = track
        super.setFrameSize(newSize)
        let r = ReadoutView.size
        readout.frame = CGRect(x: ((bounds.width - r.width) / 2).rounded(), y: ((bounds.height - r.height) / 2).rounded(), width: r.width, height: r.height)
        // The grip stays where it is on its edge.
        guard presence.value > 0.001 || presence.isLive, old.size.width > 0, old.size.height > 0 else { return }
        let p = old.point(at: centre.value), now = track
        let there = now.distance(nearest: CGPoint(x: p.x * now.size.width / old.size.width, y: p.y * now.size.height / old.size.height))
        if there != centre.value { centre.shift(by: there - centre.value) }
        placeGrip()
    }

    // MARK: pointer

    private func grip(at point: NSPoint) -> PanelGrip? {
        // The tabs and the tools go first; a surface of the chrome (settings, tab list) may reach into the margin.
        if let chrome, let parent = chrome.superview, chrome.hitTest(convert(point, to: parent)) != nil { return nil }
        let grip = PanelArea.grip(at: point, sheet: bounds)
        // The handles, marks and dividers of a split reach a little above the grid, into the top bar.
        if grip == .body, let terminal, let parent = terminal.superview, terminal.hitTest(convert(point, to: parent)) != nil { return nil }
        return grip
    }

    private func edge(at point: NSPoint) -> ResizeEdge? {
        if case let .edge(edge) = grip(at: point) { edge } else { nil }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let p = convert(point, from: superview)
        return held != nil || grip(at: p) != nil ? self : nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseEntered(with event: NSEvent) { moved(event) }
    override func mouseMoved(with event: NSEvent) { moved(event) }
    override func mouseExited(with event: NSEvent) {
        pointerInside = false
        if held == nil { setHover(nil, at: nil) }
    }

    private func moved(_ event: NSEvent) {
        pointerInside = true
        guard held == nil else { return }
        let p = convert(event.locationInWindow, from: nil)
        setHover(edge(at: p), at: p)
    }

    private func setHover(_ edge: ResizeEdge?, at point: NSPoint?) {
        let before = hovered
        hovered = edge
        readout.prepare(edge != nil)
        if let edge {
            Self.cursor(edge).set()
            let there = track.distance(nearest: point ?? .zero)
            if presence.value < 0.02, !presence.isLive { centre.jump(to: there) } // it appears where the pointer is
            slide(to: there)
        } else if before != nil {
            NSCursor.arrow.set()
            slide(to: 0)
        } else if presence.target == 0 {
            centre.jump(to: 0)
        }
        retarget()
    }

    /// The shorter way around the sheet.
    private func slide(to place: CGFloat) {
        let track = track
        centre.shift(by: track.nearest(centre.value) - centre.value)
        centre.animate(to: centre.value + track.nearest(place - centre.value))
    }

    override func resetCursorRects() {
        let b = bounds, band = PanelMetrics.resizeBand, corner = PanelMetrics.resizeCorner, bar = PanelMetrics.gridTop
        // Beside the tabs and the tools the margin is as narrow as above them.
        let top = PanelMetrics.resizeTop
        guard b.width > 2 * corner, b.height > bar + corner else { return }
        for isLeft in [true, false] {
            func add(_ edge: ResizeEdge, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
                addCursorRect(CGRect(x: isLeft ? 0 : b.width - width, y: y, width: width, height: height), cursor: Self.cursor(edge))
            }
            let side: ResizeEdge = isLeft ? .left : .right, high: ResizeEdge = isLeft ? .topLeft : .topRight, low: ResizeEdge = isLeft ? .bottomLeft : .bottomRight
            add(side, corner, band, b.height - bar - corner)
            add(side, b.height - bar, top, bar - corner)
            add(high, b.height - corner, top, corner)
            add(high, b.height - top, corner, top)
            add(low, 0, band, corner)
            add(low, 0, corner, band)
        }
        addCursorRect(CGRect(x: corner, y: 0, width: b.width - 2 * corner, height: band), cursor: Self.cursor(.bottom))
        addCursorRect(CGRect(x: corner, y: b.height - top, width: b.width - 2 * corner, height: top), cursor: Self.cursor(.top))
    }

    private static func cursor(_ edge: ResizeEdge) -> NSCursor {
        switch edge {
        case .left: .frameResize(position: .left, directions: .all)
        case .right: .frameResize(position: .right, directions: .all)
        case .top: .frameResize(position: .top, directions: .all)
        case .topLeft: .frameResize(position: .topLeft, directions: .all)
        case .topRight: .frameResize(position: .topRight, directions: .all)
        case .bottom: .frameResize(position: .bottom, directions: .all)
        case .bottomLeft: .frameResize(position: .bottomLeft, directions: .all)
        case .bottomRight: .frameResize(position: .bottomRight, directions: .all)
        }
    }

    private func global(_ event: NSEvent) -> CGPoint { window?.convertPoint(toScreen: event.locationInWindow) ?? .zero }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        guard let grip = grip(at: p) else { return }
        if case let .edge(edge) = grip {
            if event.clickCount == 2, edge.movesHeight {
                onDoubleClick?()
                return
            }
            setHover(edge, at: p)
        }
        held = grip
        retarget()
        onBegin?(grip, global(event))
    }

    override func mouseDragged(with event: NSEvent) {
        guard held != nil else { return }
        onPull?(global(event), event.modifierFlags.contains(.option))
        // Along the edge the grip keeps following the pointer; across it the sheet does.
        guard isPulling else { return }
        slide(to: track.distance(nearest: convert(event.locationInWindow, from: nil)))
        retarget()
    }

    override func mouseUp(with event: NSEvent) {
        guard held != nil else { return }
        held = nil
        onEnd?()
        let p = convert(event.locationInWindow, from: nil)
        let still = pointerInside && bounds.contains(p)
        setHover(still ? edge(at: p) : nil, at: p)
    }

    // MARK: grip

    /// So near the outline that the grip stays clear of the tabs and the tools, 8 pt inside.
    private var track: RimTrack { RimTrack(size: bounds.size, radius: cornerRadius, inset: 4.5) }

    private func retarget() {
        presence.animate(to: hovered != nil || held != nil || pointerInside ? 1 : 0)
        glass.animate(to: hovered != nil || isPulling ? 1 : 0)
        span.animate(to: isPulling ? 96 : (hovered != nil ? 72 : 44))
        thickness.animate(to: isPulling ? 6 : (hovered != nil ? 7 : 4))
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            for path in [\ResizeOverlay.centre, \.presence, \.glass, \.span, \.thickness] { self[keyPath: path].jump(to: self[keyPath: path].target) }
            placeGrip()
            return
        }
        run()
    }

    /// The sheet is moving: it calls `step` in its own frames, so that both land in one commit.
    var isDriven = false { didSet { if !isDriven, isLive { run() } } }
    private var isLive: Bool { centre.isLive || presence.isLive || glass.isLive || span.isLive || thickness.isLive }

    private func run() {
        guard link == nil, window != nil, !isDriven else { return }
        let l = displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
        lastTarget = nil
    }

    @objc private func tick(_ l: CADisplayLink) {
        let dt = lastTarget.map { min(0.034, max(0.001, l.targetTimestamp - $0)) } ?? l.duration
        lastTarget = l.targetTimestamp
        if isDriven || !step(dt) {
            link?.invalidate()
            link = nil
        }
    }

    /// false when the grip has come to rest.
    @discardableResult func step(_ dt: Double) -> Bool {
        var live = false
        for path in [\ResizeOverlay.centre, \.presence, \.glass, \.span, \.thickness] { live = self[keyPath: path].step(dt) || live }
        if live || !grip.isHidden { placeGrip() }
        return live
    }

    private func placeGrip() {
        let alpha = clamp01(presence.value)
        grip.isHidden = alpha < 0.01
        guard !grip.isHidden else { return }
        let track = track, p = track.point(at: centre.value)
        var origin = CGPoint(x: p.x - Self.box.width / 2, y: p.y - Self.box.height / 2)
        if held == nil { origin = CGPoint(x: origin.x.rounded(), y: origin.y.rounded()) }
        grip.frame = CGRect(origin: origin, size: Self.box)
        grip.alphaValue = alpha

        // While an edge is pulled the grip looks the same in every frame; only where it is changes. SwiftUI need not know.
        let s = max(8, span.value), glass = Double(clamp01(glass.value)), width = max(2, thickness.value)
        var look: [Double] = [glass * 10, width, s, dark ? 100 : 0]
        for part in [-0.5, -0.25, 0.25, 0.5] {
            let q = track.point(at: centre.value + part * s)
            look += [Double(q.x - origin.x), Double(q.y - origin.y)]
        }
        guard look.count != gripLook.count || zip(look, gripLook).contains(where: { abs($0 - $1) > 0.06 }) else { return }
        gripLook = look
        grip.rootView = GripView(shape: GripShape(way: track.piece(centre: centre.value, span: s, origin: origin), thickness: width), glass: glass, dark: dark)
    }
    private var gripLook: [Double] = []

    // MARK: readout

    func showReadout(_ grid: (columns: Int, rows: Int)?) {
        if let grid { readout.set(grid.columns, grid.rows) }
        readout.show(grid != nil)
    }
}

/// Columns × rows on a small glass capsule while the sheet is being pulled. The digits are ready-made images: during a pull
/// they change in every second frame, and drawing text then cost more than the terminal itself.
final class ReadoutView: NSView {
    static let size = CGSize(width: 172, height: 50)
    var dark = true { didSet { if dark != oldValue { glyphs = [:]; arrange() } } }

    private let glass = NSGlassEffectView()
    private let digits = NSView()
    private var layers: [CALayer] = []
    private var glyphs: [Character: CGImage] = [:]
    private var columns = 80, rows = 24
    private var visible = false

    init() {
        super.init(frame: CGRect(origin: .zero, size: Self.size))
        wantsLayer = true
        digits.wantsLayer = true
        glass.cornerRadius = Self.size.height / 2
        glass.style = .regular
        glass.contentView = digits
        addSubview(glass)
        isHidden = true
        alphaValue = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        glass.frame = bounds
        digits.frame = glass.bounds
        arrange()
    }

    func set(_ columns: Int, _ rows: Int) {
        guard columns != self.columns || rows != self.rows else { return }
        (self.columns, self.rows) = (columns, rows)
        if !isHidden { arrange() }
    }

    /// The first frame of new glass takes about 30 ms: make it when the pointer reaches an edge, not when the pull begins.
    func prepare(_ on: Bool) {
        guard !visible, running == 0 else { return }
        isHidden = !on
        alphaValue = on ? 0.004 : 0
        if on { arrange() }
    }

    private var running = 0

    func show(_ on: Bool) {
        guard on != visible else { return }
        visible = on
        if on {
            isHidden = false
            arrange()
        }
        running += 1
        NSAnimationContext.runAnimationGroup { context in
            context.duration = on ? 0.14 : 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            context.allowsImplicitAnimation = true
            animator().alphaValue = on ? 1 : 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.running -= 1
                if !self.visible, self.running == 0 { self.isHidden = true }
            }
        }
        guard on, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, let layer else { return }
        let pop = CASpringAnimation(perceptualDuration: 0.3, bounce: 0.28)
        pop.keyPath = "sublayerTransform"
        // Around the middle: the layer of a view has its anchor in the corner.
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        pop.fromValue = CATransform3DTranslate(CATransform3DScale(CATransform3DMakeTranslation(c.x, c.y, 0), 0.86, 0.86, 1), -c.x, -c.y, 0)
        pop.toValue = CATransform3DIdentity
        pop.duration = pop.settlingDuration
        layer.add(pop, forKey: "pop")
    }

    private static let cell = CGSize(width: 14, height: 28)

    /// Columns end left of the middle, rows begin right of it, so nothing jumps when a number gets shorter.
    private func arrange() {
        guard let host = digits.layer, digits.bounds.width > 0 else { return }
        let left = Array(String(columns)), right = Array(String(rows)), all = left + ["×"] + right
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        while layers.count < all.count {
            let l = CALayer()
            l.contentsScale = 2
            host.addSublayer(l)
            layers.append(l)
        }
        let w = Self.cell.width, gap: CGFloat = 9
        let total = CGFloat(all.count) * w + 2 * gap
        var x = ((digits.bounds.width - total) / 2).rounded()
        for (i, l) in layers.enumerated() {
            l.isHidden = i >= all.count
            guard i < all.count else { continue }
            if all[i] == "×" { x += gap }
            l.frame = CGRect(x: x, y: ((digits.bounds.height - Self.cell.height) / 2).rounded(), width: w, height: Self.cell.height)
            l.contents = glyph(all[i])
            x += w + (all[i] == "×" ? gap : 0)
        }
        CATransaction.commit()
    }

    private func glyph(_ c: Character) -> CGImage? {
        if let image = glyphs[c] { return image }
        let scale: CGFloat = 2
        guard let context = CGContext(data: nil, width: Int(Self.cell.width * scale), height: Int(Self.cell.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.scaleBy(x: scale, y: scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let base = NSFont.monospacedDigitSystemFont(ofSize: 21, weight: c == "×" ? .medium : .semibold)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 21) } ?? base
        let ink: NSColor = dark ? .white : .black
        let text = NSAttributedString(string: String(c), attributes: [.font: font, .foregroundColor: ink.withAlphaComponent(c == "×" ? 0.5 : 0.95)])
        let size = text.size()
        text.draw(at: CGPoint(x: (Self.cell.width - size.width) / 2, y: (Self.cell.height - size.height) / 2))
        NSGraphicsContext.restoreGraphicsState()
        let image = context.makeImage()
        glyphs[c] = image
        return image
    }
}
