import AppKit
@testable import NotchKit

/// The island of a display with a notch, or the capsule of a plain one, far off every screen and never shown.
@MainActor func offscreenIsland(plain: Bool) -> IslandPresenter {
    let screen = plain ? CGRect(x: -40000, y: 0, width: 1920, height: 1080) : CGRect(x: -40000, y: 0, width: 1512, height: 982)
    let bar: CGFloat = plain ? 30 : 37
    let visible = CGRect(x: screen.minX, y: 0, width: screen.width, height: screen.height - bar)
    let geometry = plain
        ? ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 0, left: nil, right: nil)
        : ScreenGeometry.make(frame: screen, visibleFrame: visible, safeTop: 32,
                              left: CGRect(x: screen.minX, y: screen.maxY - 32, width: 664, height: 32),
                              right: CGRect(x: screen.minX + 664 + 185, y: screen.maxY - 32, width: 663, height: 32))
    let p: IslandPresenter = plain ? CapsulePresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
        : IslandPresenter(displayID: 0, screenIndex: 0, geometry: geometry, level: .normal)
    p.offscreen = true
    return p
}

/// `v` and everything in it.
@MainActor func allViews(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(allViews) }

/// The words written in `v`.
@MainActor func allTexts(_ v: NSView) -> [String] { allViews(v).compactMap { ($0 as? NSTextField)?.stringValue } }
