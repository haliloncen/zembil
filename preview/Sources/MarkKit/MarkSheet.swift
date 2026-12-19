import CoreGraphics
import Foundation

/// Single pictures of the ring, for film strips and contact sheets.
public enum MarkSheet {
    /// The comet, `phase` in turns.
    public static func working(_ phase: Double, pixels: Int, gray: Double = 1) -> CGImage? {
        RingArt.image(.working(phase), pixels: pixels, ink: [gray, gray, gray, 1])
    }

    /// `seconds` after the comet (nil) or a percentage began to change into the other.
    public static func change(from: Double?, to: Double?, after seconds: Double, phase: Double = 0.4, pixels: Int) -> CGImage? {
        func goal(_ v: Double?) -> RingGoal { v.map(RingGoal.progress) ?? .working }
        let rate = 1 / MarkPace.normal.period
        var flow = RingFlow(goal(from))
        flow.go(to: goal(to), at: 0, phase: phase, rate: rate)
        return RingArt.image(flow.pose(at: seconds, phase: phase + seconds * rate), pixels: pixels, ink: [1, 1, 1, 1])
    }

    public static func still(pixels: Int) -> CGImage? { RingArt.image(.still, pixels: pixels, ink: [1, 1, 1, 1]) }
}
