import AgentKit
@testable import AgentPanelKit
import AppKit
import SwiftUI
import Testing
import ToolKit
import ToolMarks

/// The agents dashboard wears the tools lane's marks (`AgentDashboardView.markImage`, set by the app from `ToolMarks`).
@MainActor
@Suite struct AgentToolMarkTests {
    /// The app looks a mark up by the agent's own name: every agent has one, and its own, not a family's.
    @Test func everyAgentHasItsOwnToolMark() {
        for kind in AgentKind.allCases {
            let mark = ToolMark(rawValue: kind.rawValue)
            #expect(mark != nil && mark?.isFamily == false, "\(kind)")
        }
        #expect(Set(AgentKind.allCases.compactMap { ToolMark(rawValue: $0.rawValue) }).count == AgentKind.allCases.count)
    }

    /// A template mark is drawn in the agent's tint, not in black (which a dark dashboard would swallow).
    @Test func aTemplateMarkTakesTheAgentsTint() throws {
        let image = ToolMarkImage.make(.claude, size: 16)
        #expect(image.isTemplate)
        let renderer = ImageRenderer(content: AgentMark(kind: .claude, tint: Color(red: 1, green: 0, blue: 0), size: 32, image: image).padding(2))
        renderer.scale = 2
        let cg = try #require(renderer.cgImage)
        let rep = NSBitmapImageRep(cgImage: cg)
        var red = 0, dark = 0
        for x in 0 ..< rep.pixelsWide {
            for y in 0 ..< rep.pixelsHigh {
                guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), c.alphaComponent > 0.5 else { continue }
                if c.redComponent > 0.8, c.greenComponent < 0.3, c.blueComponent < 0.3 { red += 1 }
                if c.redComponent < 0.2, c.greenComponent < 0.2, c.blueComponent < 0.2 { dark += 1 }
            }
        }
        #expect(red > 40 && dark == 0, "red \(red) dark \(dark)")
    }

    /// Set on the view, the marks reach what draws.
    @Test func theViewHandsTheMarksOn() {
        let view = AgentDashboardView()
        view.markImage = { ToolMark(rawValue: $0.rawValue).map { ToolMarkImage.make($0) } }
        #expect(view.model.markImage?(.codex) != nil)
        view.markImage = nil
        #expect(view.model.markImage == nil)
    }
}
