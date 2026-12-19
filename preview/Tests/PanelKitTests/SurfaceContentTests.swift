import AppKit
import Testing
@testable import PanelKit

/// The app knows which page the large surface shows by asking whether the page is in a window (`isSettingsOpen`,
/// `isAboutOpen`): a page presented in place of another takes its place at once, without waiting for any animation.
@MainActor @Suite struct SurfaceContentTests {
    @Test func anotherPageTakesThePlaceOfTheFirstAtOnce() {
        let r = TabStripViewTests.Rig(3)
        let settings = NSView(), about = NSView()
        r.chrome.presentSurface(settings, size: CGSize(width: 372, height: 300), animated: true)
        #expect(r.chrome.isSurfaceOpen && settings.window != nil)
        r.chrome.presentSurface(about, size: CGSize(width: 460, height: 400), animated: true)
        #expect(r.chrome.isSurfaceOpen)
        #expect(settings.window == nil)
        #expect(about.window != nil)
        // From the moment it starts to close the surface no longer counts as open.
        r.chrome.dismissSurface(animated: true)
        #expect(!r.chrome.isSurfaceOpen)
    }
}
