import AppKit
import QuartzCore

/// What surrounds the character right now and changes how it is drawn.
struct MascotLook: Equatable {
    /// Colour of the state (waiting, done, failed) the `tint` channel mixes towards.
    var tint: RGB = RGB(1, 1, 1)
    /// How far below the ear's lower edge (y 32) the character may reach at `ledge` 1: paws, tail, drips.
    var overhang: CGFloat = 12
    /// Free space to each side of the character's middle and below its support, in its own units.
    var room: CGFloat = 60
    var depth: CGFloat = 21.4
    /// It sits on pure black (its ear, a card): dark parts need more light.
    var onBlack = false
    /// It is out and holds on to nothing: turned by `turn` degrees around its middle, the feet drawn in by `tuck`. Nothing limits it then.
    var loose: Loose?
    struct Loose: Equatable { var turn: CGFloat, tuck: CGFloat }
}

struct RGB: Equatable, Sendable {
    var r, g, b: CGFloat
    init(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) { self.r = r; self.g = g; self.b = b }
    init(hex: UInt32) { self.init(CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255) }
    func mix(_ o: RGB, _ t: CGFloat) -> RGB { RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t) }
    func cg(_ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
}

func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
func clamp(_ v: CGFloat, _ lo: CGFloat = 0, _ hi: CGFloat = 1) -> CGFloat { min(hi, max(lo, v)) }
func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t)) }

/// Base of the characters: a set of shape layers in one coordinate system.
/// Units are points of the resting ear: x from -18 to 18 around its centre, y down from the screen's top edge,
/// 32 is the lower edge of the notch. Paths carry every deformation, so nothing is ever a scaled bitmap.
@MainActor
class MascotArt {
    /// The box a character is drawn for: the ear plus what may hang below it.
    static let box = CGRect(x: -18, y: 0, width: 36, height: 46)

    let root = CALayer()
    private let place: CGAffineTransform
    /// Design units to host points, for masks that a subclass sets itself.
    var place0: CGAffineTransform { place }
    private let backing: CGFloat
    private let unit: CGFloat
    /// Pixels per point of the paths, for a drawing that holds another one.
    var backingScale: CGFloat { backing }

