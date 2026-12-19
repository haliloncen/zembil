import AppKit
import QuartzCore

/// Status marks of design B (`glyph()` in the mock): shape plus colour, never colour alone.
public enum GlyphKind: Equatable, Sendable {
    /// Determinate ring (0...1) or, with nil, an indeterminate spinner.
    case ring(Double?)
    case wait
    case done
    case fail
    case term

    init(_ item: NotchItem) {
        switch item.state {
        case .busy: self = .ring(item.progress)
        case .waiting: self = .wait
        case .done: self = .done
        case .failed: self = .fail
        case .idle: self = .term
        }
    }
}

enum Palette {
    static let orange = NSColor(srgbRed: 1, green: 0x9f / 255, blue: 0x0a / 255, alpha: 1)
    static let green = NSColor(srgbRed: 0x30 / 255, green: 0xd1 / 255, blue: 0x58 / 255, alpha: 1)
    static let red = NSColor(srgbRed: 1, green: 0x45 / 255, blue: 0x3a / 255, alpha: 1)
    static let waitMark = NSColor(srgbRed: 0x1b / 255, green: 0x10 / 255, blue: 0, alpha: 1)
    static let doneMark = NSColor(srgbRed: 0x04 / 255, green: 0x21 / 255, blue: 0x0c / 255, alpha: 1)
}

/// Paths in the mock's 18 x 18 view box, y down.
enum GlyphPaths {
    static func circle(_ r: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: 9 - r, y: 9 - r, width: 2 * r, height: 2 * r), transform: nil)
    }

    /// Ring starting at 12 o'clock, clockwise on screen (y down).
    static func ringArc() -> CGPath {
        let p = CGMutablePath()
        p.addArc(center: CGPoint(x: 9, y: 9), radius: 6.4, startAngle: -.pi / 2, endAngle: 1.5 * .pi, clockwise: false)
        return p
    }

    static func question() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 6.9, y: 7.2))
        p.addCurve(to: CGPoint(x: 9.1, y: 5.3), control1: CGPoint(x: 7.0, y: 6.0), control2: CGPoint(x: 7.9, y: 5.3))
        p.addCurve(to: CGPoint(x: 11.2, y: 7.1), control1: CGPoint(x: 10.3, y: 5.3), control2: CGPoint(x: 11.2, y: 6.1))
        p.addCurve(to: CGPoint(x: 9.1, y: 10.2), control1: CGPoint(x: 11.2, y: 8.7), control2: CGPoint(x: 9.1, y: 8.7))
        return p
    }

    static func check() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 5.8, y: 9.3))
        p.addLine(to: CGPoint(x: 8.0, y: 11.6))
        p.addLine(to: CGPoint(x: 12.2, y: 6.7))
        return p
    }

    static func cross() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 6.4, y: 6.4)); p.addLine(to: CGPoint(x: 11.6, y: 11.6))
        p.move(to: CGPoint(x: 11.6, y: 6.4)); p.addLine(to: CGPoint(x: 6.4, y: 11.6))
        return p
    }

    static func term() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 3.6, y: 5.2)); p.addLine(to: CGPoint(x: 7.6, y: 9)); p.addLine(to: CGPoint(x: 3.6, y: 12.8))
        p.move(to: CGPoint(x: 9.4, y: 13.2)); p.addLine(to: CGPoint(x: 14.4, y: 13.2))
        return p
    }
}

/// How the indeterminate ring turns. The rotation runs in the render server, so our process stays at 0 %,
/// but WindowServer pays: ~50 % of a core measured for any running rotation (full, capped or stepped), ~5 % at rest.
public enum SpinnerStyle: Equatable, Sendable {
    /// Display rate (up to 120 Hz).
    case full
    /// Capped with CAAnimation.preferredFrameRateRange.
    case capped(fps: Float)
    /// Discrete keyframes: `steps` positions per turn (still a running animation for WindowServer).
    case stepped(steps: Int)
    /// A timer in our process moves the ring one step, `perSecond` times a second; no Core Animation runs.
    case ticked(steps: Int, perSecond: Double)
    /// A still partial ring.
    case still
}

/// A layer-hosting view that draws one glyph with CAShapeLayers. Nothing animates unless it is an indeterminate ring,
/// whose rotation runs in the render server (no timer in our process).
final class GlyphView: NSView {
    static var spinner: SpinnerStyle = .ticked(steps: 12, perSecond: 4)
    private var tick: Timer?
    private var tickStep = 0
    private var tickSteps = 12
    private weak var tickArc: CALayer?

    private let host = CALayer()
    private var kind: GlyphKind = .term

    init(size: CGFloat) {
        super.init(frame: CGRect(x: 0, y: 0, width: size, height: size))
        host.isGeometryFlipped = true
        layer = host
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { tick?.invalidate(); tick = nil }
    }

