import CoreGraphics
import Foundation

/// The bat's geometry for one pose: a port of the drawing the owner chose (research/ad-ve-maskot-2026-12-17/yarasa.html).
/// Pure, so the tests can measure it. Units are the reference's: points at the notch, 0,0 is the hanging point on the edge,
/// y goes down. Everything the bat may do ends inside `MascotLook.room` and `MascotLook.depth`.
///
/// How the shared channels act here: `rot` swings around the feet, `nod` and `reach` turn and move the head, `wing` opens both
/// wings and `armL`/`armR` one alone, `flap` turns them and `curl` bends their tips, `wide` opens the eyes, `joy` makes them
/// happy arcs, `dizzy` crosses, `sad` lets go with one foot and `kick` reaches up with it, `sleep` closes the wings over the face.
struct BatFigure {
    struct Wing {
        /// 11 points of the outline: 0 inner hem, 2 finger joint, 4 tip, 6 and 8 scallops or shoulder, 10 inner hem; odd ones are controls.
        var points: [CGPoint]
        /// 1 right, -1 left.
        var side: CGFloat
        var open: CGFloat
        /// Spread enough to show its skin; below that it is the dark cloak in front of the body.
        var isOpen: Bool { open > 0.3 }
        /// The skin gets dark while the wing closes.
        var shade: CGFloat { clamp(1 - (open - 0.3) / 0.3) }
    }

    // Immutable paths, safe to read from anywhere; CGPath is only not marked Sendable.
    nonisolated(unsafe) static let headPath = closed(pt(0, 7.2), [(pt(4.2, 7.2), pt(6.9, 9.2), pt(6.9, 12.2)), (pt(6.9, 15.6), pt(4, 17.6), pt(0, 17.6)),
                                              (pt(-4, 17.6), pt(-6.9, 15.6), pt(-6.9, 12.2)), (pt(-6.9, 9.2), pt(-4.2, 7.2), pt(0, 7.2))])
    nonisolated(unsafe) static let bodyPath = closed(pt(0, 1.8), [(pt(2.4, 1.8), pt(4.6, 5), pt(4.6, 8.2)), (pt(4.6, 11.4), pt(2.6, 12), pt(0, 12)),
                                              (pt(-2.6, 12), pt(-4.6, 11.4), pt(-4.6, 8.2)), (pt(-4.6, 5), pt(-2.4, 1.8), pt(0, 1.8))])
    nonisolated(unsafe) static let earPath = closed(pt(-3.3, -0.9), [(pt(-2.4, 2), pt(-0.5, 4.6), pt(2.5, 6.3)), (pt(3.6, 3.6), pt(3.9, -0.4), pt(2.9, -4.2))])
    nonisolated(unsafe) static let earInnerPath = closed(pt(-1.3, 0.3), [(pt(-0.7, 2), pt(0.6, 3.7), pt(2.1, 4.8)), (pt(2.7, 3), pt(2.8, 0.6), pt(2.2, -1.6))])

    private static let spread = [pt(3.2, 9), pt(5.8, 13.6), pt(10.6, 13.2), pt(16.4, 12.6), pt(20.8, 7.2), pt(16.6, 8.4), pt(15.4, 3), pt(12.2, 6.2), pt(8.8, 2.8), pt(6.2, 5.6), pt(2.2, 4.2)]
    private static let folded = [pt(-0.5, 7.9), pt(3.9, 8.1), pt(7.5, 11.2), pt(7.2, 5.4), pt(2.9, 1.5), pt(2.5, 1.3), pt(2, 1.5), pt(1.4, 1.7), pt(0.7, 2.3), pt(-1, 4.8), pt(-0.9, 7.6)]
    /// Asleep: the same cloak pulled down over the face; only the ears and the crown look out.
    private static let wrapped = [pt(-0.7, 16.3), pt(3.6, 16.9), pt(6.6, 14.9), pt(9.3, 8.0), pt(3.1, 1.6), pt(2.6, 1.2), pt(2, 1.4), pt(1.4, 1.7), pt(0.7, 2.3), pt(-1.3, 8.6), pt(-1.0, 15.9)]

    let left: Wing, right: Wing
    /// Body and head coordinates to points.
    private(set) var body = CGAffineTransform.identity
    private(set) var head = CGAffineTransform.identity
    private let headLocal: CGAffineTransform
    private let earTurn: (left: CGFloat, right: CGFloat)
    /// What a loose bat turns around.
    static let middle: CGFloat = 10
    /// 0...1 while it flies its loop, nil while it hangs.
    let flight: CGFloat?
    private let tuck: CGFloat
    private let slip: CGFloat, kick: CGFloat, drop: CGFloat
    /// Longer legs while it bounces below the edge, so the feet never let go.
    private let reach: CGFloat
    private(set) var scale: CGFloat = 0.95
    private let room: CGFloat
    /// Where the light in the eyes sits: upper left on the screen, whichever way the head is turned.
    let light: CGPoint

