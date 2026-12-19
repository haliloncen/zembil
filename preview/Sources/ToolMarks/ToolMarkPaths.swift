// The tool marks as outlines in the status marks' 18 x 18 box, y down, drawn with round ends like the prompt mark.
// Our own drawings of what a tool does; none follows a brand's logo.

import CoreGraphics
import ToolKit

/// One mark: lines to stroke and, for some, small parts to fill.
public struct ToolMarkArt: @unchecked Sendable {
    public let stroke: CGPath
    public let fill: CGPath?
    /// In the 18-point box.
    public let lineWidth: CGFloat
}

public enum ToolMarkPaths {
    public static func art(_ mark: ToolMark) -> ToolMarkArt { table[mark] ?? table[.agent]! }

    private static let table: [ToolMark: ToolMarkArt] = Dictionary(uniqueKeysWithValues: ToolMark.allCases.map { ($0, make($0)) })

    private static func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private static func circle(_ p: CGMutablePath, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        p.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    private static func make(_ mark: ToolMark) -> ToolMarkArt {
        let s = CGMutablePath()
        var fill: CGMutablePath?
        var width: CGFloat = 1.45
        switch mark {
        case .agent:
            // A four-pointed spark with a twinkle: something that thinks.
            s.move(to: pt(8.4, 3.2))
            s.addQuadCurve(to: pt(14.2, 9), control: pt(9.6, 7.8))
            s.addQuadCurve(to: pt(8.4, 14.8), control: pt(9.6, 10.2))
            s.addQuadCurve(to: pt(2.6, 9), control: pt(7.2, 10.2))
            s.addQuadCurve(to: pt(8.4, 3.2), control: pt(7.2, 7.8))
            s.closeSubpath()
            let f = CGMutablePath()
            circle(f, 14.2, 4.2, 1.15)
            fill = f
        case .package:
            // A parcel seen from a corner.
            s.addLines(between: [pt(9, 2.9), pt(14.7, 6), pt(14.7, 12.1), pt(9, 15.2), pt(3.3, 12.1), pt(3.3, 6)])
            s.closeSubpath()
            s.addLines(between: [pt(3.3, 6), pt(9, 9.1), pt(14.7, 6)])
            s.addLines(between: [pt(9, 9.1), pt(9, 15.2)])
            width = 1.35
        case .container:
            // Three crates, stacked.
            for r in [CGRect(x: 2.7, y: 9.6, width: 5.8, height: 5), CGRect(x: 9.5, y: 9.6, width: 5.8, height: 5), CGRect(x: 6.1, y: 3.4, width: 5.8, height: 5)] {
                s.addRoundedRect(in: r, cornerWidth: 1.1, cornerHeight: 1.1)
            }
            width = 1.3
        case .branch:
            // A line of commits and a branch that leaves it.
            circle(s, 5.6, 4.4, 1.75)
            circle(s, 5.6, 13.6, 1.75)
            circle(s, 12.6, 6.4, 1.75)
            s.move(to: pt(5.6, 6.15))
            s.addLine(to: pt(5.6, 11.85))
            s.move(to: pt(12.6, 8.15))
            s.addCurve(to: pt(5.75, 11.9), control1: pt(12.6, 10.6), control2: pt(7.4, 10.3))
            width = 1.35
        case .remote:
            // A globe: another machine, somewhere.
            circle(s, 9, 9, 6.1)
            s.addEllipse(in: CGRect(x: 6.9, y: 2.9, width: 4.2, height: 12.2))
            s.move(to: pt(2.9, 9))
            s.addLine(to: pt(15.1, 9))
            width = 1.2
        case .page:
            // A page with a turned corner and two lines of text.
            s.addLines(between: [pt(4.4, 2.9), pt(10.6, 2.9), pt(13.6, 5.9), pt(13.6, 15.1), pt(4.4, 15.1)])
            s.closeSubpath()
            s.addLines(between: [pt(10.6, 2.9), pt(10.6, 5.9), pt(13.6, 5.9)])
            s.move(to: pt(6.7, 9.2)); s.addLine(to: pt(11.3, 9.2))
            s.move(to: pt(6.7, 12.1)); s.addLine(to: pt(9.9, 12.1))
            width = 1.3
        case .claude:
            // An eight-spoked asterisk with an open middle, the sign the tool puts in its own title.
            for i in 0 ..< 8 {
                let a = CGFloat(i) * .pi / 4 + .pi / 8
                s.move(to: pt(9 + 2.1 * cos(a), 9 + 2.1 * sin(a)))
                s.addLine(to: pt(9 + 6.1 * cos(a), 9 + 6.1 * sin(a)))
            }
            width = 1.55
        case .codex:
            // An open book: a codex.
            s.move(to: pt(9, 5.2))
            s.addCurve(to: pt(2.8, 4.2), control1: pt(7.4, 4.1), control2: pt(4.8, 3.8))
            s.addLine(to: pt(2.8, 13.4))
            s.addCurve(to: pt(9, 14.6), control1: pt(4.8, 13), control2: pt(7.4, 13.4))
            s.addCurve(to: pt(15.2, 13.4), control1: pt(10.6, 13.4), control2: pt(13.2, 13))
            s.addLine(to: pt(15.2, 4.2))
            s.addCurve(to: pt(9, 5.2), control1: pt(13.2, 3.8), control2: pt(10.6, 4.1))
            s.closeSubpath()
            s.move(to: pt(9, 5.2))
            s.addLine(to: pt(9, 14.6))
            width = 1.3
        case .gemini:
            // The sign of the twins.
            s.move(to: pt(3.6, 3.9)); s.addQuadCurve(to: pt(14.4, 3.9), control: pt(9, 6.6))
            s.move(to: pt(3.6, 14.1)); s.addQuadCurve(to: pt(14.4, 14.1), control: pt(9, 11.4))
            s.move(to: pt(6.6, 5.2)); s.addLine(to: pt(6.6, 12.8))
            s.move(to: pt(11.4, 5.2)); s.addLine(to: pt(11.4, 12.8))
            width = 1.5
        case .opencode:
            // A cursor between brackets.
            s.addLines(between: [pt(6.4, 3.6), pt(3.8, 3.6), pt(3.8, 14.4), pt(6.4, 14.4)])
            s.addLines(between: [pt(11.6, 3.6), pt(14.2, 3.6), pt(14.2, 14.4), pt(11.6, 14.4)])
            let f = CGMutablePath()
            f.addRoundedRect(in: CGRect(x: 7.4, y: 6.4, width: 3.2, height: 5.2), cornerWidth: 0.5, cornerHeight: 0.5)
            fill = f
            width = 1.5
        case .cursor:
            // A pointer.
            s.addLines(between: [pt(4.6, 2.8), pt(4.6, 14.6), pt(7.6, 11.7), pt(9.7, 15.6), pt(11.8, 14.6), pt(9.8, 10.7), pt(13.9, 10.7)])
            s.closeSubpath()
            width = 1.3
        case .tests:
            // A flask, part full.
            s.addLines(between: [pt(7.3, 3.1), pt(7.3, 7.4), pt(3.4, 14), pt(3.9, 15), pt(14.1, 15), pt(14.6, 14), pt(10.7, 7.4), pt(10.7, 3.1)])
            s.move(to: pt(6.1, 3.1)); s.addLine(to: pt(11.9, 3.1))
            s.move(to: pt(5.3, 11.1)); s.addLine(to: pt(12.7, 11.1))
            width = 1.35
        case .cluster:
            // Three machines that know each other.
            circle(s, 9, 4.3, 1.9)
            circle(s, 4.2, 13.2, 1.9)
            circle(s, 13.8, 13.2, 1.9)
            s.move(to: pt(8.1, 6)); s.addLine(to: pt(5.1, 11.5))
            s.move(to: pt(9.9, 6)); s.addLine(to: pt(12.9, 11.5))
            s.move(to: pt(6.1, 13.2)); s.addLine(to: pt(11.9, 13.2))
            width = 1.35
        case .pencil:
            s.addLines(between: [pt(3.3, 14.7), pt(4.1, 11.3), pt(11.9, 3.5), pt(14.5, 6.1), pt(6.7, 13.9)])
            s.closeSubpath()
            s.move(to: pt(10.3, 5.1)); s.addLine(to: pt(12.9, 7.7))
            width = 1.3
        case .pulse:
            // The line of a monitor.
            s.addLines(between: [pt(2.6, 9.6), pt(5.6, 9.6), pt(7.3, 4.6), pt(10.3, 13.8), pt(12, 8.2), pt(15.4, 8.2)])
            width = 1.5
        }
        return ToolMarkArt(stroke: s.copy()!, fill: fill?.copy(), lineWidth: width)
    }
}