    func set(_ kind: GlyphKind, color: NSColor = .white) {
        self.kind = kind
        tick?.invalidate()
        tick = nil
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        host.sublayers?.forEach { $0.removeFromSuperlayer() }
        let s = bounds.width / 18
        var t = CGAffineTransform(scaleX: s, y: s)
        func shape(_ path: CGPath, fill: NSColor? = nil, stroke: NSColor? = nil, width: CGFloat = 0) -> CAShapeLayer {
            let l = CAShapeLayer()
            l.frame = host.bounds
            l.path = path.copy(using: &t)
            l.fillColor = fill?.cgColor
            l.strokeColor = stroke?.cgColor
            l.lineWidth = width * s
            l.lineCap = .round
            l.lineJoin = .round
            l.contentsScale = 2
            host.addSublayer(l)
            return l
        }
        switch kind {
        case .ring(let p):
            _ = shape(GlyphPaths.circle(6.4), stroke: color.withAlphaComponent(0.26), width: 2.4)
            let arc = shape(GlyphPaths.ringArc(), stroke: color, width: 2.4)
            if let p {
                arc.strokeEnd = max(0.001, min(1, p))
            } else {
                arc.strokeEnd = 12.0 / (2 * .pi * 6.4)
                if case .ticked(let steps, let rate) = Self.spinner {
                    startTicking(arc, steps: steps, rate: rate)
                } else {
                    Self.addSpin(to: arc)
                }
            }
        case .wait:
            _ = shape(GlyphPaths.circle(7.6), fill: Palette.orange)
            _ = shape(GlyphPaths.question(), stroke: Palette.waitMark, width: 1.6)
            _ = shape(CGPath(ellipseIn: CGRect(x: 8.1, y: 11.7, width: 2, height: 2), transform: nil), fill: Palette.waitMark)
        case .done:
            _ = shape(GlyphPaths.circle(7.6), fill: Palette.green)
            _ = shape(GlyphPaths.check(), stroke: Palette.doneMark, width: 1.7)
        case .fail:
            _ = shape(GlyphPaths.circle(7.6), fill: Palette.red)
            _ = shape(GlyphPaths.cross(), stroke: .white, width: 1.7)
        case .term:
            _ = shape(GlyphPaths.term(), stroke: color, width: 1.5)
        }
        CATransaction.commit()
    }

    /// Moves the arc in steps from a coalesced timer; stops when the view leaves the window.
    private func startTicking(_ arc: CALayer, steps: Int, rate: Double) {
        tickArc = arc
        tickSteps = max(2, steps)
        let t = Timer(timeInterval: 1 / max(0.5, rate), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.advanceTick() }
        }
        t.tolerance = 0.2 / max(0.5, rate)
        RunLoop.main.add(t, forMode: .common)
        tick = t
    }

    private func advanceTick() {
        guard let arc = tickArc else { tick?.invalidate(); tick = nil; return }
        tickStep = (tickStep + 1) % tickSteps
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        arc.setAffineTransform(CGAffineTransform(rotationAngle: CGFloat(tickStep) / CGFloat(tickSteps) * 2 * .pi))
        CATransaction.commit()
    }

    private static func addSpin(to arc: CALayer) {
        let turn = 1.1
        let a: CAPropertyAnimation
        switch spinner {
        case .still, .ticked:
            return
        case .full, .capped:
            let b = CABasicAnimation(keyPath: "transform.rotation.z")
            b.fromValue = 0
            b.toValue = 2 * Double.pi
            if case .capped(let fps) = spinner {
                b.preferredFrameRateRange = CAFrameRateRange(minimum: max(1, fps - 5), maximum: fps + 5, preferred: fps)
            }
            a = b
        case .stepped(let n):
            let k = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            let steps = max(2, n)
            k.values = (0...steps).map { Double($0) / Double(steps) * 2 * Double.pi }
            k.calculationMode = .discrete
            k.preferredFrameRateRange = CAFrameRateRange(minimum: 5, maximum: 15, preferred: Float(Double(steps) / turn))
            a = k
        }
        a.duration = turn
        a.repeatCount = .infinity
        a.isRemovedOnCompletion = false
        arc.add(a, forKey: "spin")
    }

    /// Updates only the progress of a determinate ring. No implicit animation: frequent progress reports would
    /// otherwise keep one running, and a running animation here is expensive for WindowServer (see SpinnerStyle).
    func setProgress(_ p: Double) {
        guard case .ring(.some) = kind, let arc = host.sublayers?.last as? CAShapeLayer else { return }
        kind = .ring(p)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        arc.strokeEnd = max(0.001, min(1, p))
        CATransaction.commit()
    }
}

/// The same glyph as an NSImage, for the status item.
enum GlyphImage {
    static func make(_ kind: GlyphKind, size: CGFloat = 16) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let s = rect.width / 18
            ctx.scaleBy(x: s, y: s)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            func stroke(_ p: CGPath, _ c: NSColor, _ w: CGFloat) { ctx.addPath(p); ctx.setStrokeColor(c.cgColor); ctx.setLineWidth(w); ctx.strokePath() }
            func fill(_ p: CGPath, _ c: NSColor) { ctx.addPath(p); ctx.setFillColor(c.cgColor); ctx.fillPath() }
            switch kind {
            case .ring(let p):
                stroke(GlyphPaths.circle(6.4), NSColor.black.withAlphaComponent(0.3), 2.4)
                let arc = CGMutablePath()
                let frac = p ?? 0.3
                arc.addArc(center: CGPoint(x: 9, y: 9), radius: 6.4, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * max(0.02, min(1, frac)), clockwise: false)
                stroke(arc, .black, 2.4)
            case .wait:
                fill(GlyphPaths.circle(7.6), Palette.orange)
                stroke(GlyphPaths.question(), Palette.waitMark, 1.6)
                fill(CGPath(ellipseIn: CGRect(x: 8.1, y: 11.7, width: 2, height: 2), transform: nil), Palette.waitMark)
            case .done:
                fill(GlyphPaths.circle(7.6), Palette.green)
                stroke(GlyphPaths.check(), Palette.doneMark, 1.7)
            case .fail:
                fill(GlyphPaths.circle(7.6), Palette.red)
                stroke(GlyphPaths.cross(), .white, 1.7)
            case .term:
                stroke(GlyphPaths.term(), .black, 1.6)
            }
            return true
        }
        // Ring and terminal follow the menu bar's appearance; coloured marks keep their colours.
        switch kind {
        case .ring, .term: img.isTemplate = true
        default: img.isTemplate = false
        }
        return img
    }
}