    init(_ p: MascotPose, _ look: MascotLook) {
        func v(_ c: MascotChannel) -> CGFloat { CGFloat(p[c]) }
        let sleep = clamp(v(.sleep), -0.05, 1.06)
        var l0 = v(.wing) + v(.armL), r0 = v(.wing) + v(.armR)
        // In the ear there is room for one spread wing or two half open ones.
        let both = max(0, l0) + max(0, r0)
        if look.room < 20, both > 1.2 { l0 *= 1.2 / both; r0 *= 1.2 / both }
        left = Wing(points: Self.wing(l0, v(.flap), v(.curl), sleep), side: -1, open: l0)
        right = Wing(points: Self.wing(r0, v(.flap), v(.curl), sleep), side: 1, open: r0)
        earTurn = (v(.earL), v(.earR))
        room = look.room

        slip = v(.sad); kick = v(.kick); drop = 1.5 * max(0, slip)
        let footX = 1.7 * slip
        reach = max(0, v(.y)) / 0.95
        let sy = max(0.5, 1 + v(.squash)), sx = 1 - v(.squash) * 0.75
        headLocal = CGAffineTransform(translationX: 0, y: v(.reach)).translatedBy(x: 0, y: 9).rotated(by: v(.nod) * .pi / 180).translatedBy(x: 0, y: -9)

        // The loop.
        let f = v(.flight)
        flight = f > 0.0005 && f < 0.9995 ? f : nil
        var fx: CGFloat = 0, fy: CGFloat = 0, turn: CGFloat = 0, small: CGFloat = 1
        if let f = flight {
            let u = Self.eased(f), at = Self.loop(u, room: look.room)
            fx = at.x; fy = at.y; turn = 2 * .pi * u
            tuck = min(1, sin(.pi * u) * 3)
            small = 1 - 0.36 * min(1, sin(.pi * u) * 1.9)
        } else if let loose = look.loose {
            turn = loose.turn * .pi / 180
            tuck = loose.tuck
        } else { tuck = 0 }

        let middle: CGFloat = look.loose == nil ? 11 : Self.middle
        let pose = CGAffineTransform(translationX: 0, y: middle + fy).rotated(by: turn).scaledBy(x: small, y: small).translatedBy(x: 0, y: -middle)
            .translatedBy(x: footX, y: 0).rotated(by: v(.rot) * .pi / 180).scaledBy(x: sx, y: sy).translatedBy(x: -footX, y: drop)

        // Measure the pose, then fit it: it may reach `depth` below the edge, never more, and stays inside its room.
        var lo = -CGFloat.infinity, hi = CGFloat.infinity, l = CGFloat.infinity, r = -CGFloat.infinity
        func see(_ q: CGPoint, _ t: CGAffineTransform) {
            let q = q.applying(t)
            lo = max(lo, q.y); hi = min(hi, q.y); l = min(l, q.x); r = max(r, q.x)
        }
        for w in [left, right] { for i in [2, 4, 6, 8] { see(pt(w.points[i].x * w.side, w.points[i].y), pose) } }
        let inHead = headLocal.concatenating(pose)
        for side in [CGFloat(-1), 1] {
            see(pt(2.5, 6.3), Self.ear(side, side < 0 ? earTurn.left : earTurn.right).concatenating(inHead))
            see(pt(6.9 * side, 12.2), inHead)
        }
        see(pt(0, 18), pose); see(pt(0, 1.8), pose)
        var g: CGFloat = 0.95, up: CGFloat = 0
        let wide = 2 * look.room - 2.2
        if flight != nil {
            g = min(0.95, (look.depth - 1) / (lo - hi), wide / (r - l))
            up = min(0, look.depth - 0.1 - lo * g)
            if hi * g + up < 0.7 { up = 0.7 - hi * g }
        } else if look.loose != nil {
            g = 0.95
        } else {
            g = min(0.95, look.depth / lo, wide / (r - l))
        }
        let edge = look.room - 1.1
        if fx + r * g > edge { fx = edge - r * g } else if fx + l * g < -edge { fx = -edge - l * g }
        scale = g
        body = pose.concatenating(CGAffineTransform(a: g, b: 0, c: 0, d: g, tx: fx + v(.x), ty: up + v(.y)))
        head = headLocal.concatenating(body)
        let a = -(turn + (v(.rot) + v(.nod)) * .pi / 180)
        light = pt(-0.52 * cos(a) + 0.62 * sin(a), -0.52 * sin(a) - 0.62 * cos(a))
    }

