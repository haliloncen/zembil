import AppKit

/// Draws the whole Tekir: the same head as at home, and behind it a soft body along a spine, four legs in white socks and the
/// ringed tail. Lying in his place he looks exactly as `CatArt` draws him, so nobody sees the one take over from the other.
final class CatBodyArt: MascotArt {
    /// A pair of legs: grey line, fur, sock, toes.
    @MainActor private final class Pair {
        let line: CAShapeLayer, fur: CAShapeLayer, sock: CAShapeLayer, toes: CAShapeLayer
        init(_ art: MascotArt, _ color: RGB, width: CGFloat) {
            line = art.shape(nil, stroke: RGB(hex: 0x8D96A8), 0.85, width: width + 1.1)
            fur = art.shape(nil, stroke: color, width: width)
            sock = art.shape(nil, stroke: CatHead.white, width: width)
            toes = art.shape(nil, stroke: RGB(hex: 0xA9B1BF), width: 0.8)
        }
    }

    private struct Leg { var from: CGPoint, knee: CGPoint, to: CGPoint }

    private var tail: CAShapeLayer!, rings: CAShapeLayer!, tip: CAShapeLayer!
    private var trunk: CAShapeLayer!, trunkRim: CAShapeLayer!, belly: CAShapeLayer!, stripes: CAShapeLayer!, flanks: CAShapeLayer!
    private var legs: Pair!, kicking: Pair!, arms: Pair!, frontArms: Pair!
    private var head: CatHead!
    private var smear: CAShapeLayer!

    override func build() {
        let fur = CatHead.fur, dark = CatHead.dark, back = RGB(hex: 0x7C8596)
        legs = Pair(self, back, width: 5.2)
        tail = shape(nil, stroke: fur, width: 4.2)
        rings = shape(nil, stroke: dark, width: 4.2)
        rings.lineCap = .butt
        tip = shape(nil, stroke: dark, width: 4.2)
        trunk = shape(back)
        belly = shape(RGB(hex: 0xD5DAE4))
        trunkRim = shape(nil, stroke: CatHead.light, 0.42, width: 0.6)
        stripes = shape(nil, stroke: dark, width: 1.5)
        flanks = shape(nil, stroke: dark, width: 1.5)
        kicking = Pair(self, back, width: 5.2)
        arms = Pair(self, fur, width: 6.2)
        head = CatHead(self)
        smear = shape(CatHead.white)
        frontArms = Pair(self, fur, width: 6.2)
    }

    func draw(_ c: CatPlayer) {
        let down = clamp(c.belly.x)
        drawTail(c)
        drawTrunk(c, down)

        let a = (c.hip.p - c.chest.p).unit, hips = c.hipSize.x
        let hind = [CGFloat(-1), 1].enumerated().map { i, side -> Leg in
            // Lying they are folded away under the body, hanging they come out at its end.
            let s = a.across.x < 0 ? -side : side
            return leg(from: c.hip.p + a * (hips * 0.35 * down) + a.across * (s * hips * 0.42), to: c.feet[i].p, length: 10, out: a.across * s)
        }
        draw(c.feetInFront ? kicking : legs, hind, sock: 5)
        draw(c.feetInFront ? legs : kicking, [], sock: 5)

        var behind: [Leg] = [], front: [Leg] = []
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            // In front of the face the arm comes round the cheek, never across an eye.
            if c.pawsInFront[i] {
                front.append(leg(from: c.head.p + pt(side * 8.2, 6.2), to: c.hands[i].p, length: 12, out: pt(side, 0.5)))
            } else { behind.append(leg(from: c.chest.p + pt(side * 4.4, -2.2), to: c.hands[i].p, length: 11, out: pt(side, 0.4))) }
        }
        draw(arms, behind, sock: 10)
        draw(frontArms, front, sock: 10)
        drawSmear(c.smear)

