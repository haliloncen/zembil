import CoreGraphics

/// A damped spring for lengths in points. Like PanelKit's `Spring`, but it ends by distance and not by a share of its
/// target: an edge at x = 1700 must not jump by a point at the end.
/// Two edges that share value, speed and target stay together to the last bit, which keeps moving tiles without gaps.
struct Glide: Equatable {
    private(set) var value: Double
    private(set) var velocity: Double = 0
    private(set) var target: Double
    var response: Double
    var damping: Double
    /// The end of the movement: closer and slower than this is there.
    var precision: Double

    init(_ value: Double, response: Double = 0.3, damping: Double = 0.86, precision: Double = 0.1) {
        self.value = value
        self.target = value
        self.response = response
        self.damping = damping
        self.precision = precision
    }

    var isLive: Bool { value != target || velocity != 0 }

    mutating func animate(to target: Double, response: Double? = nil, damping: Double? = nil) {
        self.target = target
        if let response { self.response = response }
        if let damping { self.damping = damping }
    }

    mutating func jump(to value: Double) {
        self.value = value
        target = value
        velocity = 0
    }

    /// A point between two edges moves with a share of their speeds.
    static func between(_ a: Glide, _ b: Glide, _ share: Double) -> Glide {
        var result = a
        result.value += (b.value - a.value) * share
        result.velocity += (b.velocity - a.velocity) * share
        result.target += (b.target - a.target) * share
        return result
    }

    /// True while it moves.
    @discardableResult
    mutating func step(_ dt: Double) -> Bool {
        guard isLive else { return false }
        let w = 2 * Double.pi / max(response, 0.001)
        let steps = max(1, Int((dt / 0.002).rounded(.up)))
        let h = dt / Double(steps)
        for _ in 0 ..< steps {
            velocity += (w * w * (target - value) - 2 * damping * w * velocity) * h
            value += velocity * h
        }
        if abs(target - value) < precision, abs(velocity) < precision * 40 {
            value = target
            velocity = 0
            return false
        }
        return true
    }
}

/// Four edges, each on its own spring.
struct GlideRect: Equatable {
    var left: Glide, top: Glide, right: Glide, bottom: Glide

    init(_ rect: CGRect, response: Double = 0.3, damping: Double = 0.86) {
        left = Glide(rect.minX, response: response, damping: damping)
        top = Glide(rect.minY, response: response, damping: damping)
        right = Glide(rect.maxX, response: response, damping: damping)
        bottom = Glide(rect.maxY, response: response, damping: damping)
    }

    var rect: CGRect { CGRect(x: left.value, y: top.value, width: max(0, right.value - left.value), height: max(0, bottom.value - top.value)) }
    var targetRect: CGRect { CGRect(x: left.target, y: top.target, width: right.target - left.target, height: bottom.target - top.target) }
    var isLive: Bool { left.isLive || top.isLive || right.isLive || bottom.isLive }

    mutating func jump(to rect: CGRect) {
        left.jump(to: rect.minX)
        top.jump(to: rect.minY)
        right.jump(to: rect.maxX)
        bottom.jump(to: rect.maxY)
    }

    mutating func animate(to rect: CGRect, response: Double? = nil, damping: Double? = nil) {
        left.animate(to: rect.minX, response: response, damping: damping)
        top.animate(to: rect.minY, response: response, damping: damping)
        right.animate(to: rect.maxX, response: response, damping: damping)
        bottom.animate(to: rect.maxY, response: response, damping: damping)
    }

    /// The edges that lead arrive first, so the shape stretches towards where it goes and gathers again.
    mutating func flow(to rect: CGRect, leading: Double, trailing: Double, damping: Double) {
        let goesRight = rect.midX > self.rect.midX, goesDown = rect.midY > self.rect.midY
        left.animate(to: rect.minX, response: goesRight ? trailing : leading, damping: damping)
        right.animate(to: rect.maxX, response: goesRight ? leading : trailing, damping: damping)
        top.animate(to: rect.minY, response: goesDown ? trailing : leading, damping: damping)
        bottom.animate(to: rect.maxY, response: goesDown ? leading : trailing, damping: damping)
    }

    @discardableResult
    mutating func step(_ dt: Double) -> Bool {
        let a = left.step(dt), b = top.step(dt), c = right.step(dt), d = bottom.step(dt)
        return a || b || c || d
    }

    /// Nothing but this edge, with its present speed: where a new pane grows from.
    func sliver(at edge: PaneEdge) -> GlideRect {
        var result = self
        switch edge {
        case .left: result.right = left
        case .right: result.left = right
        case .top: result.bottom = top
        case .bottom: result.top = bottom
        }
        return result
    }

    /// The part of this rectangle that `inner` is of `outer`.
    func part(_ inner: CGRect, of outer: CGRect) -> GlideRect {
        func share(_ value: CGFloat, _ start: CGFloat, _ length: CGFloat) -> Double { length > 0 ? (value - start) / length : 0 }
        var result = self
        result.left = .between(left, right, share(inner.minX, outer.minX, outer.width))
        result.right = .between(left, right, outer.width > 0 ? share(inner.maxX, outer.minX, outer.width) : 1)
        result.top = .between(top, bottom, share(inner.minY, outer.minY, outer.height))
        result.bottom = .between(top, bottom, outer.height > 0 ? share(inner.maxY, outer.minY, outer.height) : 1)
        return result
    }

    static func union(_ rects: [GlideRect]) -> GlideRect? {
        guard var result = rects.first else { return nil }
        for rect in rects.dropFirst() {
            if rect.left.value < result.left.value { result.left = rect.left }
            if rect.top.value < result.top.value { result.top = rect.top }
            if rect.right.value > result.right.value { result.right = rect.right }
            if rect.bottom.value > result.bottom.value { result.bottom = rect.bottom }
        }
        return result
    }
}
