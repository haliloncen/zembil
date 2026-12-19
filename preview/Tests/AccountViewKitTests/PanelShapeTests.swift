import AccountKit
import AppKit
import Testing
@testable import AccountViewKit

// The menu bar panels' rounded shape (fix/v2-menubar-real-clicks, the owner's "grey sharp corners"): `HangingPanel` clips
// its content to `cornerRadius` and asks the window server to cut its shadow again once the content has drawn. Both
// panels' looks are checked in ZembilMenuKitTests/CornerTests.swift; this is the panel itself. Off the screen.

@Suite("HangingPanel: the rounded shape and its shadow", .serialized)
@MainActor
struct PanelShapeTests {
    private func panel() -> HangingPanel {
        let p = HangingPanel(contentRect: NSRect(x: -30000, y: 400, width: 300, height: 200), styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: true)
        p.isReleasedWhenClosed = false
        p.mayBecomeKey = false
        p.hasShadow = true
        p.isOpaque = false
        p.backgroundColor = .clear
        return p
    }

    /// Lets the main queue run (the refresh is coalesced to one per turn).
    private func settle(_ ms: Int = 40) async throws { try await Task.sleep(for: .milliseconds(ms)) }

    @Test func theContentIsClippedToTheRadiusWhicheverComesFirst() {
        let p = panel()
        p.contentView = NSView()
        p.cornerRadius = 22
        #expect(p.contentView?.layer?.masksToBounds == true)
        #expect(p.contentView?.layer?.cornerRadius == 22)
        #expect(p.contentView?.layer?.cornerCurve == .continuous)
        // A new content view later (the panel keeps its shape).
        let next = NSView()
        p.contentView = next
        #expect(next.layer?.masksToBounds == true && next.layer?.cornerRadius == 22)
        // 0: no clip (a panel that wants none).
        p.cornerRadius = 0
        #expect(next.layer?.masksToBounds == false)
    }

    /// The calls the panels really make (the checker of fix/v2-menubar-real-clicks counted no refresh for the first two
    /// and the resize): the accounts panel comes with `orderFrontRegardless`, Zembil's with `makeKeyAndOrderFront` (or
    /// `orderFrontRegardless` from a script), both resize with `setFrame(_:display:animate:)` as their content grows and
    /// with `setFrame(_:display:)` as they open. The panel cannot take the keyboard here (`mayBecomeKey` off), so
    /// `makeKeyAndOrderFront` only orders it in, off every screen.
    @Test(arguments: ["orderFrontRegardless", "makeKeyAndOrderFront", "orderBack"])
    func theShadowIsCutAgainOnScreenAndAfterAResize(_ how: String) async throws {
        let p = panel()
        p.contentView = NSView()
        p.cornerRadius = 22
        try await settle()
        let before = p.shadowRefreshes
        switch how {
        case "orderFrontRegardless": p.orderFrontRegardless()
        case "makeKeyAndOrderFront": p.makeKeyAndOrderFront(nil)
        default: p.orderBack(nil)
        }
        defer { p.orderOut(nil) }
        #expect(!p.isKeyWindow)
        // Once it is on screen, and again after the fade-in (0.3 s later; other suites share the main thread, so it is
        // waited for rather than timed).
        for _ in 0 ..< 100 where p.shadowRefreshes < before + 2 { try await settle(30) }
        #expect(p.shadowRefreshes >= before + 2, "on screen and after the fade-in (\(how))")
        try await settle(400)
        let settled = p.shadowRefreshes
        // The fit as the content grows.
        p.setFrame(NSRect(x: -30000, y: 400, width: 300, height: 260), display: true, animate: false)
        try await settle()
        #expect(p.shadowRefreshes == settled + 1, "after a resize by the fit")
        // The opening's own frame.
        p.setFrame(NSRect(x: -30000, y: 400, width: 300, height: 220), display: false)
        try await settle()
        #expect(p.shadowRefreshes == settled + 2, "after a resize as it opens")
        // A move alone keeps the cut, either way.
        p.setFrame(NSRect(x: -29900, y: 400, width: 300, height: 220), display: false)
        p.setFrame(NSRect(x: -29800, y: 400, width: 300, height: 220), display: true, animate: false)
        try await settle()
        #expect(p.shadowRefreshes == settled + 2)
    }

