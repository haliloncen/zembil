import AgentKit
import AppKit
import SwiftUI

/// Small marks of our own for the agents: plain geometric glyphs, not the tools' logos. Another part of the app may
/// give real tool marks through `AgentDashboardView.markImage`; then those are used.
struct AgentMark: View {
    let kind: AgentKind
    let tint: Color
    var size: CGFloat = 14
    var image: NSImage?

    var body: some View {
        Group {
            if let image {
                // A template (the tool marks) takes the agent's tint, as our own glyph does.
                Image(nsImage: image).renderingMode(image.isTemplate ? .template : .original).resizable().interpolation(.high)
                    .aspectRatio(contentMode: .fit).foregroundStyle(tint)
            } else {
                AgentGlyph(kind: kind).stroke(tint, style: StrokeStyle(lineWidth: max(1.2, size / 9), lineCap: .round, lineJoin: .round))
                    .background(AgentGlyph(kind: kind, filled: true).fill(tint.opacity(0.9)))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Drawn in a unit square.
struct AgentGlyph: Shape {
    let kind: AgentKind
    var filled = false

    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height)
        let o = CGPoint(x: rect.midX - s / 2, y: rect.midY - s / 2)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: o.x + x * s, y: o.y + y * s) }
        var path = Path()
        switch (kind, filled) {
        case (.claude, false):
            // A burst: six short rays around an open centre.
            for i in 0 ..< 6 {
                let a = CGFloat(i) * .pi / 3 + .pi / 2
                path.move(to: p(0.5 + 0.2 * cos(a), 0.5 - 0.2 * sin(a)))
                path.addLine(to: p(0.5 + 0.46 * cos(a), 0.5 - 0.46 * sin(a)))
            }
        case (.claude, true):
            path.addEllipse(in: CGRect(origin: p(0.4, 0.4), size: CGSize(width: 0.2 * s, height: 0.2 * s)))
        case (.codex, false):
            // Angle brackets.
            path.move(to: p(0.36, 0.2)); path.addLine(to: p(0.08, 0.5)); path.addLine(to: p(0.36, 0.8))
            path.move(to: p(0.64, 0.2)); path.addLine(to: p(0.92, 0.5)); path.addLine(to: p(0.64, 0.8))
        case (.opencode, false):
            // Square brackets around a dot.
            path.move(to: p(0.32, 0.12)); path.addLine(to: p(0.12, 0.12)); path.addLine(to: p(0.12, 0.88)); path.addLine(to: p(0.32, 0.88))
            path.move(to: p(0.68, 0.12)); path.addLine(to: p(0.88, 0.12)); path.addLine(to: p(0.88, 0.88)); path.addLine(to: p(0.68, 0.88))
        case (.opencode, true):
            path.addEllipse(in: CGRect(origin: p(0.4, 0.4), size: CGSize(width: 0.2 * s, height: 0.2 * s)))
        case (.gemini, false):
            break
        case (.gemini, true):
            // A four-pointed twinkle.
            path.move(to: p(0.5, 0.04))
            path.addQuadCurve(to: p(0.96, 0.5), control: p(0.56, 0.44))
            path.addQuadCurve(to: p(0.5, 0.96), control: p(0.56, 0.56))
            path.addQuadCurve(to: p(0.04, 0.5), control: p(0.44, 0.56))
            path.addQuadCurve(to: p(0.5, 0.04), control: p(0.44, 0.44))
        case (.cursor, false):
            // A pointer.
            path.move(to: p(0.18, 0.1)); path.addLine(to: p(0.84, 0.5)); path.addLine(to: p(0.52, 0.58)); path.addLine(to: p(0.38, 0.9)); path.closeSubpath()
        default:
            break
        }
        return path
    }
}
