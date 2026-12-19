import CoreGraphics

/// Outlines in the design's 18 x 18 box, y down. `CGPath` is immutable, only not marked `Sendable`.
enum MarkPaths {
    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
    private static func lines(_ points: [[CGPoint]]) -> CGPath {
        let p = CGMutablePath()
        for line in points { p.addLines(between: line) }
        return p
    }
    static func circle(_ r: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: 9 - r, y: 9 - r, width: 2 * r, height: 2 * r), transform: nil) }

    nonisolated(unsafe) static let prompt = lines([[pt(3.6, 5.2), pt(7.6, 9), pt(3.6, 12.8)], [pt(9.4, 13.2), pt(14.4, 13.2)]])
    nonisolated(unsafe) static let cross = lines([[pt(6.4, 6.4), pt(11.6, 11.6)], [pt(11.6, 6.4), pt(6.4, 11.6)]])
    nonisolated(unsafe) static let check = lines([[pt(5.8, 9.3), pt(8, 11.6), pt(12.2, 6.7)]])
    nonisolated(unsafe) static let disc = circle(7.6)
    nonisolated(unsafe) static let halo = circle(10.2)
    nonisolated(unsafe) static let questionDot = CGPath(ellipseIn: CGRect(x: 8.1, y: 11.7, width: 2, height: 2), transform: nil)
    nonisolated(unsafe) static let question: CGPath = {
        let p = CGMutablePath()
        p.move(to: pt(6.9, 7.2))
        p.addCurve(to: pt(9.1, 5.3), control1: pt(7, 6), control2: pt(7.9, 5.3))
        p.addCurve(to: pt(11.2, 7.1), control1: pt(10.3, 5.3), control2: pt(11.2, 6.1))
        p.addCurve(to: pt(9.1, 10.2), control1: pt(11.2, 8.7), control2: pt(9.1, 8.7))
        return p
    }()
}
