import AccountKit
import AppKit
import Testing
import TestWaits
@testable import AccountViewKit
@testable import ZembilMenuKit

// The owner, after pack8: "in the menu bar panels, grey sharp corners remain at the radius parts". The window server cuts a
// borderless window's shadow and its one-point rim from the window's pixels: anything the content draws in the four
// corners outside the rounded glass turns them into a square, and the shadow shows through the empty corners as a grey
// frame (the owner's picture). Nothing clipped either panel's content to its radius; the glass (a SwiftUI-backed view
// spanning the whole rectangle) is thought to draw there in the key look (not captured: it needs the owner's keyboard; the
// owner's check decides, docs/v2/zembilpanel.md "Check by hand" 7). On screen, before and after: accounts-demo / zembilmenu-demo
// `screen <dir> --fill 0.5` (a stand-in part covering the whole rectangle) gives the owner's square rim before and round
// corners after, in every look (docs/v2/zembilpanel.md, "Round corners").
//
// The window server's cut cannot be read off the screen in a test; what makes it round can: the panel's content is clipped
// to the glass's radius with the same continuous curve, in every look and every time it opens.

@MainActor
private func expectRound(_ window: NSWindow, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let view = try #require(window.contentView, sourceLocation: sourceLocation)
    let layer = try #require(view.layer, "\(what): the content has a layer", sourceLocation: sourceLocation)
    #expect(layer.masksToBounds, "\(what): the content is clipped, nothing is drawn in the corners", sourceLocation: sourceLocation)
    #expect(layer.cornerRadius == PanelLook.radius, "\(what): to the glass's radius (\(layer.cornerRadius))", sourceLocation: sourceLocation)
    #expect(layer.cornerCurve == .continuous, "\(what): with the glass's curve", sourceLocation: sourceLocation)
}

/// Whether a point of the content lies inside the panel's round shape with room to spare. In a corner's square the
/// continuous curve keeps to the circle of the same radius around the square's inner corner (a point inside it by 1 pt);
/// between that square and 1.53 radii along an edge it leaves the edge by less than a point.
func insideTheRoundShape(_ p: NSPoint, of bounds: NSRect, radius r: CGFloat) -> Bool {
    guard bounds.insetBy(dx: -0.01, dy: -0.01).contains(p) else { return false }
    let dx = min(p.x - bounds.minX, bounds.maxX - p.x), dy = min(p.y - bounds.minY, bounds.maxY - p.y)
    if dx >= 1.53 * r || dy >= 1.53 * r { return true }
    if dx < r, dy < r { return hypot(r - dx, r - dy) <= r - 1 }
    return dx >= 1 && dy >= 1
}

/// A part of the content (`frame` in the content's own coordinates) is whole inside the round clip: its four corners are
/// (the shape is convex).
@MainActor
func expectInsideTheClip(_ part: NSView, of content: NSView, _ what: String, sourceLocation: SourceLocation = #_sourceLocation) {
    let f = part.convert(part.bounds, to: content)
    let corners = [NSPoint(x: f.minX, y: f.minY), NSPoint(x: f.maxX, y: f.minY), NSPoint(x: f.minX, y: f.maxY), NSPoint(x: f.maxX, y: f.maxY)]
    #expect(!f.isEmpty && corners.allSatisfy { insideTheRoundShape($0, of: content.bounds, radius: PanelLook.radius) },
            "\(what) at \(f) in \(content.bounds.size)", sourceLocation: sourceLocation)
}

/// Dark and light, each plain, with Reduce Transparency and with Increase Contrast.
private let looks: [(name: String, dark: Bool, contrast: Bool, transparency: Bool)] = [
    ("dark", true, false, false), ("light", false, false, false),
    ("dark, Reduce Transparency", true, false, true), ("light, Reduce Transparency", false, false, true),
    ("dark, Increase Contrast", true, true, false), ("light, Increase Contrast", false, true, false),
]