    // MARK: wings

    /// From the folded cloak (0) to the spread wing (1). `flap` turns it at the shoulder in degrees, `tip` follows it.
    private static func wing(_ o: CGFloat, _ flap: CGFloat, _ tip: CGFloat, _ sleep: CGFloat) -> [CGPoint] {
        let q = clamp(o, -0.12, 1.15), c = clamp(q)
        return (0..<11).map { i in
            let shut = mix(folded[i], wrapped[i], sleep)
            var p = mix(shut, spread[i], q)
            // It swings out in an arc while it unfolds.
            p.y += sin(c * .pi) * 2.2 * (i < 2 ? 0 : i < 3 ? 0.6 : 1)
            let a = (i == 2 || i == 3 ? flap : i >= 4 && i < 10 ? flap * 0.35 + tip * 0.65 : 0) * .pi / 180 * c
            if a != 0 {
                let d = pt(p.x - 3.2, p.y - 9.4)
                p = pt(d.x * cos(a) - d.y * sin(a) + 3.2, d.x * sin(a) + d.y * cos(a) + 9.4)
            }
            return p
        }
    }

    static func outline(_ w: Wing) -> CGPath {
        let p = CGMutablePath(), q = w.points.map { pt($0.x * w.side, $0.y) }
        p.move(to: q[0])
        for i in stride(from: 1, to: 11, by: 2) { p.addQuadCurve(to: q[i + 1], control: q[i]) }
        p.closeSubpath()
        return p
    }

    /// The two fingers that hold the skin.
    static func bones(_ w: Wing) -> CGPath {
        let p = CGMutablePath(), q = w.points.map { pt($0.x * w.side, $0.y) }
        for i in [6, 8] { p.move(to: q[2]); p.addLine(to: q[i]) }
        return p
    }

    /// The hem of the folded wing, from the shoulder around to the outer tip.
    static func hem(_ w: Wing) -> CGPath {
        let p = CGMutablePath(), q = w.points.map { pt($0.x * w.side, $0.y) }
        p.move(to: q[8]); p.addQuadCurve(to: q[10], control: q[9])
        p.addLine(to: q[0]); p.addQuadCurve(to: q[2], control: q[1])
        return p
    }

    /// The fine light ribs on the folded wing.
    static func ribs(_ w: Wing) -> CGPath {
        let p = CGMutablePath(), q = w.points, s = w.side
        let bend = max(5.6, (q[2].y - q[6].y) * 0.56)
        p.move(to: pt((q[2].x - 0.9) * s, q[2].y - 1))
        p.addQuadCurve(to: pt((q[6].x + 0.5) * s, q[6].y + 0.8), control: pt((q[2].x - 1.5) * s, q[2].y - bend))
        p.move(to: pt((q[2].x - 3) * s, q[2].y - (w.points[0].y > 9 ? 1 : 2)))
        p.addQuadCurve(to: pt((q[8].x + 0.6) * s, q[8].y + 0.9), control: pt((q[2].x - 4) * s, q[2].y - bend))
        return p
    }

    // MARK: legs and head

    /// Two feet on the edge. `sad` 1: the left one has slipped off and hangs in the air, `kick` reaches up again.
    var legs: (left: CGPath, right: CGPath) {
        let top = -0.8 + tuck * 4
        let r = CGMutablePath(), l = CGMutablePath()
        r.move(to: pt(1.6, 4.6)); r.addLine(to: pt(1.7, top - drop - reach))
        l.move(to: pt(-1.6, 4.6))
        l.addQuadCurve(to: pt(-1.7 - slip * (3.6 - 2.4 * kick), top + slip * (2.6 - 2.9 * kick) - reach), control: pt(-1.65 - 1.6 * slip, 1.9 + slip * 2))
        return (l, r)
    }

    private static func ear(_ side: CGFloat, _ turn: CGFloat) -> CGAffineTransform {
        CGAffineTransform(translationX: 3.7 * side, y: 15.3).scaledBy(x: side, y: 1).rotated(by: -turn * .pi / 180)
    }

    /// Ear to head coordinates.
    var ears: [CGAffineTransform] { [Self.ear(-1, earTurn.left), Self.ear(1, earTurn.right)] }

    nonisolated(unsafe) static let nosePath: CGPath = {
        let p = CGMutablePath()
        p.move(to: pt(-0.8, 9.3)); p.addQuadCurve(to: pt(0.8, 9.3), control: pt(0, 8.8))
        p.addQuadCurve(to: pt(0, 10.2), control: pt(0.55, 10.1)); p.addQuadCurve(to: pt(-0.8, 9.3), control: pt(-0.55, 10.1))
        p.closeSubpath()
        return p
    }()

