import AppKit
import PanelKit
import Sparkle

/// Keeps Sparkle's own windows (checking, the update with its notes, the download, ready to install) in front of Zembil's
/// (docs/v2/updates.md, "In front"). Sparkle leaves them at the normal level, under the settings window and the open quake
/// panel, and hands them to nobody. So each window that belongs to a class of its framework joins `PanelPeers`.
///
/// No class is named, and only a window at the normal level is touched: if a later Sparkle makes its windows another way,
/// they stay where Sparkle puts them. Its alerts are the system's, above every floating window by themselves.
@MainActor
final class UpdateWindows: NSObject {
    private let framework: Bundle
    private let peers: PanelPeers
    private let isActive: @MainActor () -> Bool
    /// Makes Zembil the active app. Tests record it instead.
    var activate: @MainActor () -> Void = { NSApp.activate() }

    init(of framework: Bundle = Bundle(for: SPUStandardUserDriver.self), peers: PanelPeers = .shared,
         isActive: @escaping @MainActor () -> Bool = { NSApp.isActive }) {
        self.framework = framework
        self.peers = peers
        self.isActive = isActive
        super.init()
        let center = NotificationCenter.default
        // AppKit sends a window `update()` before it shows it, so the level is right from the first frame, also for one that
        // is ordered in without the keyboard (the download, when the button before it was pressed from another window).
        center.addObserver(self, selector: #selector(windowUpdated), name: NSWindow.didUpdateNotification, object: nil)
        for name in [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification] {
            center.addObserver(self, selector: #selector(followActivation), name: name, object: nil)
        }
    }

    // On every turn of the event loop for every window on the screen: the cheap questions first.
    @objc private func windowUpdated(_ note: Notification) {
        guard let window = note.object as? NSWindow, window.level == .normal, !peers.contains(window), isFrameworks(window) else { return }
        peers.add(window, active: isActive())
    }

    /// The user asks for a check. If one goes on already, Sparkle only shows its window again, behind another app perhaps: it
    /// is to come in front as a new one does.
    func comeForward() {
        for window in NSApplication.shared.windows where window.isVisible && peers.contains(window) && isFrameworks(window) {
            peers.add(window, active: isActive())
        }
        // Sparkle does it only when `NSApp.isActive` is false, and that is true while the quake panel has the keyboard over
        // another app (docs/m0/panel.md): its window would come up without Zembil being the app in front.
        activate()
    }

    @objc private func followActivation() { peers.follow(active: isActive()) }

    /// The window, or whoever runs it, is of a class of the framework or of one made from such a class (key-value observing
    /// makes one at run time).
    private func isFrameworks(_ window: NSWindow) -> Bool {
        let owners: [NSObject?] = [window, window.windowController, window.delegate as? NSObject, window.contentViewController]
        return owners.contains { owner in
            guard let owner else { return false }
            return sequence(first: type(of: owner) as AnyClass, next: { $0.superclass() }).contains { Bundle(for: $0) == framework }
        }
    }
}