@Suite("Both menu bar panels: round corners", .serialized)
@MainActor
struct CornerTests {
    @Test func zembilsPanelIsClippedRoundInEveryLook() throws {
        let rig = Rig()
        defer { rig.controller.close(animated: false) }
        for l in looks {
            let look = PanelLook(theme: l.dark ? .dark : .light, contrast: l.contrast, transparency: l.transparency, motion: true)
            rig.controller.lookFor = { _ in look }
            rig.clickItem()
            let window = try #require(rig.controller.windowForTesting)
            try expectRound(window, "Zembil's panel, \(l.name)")
            rig.controller.close(animated: false)
        }
    }

    /// pack9's rows (the update that waits and its pill, "Check for Updates…", the header's speaker) lie whole inside the
    /// round clip in every look, so the clip never cuts them; and when the update's row comes while the panel is open (the
    /// panel grows), the window server is asked to cut the shadow again from the taller shape.
    @Test func zembilsNewRowsSitInsideTheClipAndTheShadowFollowsTheUpdateRow() async throws {
        var s = state(tabs: 2)
        s.soundsOn = true
        s.update = updateWords(.available)
        let rig = Rig(s)
        defer { rig.controller.close(animated: false) }
        for l in looks {
            let look = PanelLook(theme: l.dark ? .dark : .light, contrast: l.contrast, transparency: l.transparency, motion: true)
            rig.controller.lookFor = { _ in look }
            rig.clickItem()
            let view = rig.controller.view
            view.layoutSubtreeIfNeeded()
            #expect(!view.update.isHidden && !view.check.isHidden && !view.sound.isHidden)
            expectInsideTheClip(view.update, of: view, "the update's row, \(l.name)")
            expectInsideTheClip(view.update.pill, of: view, "the update's pill, \(l.name)")
            expectInsideTheClip(view.check, of: view, "Check for Updates…, \(l.name)")
            expectInsideTheClip(view.sound, of: view, "the speaker, \(l.name)")
            rig.controller.close(animated: false)
        }

        // Open with nothing waiting; then Sparkle finds one: the row comes, the panel grows, the shadow is cut again.
        rig.current.update = updateWords(nil)
        rig.clickItem()
        let window = try #require(rig.controller.windowForTesting as? HangingPanel)
        let view = rig.controller.view
        #expect(view.update.isHidden)
        // The opening asks for the shadow too, on the next turn: only what comes after it is the row's.
        await until { window.shadowRefreshes > 0 }
        let before = window.shadowRefreshes, height = window.frame.height
        rig.current.update = updateWords(.ready)
        rig.controller.updateNowForTesting()
        // The row and its gap come; "Check for Updates…" goes (beside an update that waits for the quit it would be dim).
        #expect(window.frame.height > height + 10 && abs(window.frame.height - view.preferredHeight()) < 0.5, "\(height) → \(window.frame.height)")
        await until { window.shadowRefreshes > before }
        #expect(window.shadowRefreshes > before, "the shadow follows the taller panel")
        view.layoutSubtreeIfNeeded()
        expectInsideTheClip(view.update, of: view, "the update's row that came")
        expectInsideTheClip(view.update.pill, of: view, "Restart Now")
        expectInsideTheClip(view.sound, of: view, "the speaker over the row that came")
    }

    @Test func theAccountsPanelIsClippedRoundInEveryLook() throws {
        let keyboard = FakeKeyboard()
        let accounts = BothPanelsTests.Accounts(keyboard: keyboard)
        defer { accounts.controller.close(animated: false) }
        for l in looks {
            accounts.controller.view.theme = l.dark ? .dark : .light
            accounts.controller.view.setDisplayOptions(contrast: l.contrast, transparency: l.transparency, motion: false)
            accounts.controller.open(at: accounts.itemWindow.frame, screen: nil)
            let window = try #require(accounts.window)
            try expectRound(window, "the accounts panel, \(l.name)")
            accounts.controller.close(animated: false)
        }
    }
}
