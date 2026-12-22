import Foundation
import QuartzCore

/// Damped spring with response / damping-fraction parameters (same model as design B `Spring`).
/// Retargeting keeps position and velocity, so every animation is interruptible.
public struct Spring: Sendable {
    public private(set) var value: Double
    public private(set) var target: Double
    public private(set) var velocity: Double = 0
    public var response: Double
    public var damping: Double
    /// How near counts as arrived is a share of the target. For a place on a display, which says nothing about how far the
    /// way is, this stands in for the target.
    public var scale: Double?

    public init(_ value: Double, response: Double = 0.3, damping: Double = 0.86, scale: Double? = nil) {
        self.value = value
        self.target = value
        self.response = response
        self.damping = damping
        self.scale = scale
    }

    public mutating func animate(to t: Double, response r: Double? = nil, damping d: Double? = nil) {
        target = t
        if let r { response = r }
        if let d { damping = d }
    }

    public mutating func jump(to v: Double) {
        value = v
        target = v
        velocity = 0
    }

    /// Moves the whole motion, for a change of coordinates.
    public mutating func shift(by d: Double) {
        value += d
        target += d
    }

    public var isLive: Bool { value != target || velocity != 0 }

    /// Advances the spring; returns true while it is still moving.
    @discardableResult
    public mutating func step(_ dt: Double) -> Bool {
        guard isLive else { return false }
        let w = 2 * Double.pi / max(response, 0.001)
        let k = w * w
        let c = 2 * damping * w
        var n = max(1, Int((dt / 0.004).rounded(.up)))
        let h = dt / Double(n)
        while n > 0 {
            velocity += (k * (target - value) - c * velocity) * h
            value += velocity * h
            n -= 1
        }
        let s = scale ?? max(1, abs(target))
        if abs(target - value) < 0.0006 * s && abs(velocity) < 0.02 * s {
            value = target
            velocity = 0
            return false
        }
        return true
    }
}

/// Frame-interval statistics for one animation (display link callback timestamps).
public struct FrameStats: Sendable {
    public var label: String
    public var expectedMs: Double
    public private(set) var intervalsMs: [Double] = []
    public var startedAt: CFTimeInterval = CACurrentMediaTime()
    public var durationMs: Double = 0
    /// Time until the sheet is within 1 % of its travel (what the eye sees as "settled").
    public var visualMs: Double?
    /// Callbacks the display link left out; the clock made those frames by itself (see `Pacer`).
    public var linkSkips = 0

    public init(label: String, expectedMs: Double) {
        self.label = label
        self.expectedMs = expectedMs
    }

    public mutating func add(_ ms: Double) { intervalsMs.append(ms) }

    public var summary: [String: Any] {
        let s = intervalsMs.sorted()
        func pct(_ p: Double) -> Double { s.isEmpty ? 0 : s[min(s.count - 1, Int(Double(s.count - 1) * p))] }
        let mean = s.isEmpty ? 0 : s.reduce(0, +) / Double(s.count)
        let late = s.filter { $0 > expectedMs * 1.5 }.count
        return [
            "label": label,
            "frames": s.count,
            "expectedMs": round2(expectedMs),
            "meanMs": round2(mean),
            "p50Ms": round2(pct(0.5)),
            "p95Ms": round2(pct(0.95)),
            "maxMs": round2(s.last ?? 0),
            "over1_5x": late,
            "durationMs": round2(durationMs),
            "visualMs": visualMs.map(round2) ?? -1,
            "linkSkips": linkSkips,
            "intervals": intervalsMs.map(round2),
        ]
    }

    public var line: String {
        let d = summary
        // l10n-scan: off (a log line, not UI)
        return "pacing \(label): frames=\(d["frames"]!) expected=\(d["expectedMs"]!)ms mean=\(d["meanMs"]!) p50=\(d["p50Ms"]!) p95=\(d["p95Ms"]!) max=\(d["maxMs"]!) late(>1.5x)=\(d["over1_5x"]!) link-skips=\(linkSkips) visual99=\(d["visualMs"]!)ms settled=\(d["durationMs"]!)ms"
        // l10n-scan: on
    }
}

@inline(__always) func round2(_ v: Double) -> Double { (v * 100).rounded() / 100 }
