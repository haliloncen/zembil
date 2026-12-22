import AppKit
@testable import SettingsKit

/// Lets a window that was just made finish. SwiftUI lays out in the run loop's next turns, not after a time, so the wait is
/// over once the loop has found nothing to do three times in a row; what the tests measure is then what it is 0.2 s later
/// (docs/ci.md, "How long it takes"). It does not wait for a timer or for work off the main thread; no section starts either
/// when it opens. After a click or a key the tests still wait 0.2 s: what goes away fades first.
@MainActor func settleNew(_ view: SettingsWindowView) {
    var quiet = 0, turns = 0
    while quiet < 3, turns < 400 {
        view.layoutSubtreeIfNeeded()
        quiet = CFRunLoopRunInMode(.defaultMode, 0.002, true) == .handledSource ? 0 : quiet + 1
        turns += 1
    }
}
