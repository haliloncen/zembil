import AppKit
import TestWaits
@testable import SettingsKit

/// Lets a window that was just made finish. SwiftUI lays out in the run loop's next turns, not after a time, so the wait is
/// over once the loop has found nothing to do three times in a row; what the tests measure is then what it is 0.2 s later
/// (docs/ci.md, "How long it takes"). It does not wait for a timer or for work off the main thread; no section starts either
/// when it opens.
@MainActor func settleNew(_ view: SettingsWindowView) {
    var quiet = 0, turns = 0
    while quiet < 3, turns < 400 {
        view.layoutSubtreeIfNeeded()
        quiet = CFRunLoopRunInMode(.defaultMode, 0.002, true) == .handledSource ? 0 : quiet + 1
        turns += 1
    }
}

/// After a click or a key: over once no control has moved, come, gone or faded for 0.05 s. What comes or goes fades for
/// 0.16 s, and until it is over the control's opacity is another one at every look; so the wait ends with the fade, however
/// long the machine takes for it, and at once where nothing fades.
@MainActor func settle(_ view: NSView) {
    var last = Shown.all(in: view, from: view), since = ProcessInfo.processInfo.systemUptime, looks = 0
    runLoopUntil {
        view.layoutSubtreeIfNeeded()
        let now = Shown.all(in: view, from: view), time = ProcessInfo.processInfo.systemUptime
        if now == last { looks += 1 } else { (last, since, looks) = (now, time, 0) }
        return looks >= 3 && time - since >= 0.05
    }
}

/// The same after something the test expects: first until it is there.
@MainActor func settle(_ view: NSView, until isSo: () -> Bool) {
    runLoopUntil {
        view.layoutSubtreeIfNeeded()
        return isSo()
    }
    settle(view)
}

/// A control as the window shows it at one moment. SwiftUI fades a control by the opacity of the views it puts around it.
private struct Shown: Equatable {
    var view: ObjectIdentifier
    var frame: CGRect
    var opacity: CGFloat

    @MainActor static func all(in view: NSView, from root: NSView, opacity: CGFloat = 1) -> [Shown] {
        view.subviews.flatMap { child -> [Shown] in
            let seen = opacity * child.alphaValue
            guard child is PointerSurfaceView || child is any SettingsKeyBlock else { return all(in: child, from: root, opacity: seen) }
            return [Shown(view: ObjectIdentifier(child), frame: child.convert(child.bounds, to: root), opacity: seen)]
        }
    }
}
