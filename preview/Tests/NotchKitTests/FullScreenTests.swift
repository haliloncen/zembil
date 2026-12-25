import AppKit
import Testing
@testable import NotchKit

/// Whether an app has a display for itself, asked while the terminal panel is out: with a made-up window list, on a display
/// beside the real one.
@MainActor @Suite struct FullScreenTests {
    @Test func whileThePanelIsOut() throws {
        let top = try #require(NSScreen.screens.first).frame.maxY
        let display = CGRect(x: 9000, y: top - 900, width: 1440, height: 900)
        func window(_ layer: CGWindowLevelKey, _ x: CGFloat, _ height: CGFloat) -> [String: Any] {
            [kCGWindowLayer as String: Int(CGWindowLevelForKey(layer)),
             kCGWindowBounds as String: CGRect(x: x, y: 0, width: 1440, height: height).dictionaryRepresentation]
        }
        let menuBar = window(.mainMenuWindow, display.minX, 24), another = window(.mainMenuWindow, display.minX + 1440, 24)
        // The panel's shadow covers the display while the panel is out.
        let shadow = window(.floatingWindow, display.minX, 900)
        #expect(MascotEnvironment.isCovered(display, [shadow]))
        for (name, options, windows, taken) in [
            ("the desktop", [], [menuBar, shadow], false),
            ("a menu bar that hides itself", [.autoHideMenuBar], [shadow], false),
            ("in full screen", [.fullScreen, .autoHideMenuBar, .autoHideDock], [shadow], true),
            ("in full screen, the menu bar called down", [.fullScreen, .autoHideMenuBar], [menuBar, shadow], false),
            ("a game without a menu bar", [.hideMenuBar, .hideDock], [shadow, another], true),
            ("in full screen on another display", [.fullScreen], [menuBar, shadow], false),
        ] as [(String, NSApplication.PresentationOptions, [[String: Any]], Bool)] {
            #expect(MascotEnvironment.isTakenByAnApp(display, options, windows) == taken, "\(name)")
        }
    }
}
