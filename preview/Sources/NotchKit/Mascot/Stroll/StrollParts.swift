import CoreGraphics
import Foundation
import QuartzCore

/// The parts of an outing one after the other, with the time spent in the current one. Shared by the creatures that are
/// drawn by their own art at home (the bat, the flame, the basket).
struct StrollRun: Equatable, Sendable {
    enum Now: Equatable, Sendable {
        case home, go(CGFloat, StrollGait), act(StrollAct, Double), settle
    }

    private(set) var queue = StrollQueue()
    private(set) var now = Now.home
    var clock = 0.0
    var hurry: Bool { queue.hurry }
    var isHome: Bool { now == .home }

    mutating func begin(_ o: StrollOuting) {
        queue = StrollQueue(parts: o.parts)
        next()
    }

    mutating func next() {
        clock = 0
        switch queue.next() {
        case .go(let x, let g): now = .go(x, g)
        case .act(let a, let s): now = .act(a, s)
        case nil: now = .settle
        }
    }

    /// Drops what is left and does `parts` instead.
    mutating func instead(_ parts: [StrollPart], hurry: Bool) {
        queue = StrollQueue(parts: parts, hurry: hurry)
        next()
    }

    mutating func arrive() {
        now = .home
        clock = 0
    }

    var doing: String {
        switch now {
        case .home: return "home"
        case .go(_, let g): return g.rawValue
        case .act(let a, _): return a.rawValue
        case .settle: return "settle"
        }
    }
}

/// Face and limbs that ease towards what the moment wants, and back to the pose it had at home.
struct StrollFace: Equatable, Sendable {
    let base: MascotPose
    private var now: [MascotChannel: Soft] = [:]
    var want: [MascotChannel: Double] = [:]

    init(_ base: MascotPose) { self.base = base }

    mutating func step(_ h: Double, r: Double = 0.2) {
        for c in Set(now.keys).union(want.keys) {
            var s = now[c] ?? Soft(CGFloat(base[c]))
            s.pull(CGFloat(want[c] ?? base[c]), r: r, d: 1, h)
            now[c] = s
        }
    }

    subscript(_ c: MascotChannel) -> CGFloat { now[c]?.x ?? CGFloat(base[c]) }

    var pose: MascotPose {
        var p = base
        for (c, s) in now { p[c] = Double(s.x) }
        return p
    }

    /// Back as it was at home.
    var rested: Bool { want.isEmpty && now.allSatisfy { abs($0.value.x - CGFloat(base[$0.key])) < 0.02 && abs($0.value.v) < 0.3 } }
}

/// A blink now and then, on top of whatever the lids do.
struct StrollBlink: Equatable, Sendable {
    private var wait = 2.4, shut = -1.0

    mutating func step(_ h: Double, _ dice: inout MascotDice) {
        if shut >= 0 { shut += h; if shut > 0.14 { shut = -1 } ; return }
        wait -= h
        if wait <= 0 { shut = 0; wait = Double.random(in: 2.2...4.5, using: &dice) }
    }

    /// How open the lids may be right now.
    var open: Double { shut < 0 ? 1 : 1 - sin(.pi * min(1, shut / 0.14)) }
}

/// Little lights that fly, fall, lie on the ground a moment and go out. Units from home, y down, the ground at 0.
struct StrollSparks: Equatable, Sendable {
    struct Spark: Equatable, Sendable {
        var p: CGPoint
        var v: CGPoint
        var age = 0.0
        var life: Double
        var size: CGFloat
        var fall: CGFloat = 60
        /// It flies up and bursts into others.
        var rocket = false
    }

    private(set) var all: [Spark] = []
    var isEmpty: Bool { all.isEmpty }

    mutating func add(_ s: Spark) { if all.count < 40 { all.append(s) } }

    /// Returns where rockets burst.
    mutating func step(_ h: Double, top: CGFloat) -> [CGPoint] {
        var bursts: [CGPoint] = []
        let dt = CGFloat(h)
        for i in all.indices {
            var s = all[i]
            s.age += h
            s.v.y += s.fall * dt
            s.v = s.v * CGFloat(pow(0.35, h))
            s.p = s.p + s.v * dt
            if s.p.y > 0 { s.p.y = 0; s.v = pt(s.v.x * 0.3, 0) }
            if s.p.y < -top + 2 { s.p.y = -top + 2; s.v.y = max(0, s.v.y) }
            if s.rocket, s.age >= s.life || s.v.y > -8 { bursts.append(s.p); s.age = s.life + 1 }
            all[i] = s
        }
        all.removeAll { $0.age > $0.life }
        return bursts
    }

    /// Into two layers of `art` (hot and cooling), shifted into the art's own units.
    @MainActor
    static func draw(_ sparks: [Spark], into art: MascotArt, shift: CGPoint) {
        let hot = layer(art, "stroll.hot", RGB(hex: 0xFFE7A0)), warm = layer(art, "stroll.warm", RGB(hex: 0xFF7A3D))
        let a = CGMutablePath(), b = CGMutablePath()
        for s in sparks {
            let k = CGFloat(s.age / s.life), r = s.size * (1 - k * k)
            guard r > 0.05 else { continue }
            let c = s.p + shift
            (k < 0.45 ? a : b).addPath(star(c, r * 1.6, s.rocket ? 0 : CGFloat(s.age) * 3))
            if k < 0.45 { b.addPath(CGPath(ellipseIn: CGRect(x: c.x - r * 1.5, y: c.y - r * 1.5, width: 3 * r, height: 3 * r), transform: nil)) }
        }
        art.set(warm, b.isEmpty ? nil : b)
        art.set(hot, a.isEmpty ? nil : a)
        warm.opacity = 0.75
    }

    @MainActor
    private static func layer(_ art: MascotArt, _ name: String, _ fill: RGB) -> CAShapeLayer {
        if let l = art.root.sublayers?.first(where: { $0.name == name }) as? CAShapeLayer { return l }
        let l = art.shape(fill)
        l.name = name
        return l
    }

    /// A small four-pointed star.
    static func star(_ c: CGPoint, _ r: CGFloat, _ turn: CGFloat) -> CGPath {
        let p = CGMutablePath()
        for i in 0..<8 {
            let a = turn + CGFloat(i) * .pi / 4, d = i % 2 == 0 ? r : r * 0.36
            let q = pt(c.x + cos(a) * d, c.y + sin(a) * d)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        return p
    }
}