    /// Whether a point of the content lies inside the round shape with room to spare (as ZembilMenuKitTests'
    /// `insideTheRoundShape`): in a corner's square inside the circle of the radius by 1 pt, beside it 1 pt off the edge.
    private func inside(_ p: NSPoint, of bounds: NSRect, radius r: CGFloat) -> Bool {
        guard bounds.insetBy(dx: -0.01, dy: -0.01).contains(p) else { return false }
        let dx = min(p.x - bounds.minX, bounds.maxX - p.x), dy = min(p.y - bounds.minY, bounds.maxY - p.y)
        if dx >= 1.53 * r || dy >= 1.53 * r { return true }
        if dx < r, dy < r { return hypot(r - dx, r - dy) <= r - 1 }
        return dx >= 1 && dy >= 1
    }

    private func expectInside(_ part: NSView, of content: NSView, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let f = part.convert(part.bounds, to: content)
        let corners = [NSPoint(x: f.minX, y: f.minY), NSPoint(x: f.maxX, y: f.minY), NSPoint(x: f.minX, y: f.maxY), NSPoint(x: f.maxX, y: f.maxY)]
        #expect(!f.isEmpty && corners.allSatisfy { inside($0, of: content.bounds, radius: PanelGlass.standardRadius) },
                "\(what) at \(f) in \(content.bounds.size)", sourceLocation: sourceLocation)
    }

    /// The accounts panel as the app makes it (feat/v2-compact-cards in pack9): its one-line cards and the add button lie
    /// whole inside the round clip, closed and with a card open; a card that opens grows the panel at once, and the window
    /// server is asked to cut the shadow again from the taller shape; the shorter panel after it closes is cut again too.
    @Test func theCompactCardsSitInsideTheClipAndTheShadowFollowsAnOpenCard() async throws {
        let rig = PanelToggleTests.Rig()
        defer { rig.close() }
        rig.panel.visibleFrame = { _ in NSRect(x: -31000, y: -2000, width: 4000, height: 4000) }
        rig.clickItem()
        let view = rig.panel.view
        let window = try #require(rig.panel.windowForTesting as? HangingPanel)
        #expect(window.cornerRadius == PanelGlass.standardRadius && window.contentView === view)
        view.layoutSubtreeIfNeeded()
        let ids = [AccountID("work"), AccountID("personal")]
        for id in ids { expectInside(try #require(view.rowView(id)), of: view, "the closed card \(id)") }
        expectInside(view.addButton, of: view, "the add button")

        // The service's first reading changes the page just after it opens (the panel waits for the springs to get shorter):
        // wait until the panel is at rest at the page's height.
        func atRest() -> Bool { !rig.panel.isWaitingToShrink && view.secondsUntilStill == 0 && abs(window.frame.height - view.preferredHeight()) < 0.5 }
        try await settle(400)
        for _ in 0 ..< 150 where !atRest() { try await settle(20) }
        #expect(atRest())
        let before = window.shadowRefreshes, height = window.frame.height
        view.toggleExpanded(AccountID("personal"))
        #expect(window.frame.height > height + 30 && abs(window.frame.height - view.preferredHeight()) < 0.5, "taller at once (\(height) → \(window.frame.height))")
        for _ in 0 ..< 100 where window.shadowRefreshes == before { try await settle(20) }
        #expect(window.shadowRefreshes > before, "the shadow follows the open card")
        // At rest after the open card's spring.
        try await settle(700)
        view.layoutSubtreeIfNeeded()
        for id in ids { expectInside(try #require(view.rowView(id)), of: view, "card \(id) with Personal open") }
        expectInside(view.addButton, of: view, "the add button under the open card")

        // Closed again: shorter once the springs rest, and the shadow is cut again then.
        let tall = window.shadowRefreshes, open = window.frame.height
        view.toggleExpanded(AccountID("personal"))
        for _ in 0 ..< 100 where window.frame.height > open - 30 { try await settle(20) }
        #expect(window.frame.height < open - 30 && abs(window.frame.height - view.preferredHeight()) < 0.5, "\(open) → \(window.frame.height)")
        for _ in 0 ..< 100 where window.shadowRefreshes == tall { try await settle(20) }
        #expect(window.shadowRefreshes > tall, "the shadow follows the shorter panel")
    }

    @Test func refreshesInOneTurnAreOne() async throws {
        let p = panel()
        try await settle()
        let before = p.shadowRefreshes
        for _ in 0 ..< 5 { p.refreshShadow() }
        try await settle()
        #expect(p.shadowRefreshes == before + 1)
    }

    /// Ordered out before the fade-in's refresh: nothing is asked of a window that is not shown.
    @Test func noRefreshAfterItIsGone() async throws {
        let p = panel()
        p.contentView = NSView()
        p.cornerRadius = 22
        p.orderBack(nil)
        try await settle()
        p.orderOut(nil)
        let gone = p.shadowRefreshes
        try await settle(400)
        #expect(p.shadowRefreshes == gone)
    }
}