    /// - Parameters:
    ///   - unit: points per design unit (1 in the notch, more in the settings picker)
    ///   - origin: where x 0, y 0 of the design lies in the host (y down)
    init(unit: CGFloat, origin: CGPoint, backing: CGFloat) {
        self.unit = unit
        self.backing = backing
        place = CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: unit, y: unit)
        build()
    }

    static func make(_ kind: MascotKind, unit: CGFloat, origin: CGPoint, backing: CGFloat) -> MascotArt {
        switch kind {
        case .cursor: return CursorArt(unit: unit, origin: origin, backing: backing)
        case .cat: return CatArt(unit: unit, origin: origin, backing: backing)
        case .bat: return BatArt(unit: unit, origin: origin, backing: backing)
        case .drop: return DropArt(unit: unit, origin: origin, backing: backing)
        case .zembil: return ZembilArt(unit: unit, origin: origin, backing: backing)
        case .flame: return FlameArt(unit: unit, origin: origin, backing: backing)
        }
    }

    func build() {}
    func draw(_ p: MascotPose, _ look: MascotLook) {}

    /// Free space below the edge right now.
    func below(_ p: MascotPose, _ look: MascotLook) -> CGFloat { look.overhang * clamp(CGFloat(p[.ledge])) }

    // MARK: layers

    func shape(_ fill: RGB? = nil, _ alpha: CGFloat = 1, stroke: RGB? = nil, _ strokeAlpha: CGFloat = 1, width: CGFloat = 0, in parent: CALayer? = nil) -> CAShapeLayer {
        let l = CAShapeLayer()
        l.fillColor = fill?.cg(alpha)
        l.strokeColor = stroke?.cg(strokeAlpha)
        l.lineWidth = width * unit
        l.lineCap = .round
        l.lineJoin = .round
        l.contentsScale = backing
        (parent ?? root).addSublayer(l)
        return l
    }

    func set(_ l: CAShapeLayer, _ path: CGPath?, _ t: CGAffineTransform = .identity) {
        if path == nil, l.path == nil { return }
        var full = t.concatenating(place)
        l.path = path?.copy(using: &full)
    }

    /// A gradient clipped to a path. The colours run down `box` (design units) and do not move with the pose; the layer itself
    /// covers everything a stretched or hopping character can reach, so nothing is cut off flat.
    final class GradientShape {
        let gradient = CAGradientLayer()
        let mask = CAShapeLayer()
        var layer: CALayer { gradient }
    }

    func gradientShape(_ box: CGRect, _ colors: [RGB], in parent: CALayer? = nil) -> GradientShape {
        let g = GradientShape()
        let area = CGRect(x: -24, y: -8, width: 48, height: Self.box.height + 8)
        let frame = area.applying(place)
        g.gradient.frame = frame
        g.gradient.startPoint = CGPoint(x: 0.5, y: (box.minY - area.minY) / area.height)
        g.gradient.endPoint = CGPoint(x: 0.5, y: (box.maxY - area.minY) / area.height)
        g.gradient.colors = colors.map { $0.cg() }
        g.gradient.contentsScale = backing
        g.mask.contentsScale = backing
        g.mask.frame = CGRect(x: -frame.minX, y: -frame.minY, width: 1, height: 1)
        g.gradient.mask = g.mask
        (parent ?? root).addSublayer(g.gradient)
        return g
    }

    func set(_ g: GradientShape, _ path: CGPath, _ t: CGAffineTransform = .identity) {
        var full = t.concatenating(place)
        g.mask.path = path.copy(using: &full)
    }

    func length(_ units: CGFloat) -> CGFloat { units * unit }

    // MARK: transforms

    /// How far a heavier part goes along when the head moves by `x`: little for a lean, all the way for a walk.
    static func follow(_ x: CGFloat, _ part: CGFloat) -> CGFloat { x - clamp(x, -4, 4) * (1 - part) }

    /// The body's movement around a support point: stretch keeps the volume, tilt and shear follow.
    func body(_ p: MascotPose, pivot: CGPoint, extraRot: CGFloat = 0) -> CGAffineTransform {
        let q = CGFloat(p[.squash])
        let sy = max(0.3, 1 + q), sx = pow(sy, -0.75)
        return CGAffineTransform(translationX: pivot.x + CGFloat(p[.x]), y: pivot.y + CGFloat(p[.y]))
            .rotated(by: (CGFloat(p[.rot]) + extraRot) * .pi / 180)
            .concatenating2(CGAffineTransform(a: sx, b: 0, c: -CGFloat(p[.lean]) / 45, d: sy, tx: 0, ty: 0))
            .translatedBy(x: -pivot.x, y: -pivot.y)
    }

    // MARK: parts every character shares

    /// One eye. Open it is an ellipse; closing flattens it into a lid line that curves up (joy) or down (sleep).
    static func eye(_ c: CGPoint, w: CGFloat, h: CGFloat, open: CGFloat, joy: CGFloat, sad: CGFloat, side: CGFloat, lid: CGFloat = 0.62) -> CGPath {
        let o = max(0, open), shut = 1 - min(1, o)
        let hh = max(lid, h / 2 * o), ww = w / 2 * (1 + 0.42 * shut)
        let bend = shut * (joy * 2.0 - (1 - joy) * 1.1) * (w / 3)
        let p = CGMutablePath()
        let n = 28
        for i in 0...n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi
            let ux = cos(a), uy = sin(a)
            // A slightly square ellipse keeps small eyes big.
            let x = ww * (ux < 0 ? -1 : 1) * pow(abs(ux), 0.9)
            var y = hh * (uy < 0 ? -1 : 1) * pow(abs(uy), 0.9)
            if sad > 0, uy < 0 {
                let k = x / ww * side // +1 at the outer corner
                y = max(y, -hh * (1 - sad * (0.62 + 0.55 * k)))
            }
            y -= bend * (1 - (x / ww) * (x / ww)) - bend * 0.45
            let q = pt(c.x + x, c.y + y)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        return p
    }

    static func ellipse(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: 2 * rx, height: 2 * ry), transform: nil)
    }

    static func rounded(_ r: CGRect, _ radius: CGFloat) -> CGPath {
        let k = min(radius, r.width / 2, r.height / 2)
        return CGPath(roundedRect: r, cornerWidth: max(0, k), cornerHeight: max(0, k), transform: nil)
    }

    /// Smooth closed curve through points.
    static func blob(_ q: [CGPoint], tension: CGFloat = 1) -> CGPath {
        let p = CGMutablePath(), n = q.count
        p.move(to: q[0])
        for i in 0..<n {
            let a = q[(i + n - 1) % n], b = q[i], c = q[(i + 1) % n], d = q[(i + 2) % n]
            p.addCurve(to: c, control1: pt(b.x + (c.x - a.x) / 6 * tension, b.y + (c.y - a.y) / 6 * tension),
                       control2: pt(c.x - (d.x - b.x) / 6 * tension, c.y - (d.y - b.y) / 6 * tension))
        }
        p.closeSubpath()
        return p
    }

    static func line(_ q: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        p.move(to: q[0])
        guard q.count > 2 else { q.dropFirst().forEach { p.addLine(to: $0) }; return p }
        for i in 0..<(q.count - 1) {
            let a = q[max(0, i - 1)], b = q[i], c = q[i + 1], d = q[min(q.count - 1, i + 2)]
            p.addCurve(to: c, control1: pt(b.x + (c.x - a.x) / 6, b.y + (c.y - a.y) / 6), control2: pt(c.x - (d.x - b.x) / 6, c.y - (d.y - b.y) / 6))
        }
        return p
    }

    static func star(_ c: CGPoint, _ r: CGFloat) -> CGPath {
        let p = CGMutablePath(), k = r * 0.16
        p.move(to: pt(c.x, c.y - r))
        p.addQuadCurve(to: pt(c.x + r, c.y), control: pt(c.x + k, c.y - k))
        p.addQuadCurve(to: pt(c.x, c.y + r), control: pt(c.x + k, c.y + k))
        p.addQuadCurve(to: pt(c.x - r, c.y), control: pt(c.x - k, c.y + k))
        p.addQuadCurve(to: pt(c.x, c.y - r), control: pt(c.x - k, c.y - k))
        p.closeSubpath()
        return p
    }

    static func heart(_ c: CGPoint, _ s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: pt(c.x, c.y + s))
        p.addCurve(to: pt(c.x, c.y - 0.45 * s), control1: pt(c.x - 1.7 * s, c.y - 0.1 * s), control2: pt(c.x - 0.9 * s, c.y - 1.5 * s))
        p.addCurve(to: pt(c.x, c.y + s), control1: pt(c.x + 0.9 * s, c.y - 1.5 * s), control2: pt(c.x + 1.7 * s, c.y - 0.1 * s))
        p.closeSubpath()
        return p
    }

    /// Two letters drifting up and away from `from`, fading at both ends.
    func drawZ(_ l: CAShapeLayer, _ t: CGFloat, from: CGPoint, drift: CGPoint) {
        guard t > 0.001, t < 0.999 else { l.path = nil; return }
        let p = CGMutablePath()
        for (delay, size) in [(CGFloat(0), CGFloat(3.4)), (0.28, 2.5)] {
            let u = clamp((t - delay) / 0.72)
            guard u > 0, u < 1 else { continue }
            let s = size * clamp(u * 5) * (0.8 + 0.4 * u)
            let c = pt(from.x + drift.x * u + sin(u * 7) * 1.1, from.y + drift.y * u)
            p.move(to: pt(c.x - s / 2, c.y - s / 2)); p.addLine(to: pt(c.x + s / 2, c.y - s / 2))
            p.addLine(to: pt(c.x - s / 2, c.y + s / 2)); p.addLine(to: pt(c.x + s / 2, c.y + s / 2))
        }
        l.opacity = Float(0.9 * min(1, (1 - t) * 4))
        set(l, p)
    }

    /// Small stars that pop out around the character.
    func drawSparks(_ l: CAShapeLayer, _ t: CGFloat, around c: CGPoint, rx: CGFloat, ry: CGFloat) {
        guard t > 0.001, t < 0.999 else { l.path = nil; return }
        let p = CGMutablePath()
        for (i, a) in [-2.55, -1.95, -1.2, -0.55].enumerated() {
            let u = clamp(t * 1.35 - CGFloat(i % 2) * 0.3)
            guard u > 0, u < 1 else { continue }
            let out = 0.72 + 0.42 * (1 - pow(1 - u, 3))
            let r = (i % 2 == 0 ? 2.5 : 1.9) * sin(.pi * min(1, u * 1.05))
            p.addPath(Self.star(pt(c.x + cos(a) * rx * out, c.y + sin(a) * ry * out), max(0.01, r)))
        }
        l.opacity = Float(min(1, (1 - t) * 4))
        set(l, p)
    }
}

extension CGAffineTransform {
    /// `other` first, then self (column order of nested transforms).
    func concatenating2(_ other: CGAffineTransform) -> CGAffineTransform { other.concatenating(self) }
}
