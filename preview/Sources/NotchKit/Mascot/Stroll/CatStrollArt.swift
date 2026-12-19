import AppKit

/// Draws Tekir out for a stroll. Lying at home it is the same drawing as `CatBodyArt` (same head, trunk, socks and ringed
/// tail), so the hand-over is not seen; standing it turns into a profile: the far legs darker behind the body, the near ones
/// in front, tabby stripes over the back.
final class CatStrollArt: MascotArt {
    @MainActor private final class Pair {
        let line: CAShapeLayer, fur: CAShapeLayer, sock: CAShapeLayer, toes: CAShapeLayer
        init(_ art: MascotArt, _ color: RGB, width: CGFloat) {
            line = art.shape(nil, stroke: RGB(hex: 0x8D96A8), 0.85, width: width + 1.1)
            fur = art.shape(nil, stroke: color, width: width)
            sock = art.shape(nil, stroke: CatHead.white, width: width)
            toes = art.shape(nil, stroke: RGB(hex: 0xA9B1BF), width: 0.8)
        }

        func width(_ w: CGFloat, _ art: MascotArt) {
            let lw = art.length(w)
            guard abs(fur.lineWidth - lw) > 0.01 else { return }
            fur.lineWidth = lw
            sock.lineWidth = lw
            line.lineWidth = art.length(w + 1.1)
        }
    }

    private struct Leg { var from: CGPoint, knee: CGPoint, to: CGPoint }

    private var tail: CAShapeLayer!, rings: CAShapeLayer!, tip: CAShapeLayer!
    private var trunk: CAShapeLayer!, trunkRim: CAShapeLayer!, belly: CAShapeLayer!, stripes: CAShapeLayer!, flanks: CAShapeLayer!, back: CAShapeLayer!
    private var backHind: Pair!, backFore: Pair!, frontHind: Pair!, frontFore: Pair!
    private var head: CatHead!

    override func build() {
        let fur = CatHead.fur, dark = CatHead.dark, shade = RGB(hex: 0x7C8596)
        backHind = Pair(self, shade, width: 5.2)
        backFore = Pair(self, shade, width: 5.2)
        tail = shape(nil, stroke: fur, width: 4.2)
        rings = shape(nil, stroke: dark, width: 4.2)
        rings.lineCap = .butt
        tip = shape(nil, stroke: dark, width: 4.2)
        trunk = shape(shade)
        belly = shape(RGB(hex: 0xD5DAE4))
        trunkRim = shape(nil, stroke: CatHead.light, 0.42, width: 0.6)
        stripes = shape(nil, stroke: dark, width: 1.5)
        flanks = shape(nil, stroke: dark, width: 1.5)
        back = shape(nil, stroke: dark, width: 1.6)
        frontHind = Pair(self, fur, width: 5.2)
        frontFore = Pair(self, fur, width: 6.2)
        head = CatHead(self)
    }