        // The head turns and moves as a whole; stretch and squash sit on the chin, as they do at home.
        let p = c.face.pose, sy = max(0.3, 1 + CGFloat(p[.squash])), sx = pow(sy, -0.75)
        let lag = clamp((c.chest.p.y - c.head.p.y - 3.4) * 0.5, -5, 5)
        let place = CGAffineTransform(translationX: c.head.p.x, y: c.head.p.y + 7.8).rotated(by: c.turn.x * .pi / 180)
        var m = place.translatedBy(x: 0, y: -7.8)
        m.tx *= length(1); m.ty *= length(1)
        let o = place0
        // Around the drawing's own origin, not the layer's.
        head.layer.setAffineTransform(CGAffineTransform(translationX: -o.tx, y: -o.ty).concatenating(m).concatenating(CGAffineTransform(translationX: o.tx, y: o.ty)))
        let squash = CGAffineTransform(translationX: 0, y: 7.8).scaledBy(x: sx, y: sy).translatedBy(x: 0, y: -7.8)
        head.draw(p, at: .zero, squash, lag: lag)
    }

    // MARK: parts

    /// A knee where the leg is shorter than its bones; stretched out it is straight.
    private func leg(from: CGPoint, to: CGPoint, length: CGFloat, out: CGPoint) -> Leg {
        let d = to - from, free = max(0, length * length - d.dot(d))
        return Leg(from: from, knee: (from + to) * 0.5 + out * (min(sqrt(free) * 0.55, 5)), to: to)
    }

    private func draw(_ pair: Pair, _ list: [Leg], sock: CGFloat) {
        guard !list.isEmpty else {
            if pair.line.path != nil { for l in [pair.line, pair.fur, pair.sock, pair.toes] { l.path = nil } }
            return
        }
        let all = CGMutablePath(), socks = CGMutablePath(), toes = CGMutablePath()
        for l in list {
            all.move(to: l.from); all.addQuadCurve(to: l.to, control: l.knee)
            // The last part of the curve.
            let long = (l.knee - l.from).size * 0.5 + (l.to - l.knee).size * 0.5 + (l.to - l.from).size * 0.5
            let t = clamp(1 - sock / max(long, 0.1))
            let m0 = mix(l.from, l.knee, t), m1 = mix(l.knee, l.to, t)
            socks.move(to: mix(m0, m1, t)); socks.addQuadCurve(to: l.to, control: m1)
            let d = (l.to - l.knee).size > 0.5 ? (l.to - l.knee).unit : (l.to - l.from).unit
            for side in [CGFloat(-1), 1] {
                let q = l.to + d.across * (side * 1.05)
                toes.move(to: q + d * 0.6); toes.addLine(to: q + d * 2.2)
            }
        }
        set(pair.line, all); set(pair.fur, all); set(pair.sock, socks); set(pair.toes, toes)
    }

    private func drawTail(_ c: CatPlayer) {
        let q = c.tail.map(\.p), path = Self.line(q), n = q.count
        set(tail, path)
        set(rings, path)
        rings.lineDashPattern = [0, 5.0, 1.7, 2.4, 1.7, 60].map { NSNumber(value: Double(length($0))) }
        set(tip, Self.line([mix(q[n - 2], q[n - 1], 0.2), q[n - 1]]))
    }

    private func drawTrunk(_ c: CatPlayer, _ down: CGFloat) {
        let from = c.chest.p, to = c.hip.p, r0 = c.chestSize.x, r1 = c.hipSize.x, d = to - from
        set(trunk, Self.tube(from, to, r0, r1))
        set(trunkRim, Self.tube(from, to, r0, r1))
        // Stripes over the hips from behind, along the flanks from the front.
        let a = d.degrees, s = CGMutablePath(), f = CGMutablePath(), k = r1 / 8.3
        for (angle, out, inn) in [(CGFloat(-60), CGFloat(6.6), CGFloat(3.1)), (-25, 6.36, 3.5), (11, 7.0, 5.3)] {
            s.move(to: to + .direction(a + angle) * (out * k)); s.addLine(to: to + .direction(a + angle + 4) * (inn * k))
        }
        set(stripes, down < 0.98 ? s : nil)
        stripes.opacity = Float(1 - down)
        let n = d.unit.across
        for u in [CGFloat(0.34), 0.62, 0.9] {
            for side in [CGFloat(-1), 1] {
                let r = lerp(r0, r1, u), m = mix(from, to, u)
                f.move(to: m + n * (side * (r - 0.6))); f.addLine(to: m + n * (side * (r - 2.5)) + d.unit * 0.7)
            }
        }
        set(flanks, down > 0.02 ? f : nil)
        flanks.opacity = Float(down)
        set(belly, down > 0.02 ? Self.tube(mix(from, to, 0.2), mix(from, to, 0.96), r0 * 0.55, r1 * 0.60) : nil)
        belly.opacity = Float(down)
    }

    /// Two balls of fur with skin around them.
    static func tube(_ a: CGPoint, _ b: CGPoint, _ ra: CGFloat, _ rb: CGFloat) -> CGPath {
        let d = b - a, dist = d.size
        guard dist > abs(ra - rb) + 0.01 else { return ra > rb ? ellipse(a, ra, ra) : ellipse(b, rb, rb) }
        // The common tangents touch both at the same angle from the axis.
        let axis = atan2(d.y, d.x), t = acos(clamp((ra - rb) / dist, -1, 1))
        let p = CGMutablePath()
        p.addArc(center: a, radius: ra, startAngle: axis + t, endAngle: axis - t + 2 * .pi, clockwise: false)
        p.addArc(center: b, radius: rb, startAngle: axis - t, endAngle: axis + t, clockwise: false)
        p.closeSubpath()
        return p
    }

    /// What the eye keeps of a paw that is too fast for it.
    private func drawSmear(_ q: [CGPoint]) {
        guard q.count > 2, (q[q.count - 1] - q[0]).size > 5 else { smear.path = nil; return }
        var left: [CGPoint] = [], right: [CGPoint] = []
        for i in 0..<q.count {
            let along = (q[min(i + 1, q.count - 1)] - q[max(i - 1, 0)]).unit, w = 3.0 * CGFloat(i) / CGFloat(q.count - 1)
            left.append(q[i] + along.across * w); right.append(q[i] - along.across * w)
        }
        let p = CGMutablePath()
        p.addPath(Self.line(left))
        for r in right.reversed() { p.addLine(to: r) }
        p.closeSubpath()
        set(smear, p)
        smear.opacity = 0.42
    }
}
