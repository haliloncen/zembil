import AppKit
import Testing
@testable import NotchKit

/// Whether an app has a display for itself, asked while the terminal panel is out: with a made-up window list, on a display
/// beside the real one.
@MainActor @Suite struct FullScreenTests {
    @Test func whileThePanelIsOut() throws {
        let top = try #require(NSScreen.screens.first).frame.maxY
        let display = CGRect(x: 9000, y: top - 900, width: 1440, height: 900)
        func window(_ layer: CGWindowLevelKey, _ x: CGFloat, _ height: CGFloat, from y: CGFloat = 0, of owner: pid_t = 1) -> [String: Any] {
            [kCGWindowLayer as String: Int(CGWindowLevelForKey(layer)), kCGWindowOwnerPID as String: owner,
             kCGWindowBounds as String: CGRect(x: x, y: y, width: 1440, height: height).dictionaryRepresentation]
        }
        let menuBar = window(.mainMenuWindow, display.minX, 24), another = window(.mainMenuWindow, display.minX + 1440, 24)
        // The panel's shadow covers the display while the panel is out, and so does the Dock's window while the Dock is.
        let shadow = window(.floatingWindow, display.minX, 900, of: getpid()), dock = window(.dockWindow, display.minX, 900)
        #expect(MascotEnvironment.isCovered(display, [shadow]))
        let app = window(.normalWindow, display.minX, 900), belowTheNotch = window(.normalWindow, display.minX, 868, from: 32)
        let elsewhere = window(.normalWindow, display.minX + 1440, 900), small = window(.normalWindow, display.minX, 600, from: 100)
        for (name, options, windows, taken) in [
            ("the desktop", [], [menuBar, shadow], false),
            ("a menu bar that hides itself", [.autoHideMenuBar], [shadow], false),
            ("a menu bar that hides itself, a window as large as the display", [.autoHideMenuBar], [shadow, app], false),
            ("in full screen", [.fullScreen, .autoHideMenuBar, .autoHideDock], [shadow, app], true),
            ("in full screen below a notch", [.fullScreen, .autoHideMenuBar, .autoHideDock], [shadow, belowTheNotch], true),
            ("in full screen, the menu bar called down", [.fullScreen, .autoHideMenuBar], [menuBar, shadow, app], false),
            ("a game without a menu bar", [.hideMenuBar, .hideDock], [shadow, app, another], true),
            ("in full screen on another display", [.fullScreen], [menuBar, shadow, elsewhere], false),
            ("the same with a menu bar that hides itself", [.fullScreen, .autoHideMenuBar, .autoHideDock], [shadow, elsewhere, small], false),
            ("the same with the Dock on this one", [.fullScreen, .autoHideMenuBar, .autoHideDock], [dock, shadow, elsewhere], false),
        ] as [(String, NSApplication.PresentationOptions, [[String: Any]], Bool)] {
            #expect(MascotEnvironment.isTakenByAnApp(display, options, windows) == taken, "\(name)")
        }
    }
}
