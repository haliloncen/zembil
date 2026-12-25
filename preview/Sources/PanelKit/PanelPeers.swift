import AppKit

/// Zembil's normal windows that must not lie under the quake panel: the settings window and the updater's
/// (docs/v2/settingswindow.md, "Level"). While Zembil is active they float, as the panel does; while another app is, they
/// are normal windows again and go back under its front window.
///
/// One list for all of them, because a window whose level changes does not keep its place. On the way down it goes to the
/// top of its new level; on the way up the window server puts it over the panel or under it, and both were seen. So the
/// order is said each time: among themselves they keep the one they had, and the one the user came for goes over the panel.
@MainActor
public final class PanelPeers {
    public static let shared = PanelPeers()

    private let windows = NSHashTable<NSWindow>.weakObjects()
    /// Asked for while Zembil was not active. The activation comes some turns after the window.
    private let asked = NSHashTable<NSWindow>.weakObjects()
    /// The window server's number of the front window of the app now in front; nil when it cannot tell.
    var frontWindow: @MainActor () -> Int? = { PanelPeers.frontAppWindow() }
    /// Our window with the keyboard. Tests answer in its place: none of theirs takes it.
    var keyWindow: @MainActor () -> NSWindow? = { NSApp.keyWindow }

    public init() {}

    public func contains(_ window: NSWindow) -> Bool { windows.contains(window) }

    /// `window` is one of them from now on, at the level that fits. The user asked for it just now: if Zembil is not active
    /// yet, it comes over the quake panel when it is.
    public func add(_ window: NSWindow, active: Bool) {
        windows.add(window)
        if active { asked.remove(window) } else { asked.add(window) }
        let level = Self.level(active: active)
        if window.level != level { window.level = level }
    }

    /// Zembil became the active app, or another app did. Everybody who hears of it may say so: the second time there is
    /// nothing left to do.
    public func follow(active: Bool) {
        let level = Self.level(active: active), all = rearmostFirst
        guard all.contains(where: { $0.level != level }) else { return }
        let shown = all.filter(\.isVisible), key = keyWindow()
        // The user came for these: asked for on the way, clicked (it has the keyboard), or shown between the activation and
        // the word of it, floating already.
        let wanted = shown.filter { asked.contains($0) || $0 === key || $0.level == level }
        for window in all where window.level != level { window.level = level }
        if active {
            for (rear, front) in zip(shown, shown.dropFirst()) { front.order(.above, relativeTo: rear.windowNumber) }
            // Not the others: with all of them a click on the panel would bring them over it.
            for window in wanted { window.orderFrontRegardless() }
            asked.removeAllObjects()
        } else if var above = frontWindow() {
            // On top of the normal windows they would cover the app the user has just gone to. Each under the one before:
            // all of them put right under another app's window are for a moment told in the wrong order.
            for window in shown.reversed() {
                window.order(.below, relativeTo: above)
                above = window.windowNumber
            }
        } else {
            for window in shown.reversed() { window.orderBack(nil) }
        }
    }

    private static func level(active: Bool) -> NSWindow.Level { active ? .floating : .normal }

    /// Those not on the screen come first: they have no place to keep.
    private var rearmostFirst: [NSWindow] {
        let order = NSWindow.windowNumbers(options: [])?.map(\.intValue) ?? []
        return windows.allObjects.map { ($0, order.firstIndex(of: $0.windowNumber) ?? .max) }.sorted { $0.1 > $1.1 }.map(\.0)
    }

    /// The front window of the app now in front: its first window in the normal layer, in the window server's list
    /// (front to back). Numbers, owners and layers need no screen recording permission.
    static func frontAppWindow() -> Int? {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier, pid != ProcessInfo.processInfo.processIdentifier,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        return topWindow(of: pid, in: list)
    }

    static func topWindow(of pid: pid_t, in list: [[String: Any]]) -> Int? {
        let window = list.first { ($0[kCGWindowOwnerPID as String] as? Int) == Int(pid) && ($0[kCGWindowLayer as String] as? Int) == 0 }
        return window?[kCGWindowNumber as String] as? Int
    }
}