    /// The thin light rim is the outer half of a stroke around every part. Paths in points, grouped by stroke width (in units).
    var rim: [(width: CGFloat, path: CGPath)] {
        let legs = CGMutablePath(), thin = CGMutablePath(), ears = CGMutablePath(), wings = CGMutablePath()
        let l = self.legs
        legs.addPath(l.left, transform: body); legs.addPath(l.right, transform: body)
        thin.addPath(Self.bodyPath, transform: body)
        thin.addPath(Self.headPath, transform: head)
        for w in [left, right] { (w.isOpen ? wings : thin).addPath(Self.outline(w), transform: body) }
        for e in self.ears { ears.addPath(Self.earPath, transform: e.concatenating(head)) }
        return [(2.45, legs), (0.95, thin), (1.25, ears), (1.9, wings)]
    }

    /// What one unit of a line width is in points.
    var stroke: CGFloat { sqrt(abs(body.a * body.d - body.b * body.c)) }

    /// What the bat itself covers, rim included (without its feet, rings, trail and letters).
    var bounds: CGRect {
        rim.dropFirst().filter { !$0.path.isEmpty }.reduce(CGRect.null) { $0.union($1.path.boundingBoxOfPath.insetBy(dx: -$1.width / 2 * stroke, dy: -$1.width / 2 * stroke)) }
    }

    // MARK: the loop

    private static func eased(_ u: CGFloat) -> CGFloat {
        let e = u < 0.5 ? 2 * u * u : 1 - pow(-2 * u + 2, 2) / 2
        return e * 0.6 + u * 0.4
    }

    private static func bump(_ u: CGFloat, _ c: CGFloat, _ w: CGFloat) -> CGFloat {
        let d = (u - c) / w
        return abs(d) < 1 ? pow(cos(d * .pi / 2), 2) : 0
    }

    /// It hangs at the top of the loop, head inwards, so it is upright at the bottom.
    private static func loop(_ u: CGFloat, room: CGFloat) -> CGPoint {
        pt(min(23, max(0, room - 9)) * sin(2 * .pi * u), 5 * bump(u, 0.49, 0.4) - 2.5 * bump(u, 0.87, 0.13))
    }

    /// The mint streak behind it, and its opacity.
    var trail: (path: CGPath, alpha: CGFloat)? {
        guard let f = flight else { return nil }
        let u = Self.eased(f)
        var a: [CGPoint] = [], b: [CGPoint] = []
        for j in 0...14 {
            let k = CGFloat(j) / 14, w = u - min(0.3, u) * k
            let p0 = Self.loop(w, room: room), p1 = Self.loop(w - 0.005, room: room)
            let dx = p0.x - p1.x, dy = p0.y - p1.y, d = max(0.0001, hypot(dx, dy)), t = 1.4 * (1 - k)
            a.append(pt(p0.x - dy / d * t, p0.y + 10 + dx / d * t))
            b.insert(pt(p0.x + dy / d * t, p0.y + 10 - dx / d * t), at: 0)
        }
        let p = CGMutablePath()
        p.addLines(between: a + b)
        p.closeSubpath()
        return (p, 0.55 * sin(.pi * f))
    }

    // MARK: echo

    struct Ring { var path: CGPath; var width: CGFloat; var alpha: CGFloat }

    /// A sound wave beside the head at `f` 0...1 of its way out.
    static func ring(_ side: CGFloat, _ f: CGFloat, room: CGFloat) -> Ring? {
        guard f > 0, f < 1 else { return nil }
        let fit = min(1, (room - 5) / 12.2)
        let r = (4.6 + 10.4 * (1 - pow(1 - f, 1.5))) * fit, a = (42 - 6 * f) * .pi / 180
        let p = CGMutablePath(), mid: CGFloat = side > 0 ? 0 : .pi
        p.addArc(center: pt((4 + (1 - fit) * 5) * side, 12), radius: r, startAngle: mid - a, endAngle: mid + a, clockwise: false)
        return Ring(path: p, width: 1.45 - 0.5 * f, alpha: min(1, f * 8) * pow(1 - f, 0.8))
    }

    private static func closed(_ start: CGPoint, _ curves: [(CGPoint, CGPoint, CGPoint)]) -> CGPath {
        let p = CGMutablePath()
        p.move(to: start)
        for (a, b, c) in curves { p.addCurve(to: c, control1: a, control2: b) }
        p.closeSubpath()
        return p
    }
}
