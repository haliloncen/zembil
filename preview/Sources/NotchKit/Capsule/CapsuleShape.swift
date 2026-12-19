import CoreGraphics
import Foundation

/// One piece of glass: a capsule in the menu bar, or that capsule as the neck of a card hanging below it.
/// Everything between the two is a valid shape as well. Centred on x = 0, y down from the top of the screen.
struct CapsuleShape: Equatable {
    /// Width of the part in the menu bar and of the part below it.
    var head: CGFloat
    var body: CGFloat
    var top: CGFloat
    var bottom: CGFloat
    /// Where the part below begins.
    var shoulder: CGFloat
    var radius: CGFloat = 12
    var alpha: CGFloat = 1
    /// How far the lower part sticks out on each side while it moves; nil: as far as its depth lets it.
    var spread: CGFloat?

    static let cardRadius: CGFloat = 22
    static let flare: CGFloat = 9

    init(head: CGFloat, body: CGFloat, top: CGFloat, bottom: CGFloat, shoulder: CGFloat, radius: CGFloat = 12, alpha: CGFloat = 1) {
        self.head = head; self.body = body; self.top = top; self.bottom = bottom; self.shoulder = shoulder; self.radius = radius; self.alpha = alpha
    }

    init(_ l: IslandLayout, radius: CGFloat) {
        self.init(head: l.neck > 0 ? l.neck : l.width, body: l.width, top: l.top, bottom: l.top + l.height, shoulder: l.top + l.shoulder, radius: radius, alpha: l.visible ? 1 : 0)
    }

    static func smooth(_ x: CGFloat) -> CGFloat { let t = min(1, max(0, x)); return t * t * (3 - 2 * t) }

    /// 0: a capsule, 1: a card with everything in place.
    var openness: CGFloat { Self.smooth((bottom - shoulder - 8) / 44) }

    /// How far the lower part sticks out on each side by now: the deeper it hangs, the wider it gets.
    var reach: CGFloat { max(0, body - head) / 2 * Self.smooth((bottom - shoulder) / 40) }
    private var wing: CGFloat { min(spread ?? reach, max(0, body - head) / 2, 4 * max(0, bottom - shoulder)) }

    var width: CGFloat { max(1, head + 2 * wing) }
    var height: CGFloat { max(1, bottom - top) }
    var isPlain: Bool { wing < 0.5 }

    /// The corner radius while it is plain.
    var corner: CGFloat { min(radius, height / 2, width / 2) }

    /// In its own frame: x from its left edge, y from its top.
    func path() -> CGPath {
        let w = width, h = height, wing = isPlain ? 0 : wing
        guard wing > 0 else { return CGPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: h), cornerWidth: corner, cornerHeight: corner, transform: nil) }
        let s = shoulder - top, depth = h - s
        let low = min(Self.cardRadius, max(min(radius, depth), depth * 0.6), w / 2)
        let flare = min(Self.flare, wing / 2, s / 2)
        let high = max(0, min(Self.cardRadius, depth - low, wing - flare))
        let r = min(radius, head / 2, s / 2)
        let l = wing, R = w - wing
        let p = CGMutablePath()
        p.move(to: CGPoint(x: l + r, y: 0))
        func turn(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ r: CGFloat) {
            p.addArc(tangent1End: CGPoint(x: x1, y: y1), tangent2End: CGPoint(x: x2, y: y2), radius: r)
        }
        turn(R, 0, R, s, r)
        turn(R, s, w, s, flare)
        turn(w, s, w, h, high)
        turn(w, h, 0, h, low)
        turn(0, h, 0, s, low)
        turn(0, s, l, s, high)
        turn(l, s, l, 0, flare)
        turn(l, 0, R, 0, r)
        p.closeSubpath()
        return p
    }
}

/// A damped spring that keeps its speed when it gets a new goal.
struct Glide {
    private(set) var value: CGFloat
    private(set) var goal: CGFloat
    private(set) var speed: CGFloat = 0
    private let response: Double, damping: Double
    /// So close to the goal counts as there.
    private let slack: CGFloat

    init(_ value: CGFloat, response: Double = IslandSpring.response, damping: Double = IslandSpring.damping, slack: CGFloat = 0.05) {
        self.value = value; goal = value; self.response = response; self.damping = damping; self.slack = slack
    }

    mutating func go(to new: CGFloat) { goal = new }
    mutating func jump(to new: CGFloat) { value = new; goal = new; speed = 0 }
    var isMoving: Bool { value != goal || speed != 0 }

    mutating func step(_ dt: Double) {
        guard isMoving else { return }
        let w = 2 * Double.pi / response, n = max(1, Int((dt / 0.004).rounded(.up))), h = CGFloat(dt / Double(n))
        for _ in 0..<n {
            speed += (CGFloat(w * w) * (goal - value) - CGFloat(2 * damping * w) * speed) * h
            value += speed * h
        }
        if abs(goal - value) < slack, abs(speed) < slack * 40 { jump(to: goal) }
    }
}

/// The shape on its way from where it is to where it should be.
struct CapsuleMotion {
    private var head: Glide, body: Glide, top: Glide, bottom: Glide, alpha: Glide
    /// The wings follow what the depth allows with a spring of their own, so they never jump out.
    private var spread: Glide
    private var rest: CapsuleShape

    init(_ s: CapsuleShape) {
        rest = s
        head = Glide(s.head); body = Glide(s.body); top = Glide(s.top); bottom = Glide(s.bottom)
        alpha = Glide(s.alpha, response: 0.2, damping: 1, slack: 0.004)
        spread = Glide(s.reach)
    }

    var goal: CapsuleShape { rest }

    mutating func go(to s: CapsuleShape) {
        rest = s
        head.go(to: s.head); body.go(to: s.body); top.go(to: s.top); bottom.go(to: s.bottom); alpha.go(to: s.alpha)
    }

    mutating func jump(to s: CapsuleShape) { self = CapsuleMotion(s) }

    var isMoving: Bool { [head, body, top, bottom, alpha, spread].contains(where: \.isMoving) }

    mutating func step(_ dt: Double) {
        head.step(dt); body.step(dt); top.step(dt); bottom.step(dt); alpha.step(dt)
        spread.go(to: plain.reach)
        spread.step(dt)
    }

    private var plain: CapsuleShape {
        CapsuleShape(head: head.value, body: body.value, top: top.value, bottom: bottom.value, shoulder: rest.shoulder, radius: rest.radius, alpha: min(1, max(0, alpha.value)))
    }

    var shape: CapsuleShape {
        var s = plain
        if isMoving { s.spread = max(0, spread.value) }
        return s
    }
}