    func draw(_ c: CatWalker) {
        let pr = clamp(c.profile.x), down = clamp(c.belly.x), f = c.facing.x
        drawTail(c)
        drawTrunk(c, down, pr)

        let r = c.roots(), standing = pr >= 0.5
        let foreLength = lerp(11, 8.8, pr), hindLength = lerp(10, 9.8, pr)
        // Lying the knees go outwards as at home; standing they bend backwards.
        let axis = (c.hip.p - c.chest.p).unit, s: CGFloat = axis.across.x < 0 ? -1 : 1
        let outs = [mix(pt(1, 0.4), pt(-f, 0.1), pr), mix(pt(-1, 0.4), pt(-f, 0.1), pr),
                    mix(axis.across * s, pt(-f * 1.2, 0), pr), mix(axis.across * -s, pt(-f * 1.2, 0), pr)]
        let legs = (0..<4).map { i in leg(from: r[i], to: c.paws[i].p, length: i < 2 ? foreLength : hindLength, out: outs[i]) }
        for p in [backHind!, backFore!, frontHind!] { p.width(lerp(5.2, 4.4, pr), self) }
        frontFore.width(lerp(6.2, 4.8, pr), self)
        let sockFore = lerp(10, 4.4, pr), sockHind = lerp(5, 4, pr)
        draw(backHind, [legs[3]] + (standing ? [] : [legs[2]]), sock: sockHind)
        draw(backFore, standing ? [legs[1]] : [], sock: sockFore)
        draw(frontHind, standing ? [legs[2]] : [], sock: sockHind)
        draw(frontFore, [legs[0]] + (standing ? [] : [legs[1]]), sock: sockFore)

        // The head turns and moves as a whole, as `CatBodyArt` does it.
        let p = c.face.pose, sy = max(0.3, 1 + CGFloat(p[.squash])), sx = pow(sy, -0.75)
        let lag = clamp(-c.head.v.y * 0.012, -3, 3)
        let place = CGAffineTransform(translationX: c.head.p.x, y: c.head.p.y + 7.8).rotated(by: c.turn.x * .pi / 180)
        var m = place.translatedBy(x: 0, y: -7.8)
        m.tx *= length(1); m.ty *= length(1)
        let o = place0
        head.layer.setAffineTransform(CGAffineTransform(translationX: -o.tx, y: -o.ty).concatenating(m).concatenating(CGAffineTransform(translationX: o.tx, y: o.ty)))
        let squash = CGAffineTransform(translationX: 0, y: 7.8).scaledBy(x: sx, y: sy).translatedBy(x: 0, y: -7.8)
        head.draw(p, at: .zero, squash, lag: lag)

        // Curled up it rolls as a whole.
        if c.spin != 0 {
            let pivot = pt(c.x, -CatWalker.ballRadius).applying(o)
            root.setAffineTransform(CGAffineTransform(translationX: pivot.x, y: pivot.y).rotated(by: c.spin).translatedBy(x: -pivot.x, y: -pivot.y))
        } else if root.affineTransform() != .identity {
            root.setAffineTransform(.identity)
        }
    }

    // MARK: parts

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

    private func drawTail(_ c: CatWalker) {
        let q = c.tail.map(\.p), path = Self.line(q), n = q.count
        set(tail, path)
        set(rings, path)
        let dash = [0, 5.0, 1.7, 2.4, 1.7, 60].map { NSNumber(value: Double(length($0))) }
        if rings.lineDashPattern != dash { rings.lineDashPattern = dash }
        set(tip, Self.line([mix(q[n - 2], q[n - 1], 0.2), q[n - 1]]))
    }

    private func drawTrunk(_ c: CatWalker, _ down: CGFloat, _ pr: CGFloat) {
        let from = c.chest.p, to = c.hip.p, r0 = c.chestSize.x, r1 = c.hipSize.x, d = to - from
        let body = CatBodyArt.tube(from, to, r0, r1)
        set(trunk, body)
        set(trunkRim, body)
        // Lying: stripes over the hips seen from behind, as at home. Standing: tabby stripes across the back.
        let a = d.degrees, s = CGMutablePath(), k = r1 / 8.3
        for (angle, out, inn) in [(CGFloat(-60), CGFloat(6.6), CGFloat(3.1)), (-25, 6.36, 3.5), (11, 7.0, 5.3)] {
            s.move(to: to + .direction(a + angle) * (out * k)); s.addLine(to: to + .direction(a + angle + 4) * (inn * k))
        }
        let hips = (1 - down) * (1 - pr)
        set(stripes, hips > 0.02 ? s : nil)
        stripes.opacity = Float(hips)
        if pr > 0.02, d.size > 2 {
            let b = CGMutablePath(), n = d.unit.across, upward = n.y < 0 ? n : n * -1
            for u in [CGFloat(0.22), 0.46, 0.7, 0.9] {
                let r = lerp(r0, r1, u), m = mix(from, to, u)
                b.move(to: m + upward * (r - 0.3)); b.addLine(to: m + upward * (r - 2.9) + d.unit * 0.8)
            }
            set(back, b)
            back.opacity = Float(pr * (1 - clamp(c.ball.x * 2)))
        } else { set(back, nil) }
        let f = CGMutablePath(), n = d.unit.across
        for u in [CGFloat(0.34), 0.62, 0.9] {
            for side in [CGFloat(-1), 1] {
                let r = lerp(r0, r1, u), m = mix(from, to, u)
                f.move(to: m + n * (side * (r - 0.6))); f.addLine(to: m + n * (side * (r - 2.5)) + d.unit * 0.7)
            }
        }
        set(flanks, down > 0.02 ? f : nil)
        flanks.opacity = Float(down)
        set(belly, down > 0.02 ? CatBodyArt.tube(mix(from, to, 0.2), mix(from, to, 0.96), r0 * 0.55, r1 * 0.60) : nil)
        belly.opacity = Float(down)
    }
}
