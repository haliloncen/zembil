import AppKit
import Testing
import TestWaits
@testable import SettingsKit

/// fix/panel-motion (the owner's finding: "the text shrinks towards the top, not towards the centre, and only while that
/// menu is not selected yet"): a sidebar row that is pressed gets a little smaller where it stands, whichever row it is.
@MainActor @Suite(.english) struct SidebarPressTests {
    /// The last row, the farthest from the top of the list: what it draws keeps its middle while the press is held, and
    /// when it is let go and the row is the chosen one.
    @Test func aPressedRowShrinksInItsPlace() async throws {
        let model = SettingsModel()
        let view = SettingsWindowView(model: model, context: SettingsContext(fontFamilies: ["Menlo"], mascots: SettingsRig.mascots))
        view.reduceMotionOverride = true
        view.section = .appearance
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        view.frame = CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize)
        window.contentView?.addSubview(view)
        settleNew(view)

        let sidebar = try #require(view.focusOrder().first { $0.surface.voice.role == .tabGroup })
        let last = try #require(SidebarMetrics.frames(width: sidebar.bounds.width).last)
        let row = sidebar.convert(last, to: view)
        let atRest = try #require(drawn(in: row, of: view))
        let at = sidebar.convert(CGPoint(x: last.midX, y: last.midY), to: nil)
        sidebar.mouseDown(with: try click(.leftMouseDown, at: at, in: window))
        // The press shows: what the row draws is smaller than it was.
        var pressed = atRest
        await until {
            view.layoutSubtreeIfNeeded()
            pressed = drawn(in: row, of: view) ?? pressed
            return pressed.width < atRest.width
        }
        #expect(abs(pressed.midY - atRest.midY) <= 0.5, "the row's drawing went from \(atRest) to \(pressed)")
        #expect(view.section == .appearance, "the press is held: nothing is chosen yet")

        sidebar.mouseUp(with: try click(.leftMouseUp, at: at, in: window))
        settle(view)
        #expect(view.section == SettingsWindowSection.allCases.last)
        let chosen = try #require(drawn(in: row, of: view))
        #expect(abs(chosen.midY - atRest.midY) <= 0.5, "the row's drawing went from \(atRest) to \(chosen)")
    }

    private func click(_ type: NSEvent.EventType, at point: CGPoint, in window: NSWindow) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                        eventNumber: 0, clickCount: 1, pressure: 1))
    }

    /// What is drawn in the row, in points of the row: the pixels that differ from the sidebar's ground at its right end.
    private func drawn(in row: CGRect, of view: NSView) -> CGRect? {
        // A little room around it, so that a row drawn a few points off is still seen whole, and nothing of the row above it.
        let area = row.insetBy(dx: 0, dy: -3)
        guard let rep = view.bitmapImageRepForCachingDisplay(in: area) else { return nil }
        view.cacheDisplay(in: area, to: rep)
        let scale = CGFloat(rep.pixelsWide) / area.width
        var box = CGRect.null
        for y in 0 ..< rep.pixelsHigh {
            guard let ground = rep.colorAt(x: rep.pixelsWide - 4, y: y) else { continue }
            for x in 0 ..< rep.pixelsWide - 4 {
                guard let c = rep.colorAt(x: x, y: y), differs(c, ground) else { continue }
                box = box.union(CGRect(x: CGFloat(x) / scale, y: CGFloat(y) / scale, width: 1 / scale, height: 1 / scale))
            }
        }
        return box.isNull ? nil : box
    }

    private func differs(_ a: NSColor, _ b: NSColor) -> Bool {
        abs(a.redComponent - b.redComponent) + abs(a.greenComponent - b.greenComponent) + abs(a.blueComponent - b.blueComponent) + abs(a.alphaComponent - b.alphaComponent) > 0.4
    }
}
