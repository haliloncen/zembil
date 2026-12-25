import AppKit

/// Tells the island when nobody can see it: displays asleep, session locked or switched away, a full-screen app hiding the
/// menu bar. Also the two system settings that make it quieter.
/// Event driven; it never polls.
@MainActor
final class MascotEnvironment {
    var onPause: ((MascotBrain.Pause, Bool) -> Void)?
    var onConditions: (() -> Void)?
    /// A display began or stopped hiding its menu bar.
    var onMenuBar: ((CGDirectDisplayID, Bool) -> Void)?
    /// Increase Contrast, Reduce Transparency and the like.
    var onDisplayOptions: (() -> Void)?

    /// A display with an island, and the menu bar height it has when nothing hides it.
    struct Display: Equatable {
        var id: CGDirectDisplayID
        var frame: CGRect
        var menuBarHeight: CGFloat
        var hasNotch: Bool
    }
    var displays: [Display] = [] { didSet { if displays != oldValue { hidden.formIntersection(displays.map(\.id)) } } }

    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []
    private var presentation: NSKeyValueObservation?
    private var hidden: Set<CGDirectDisplayID> = []
    private(set) var isAsleep = false
    private(set) var isAway = false

    init() {
        let workspace = NSWorkspace.shared.notificationCenter, local = NotificationCenter.default
        func on(_ center: NotificationCenter, _ name: Notification.Name, _ run: @escaping @MainActor () -> Void) {
            tokens.append((center, center.addObserver(forName: name, object: nil, queue: .main) { _ in MainActor.assumeIsolated { () -> Void in run() } }))
        }
        on(workspace, NSWorkspace.screensDidSleepNotification) { [weak self] in self?.sleeps(true) }
        on(workspace, NSWorkspace.screensDidWakeNotification) { [weak self] in self?.sleeps(false) }
        on(workspace, NSWorkspace.sessionDidResignActiveNotification) { [weak self] in self?.leaves(true) }
        on(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { [weak self] in self?.leaves(false) }
        // The names are not documented, the mechanism is. If they ever stop coming, a locked screen still covers the
        // island's window and the occlusion state pauses the mascot.
        let distributed = DistributedNotificationCenter.default()
        on(distributed, Notification.Name("com.apple.screenIsLocked")) { [weak self] in self?.leaves(true) }
        on(distributed, Notification.Name("com.apple.screenIsUnlocked")) { [weak self] in self?.leaves(false) }
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            on(workspace, name) { [weak self] in self?.checkMenuBars() }
        }
        on(workspace, NSWorkspace.accessibilityDisplayOptionsDidChangeNotification) { [weak self] in self?.onConditions?(); self?.onDisplayOptions?() }
        on(local, .NSProcessInfoPowerStateDidChange) { [weak self] in self?.onConditions?() }
        if let app = NSApp {
            presentation = app.observe(\.currentSystemPresentationOptions, options: [.new]) { [weak self] _, _ in
                DispatchQueue.main.async { MainActor.assumeIsolated { () -> Void in self?.checkMenuBars() } }
            }
        }
    }

    func invalidate() {
        tokens.forEach { $0.0.removeObserver($0.1) }
        tokens.removeAll()
        presentation?.invalidate()
        presentation = nil
    }

    var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    var lowPower: Bool { ProcessInfo.processInfo.isLowPowerModeEnabled }

    private func sleeps(_ on: Bool) { isAsleep = on; onPause?(.displaysAsleep, on) }
    private func leaves(_ on: Bool) { isAway = on; onPause?(.sessionAway, on) }

    /// Looks which of our displays show their menu bar right now.
    func checkMenuBars() {
        guard !displays.isEmpty, let windows = Self.windows() else { return }
        for d in displays {
            let now = isHidden(d, windows)
            guard now != hidden.contains(d.id) else { continue }
            if now { hidden.insert(d.id) } else { hidden.remove(d.id) }
            onMenuBar?(d.id, now)
        }
    }

    /// Also asked right before a gesture.
    func isMenuBarHidden(_ id: CGDirectDisplayID) -> Bool {
        checkMenuBars()
        return hidden.contains(id)
    }

    private func isHidden(_ d: Display, _ windows: [[String: Any]]) -> Bool {
        if Self.menuBarWindow(on: d.frame, windows) { return false }
        // No menu bar on this display. Either an app hides it, or the user lets it hide itself everywhere, which is no
        // reason to leave.
        if !d.hasNotch { return Self.isCovered(d.frame, windows) }
        let hiding: NSApplication.PresentationOptions = [.fullScreen, .hideMenuBar, .autoHideMenuBar]
        return !NSApp.currentSystemPresentationOptions.isDisjoint(with: hiding) || d.menuBarHeight > 0
    }

    private static func windows() -> [[String: Any]]? { CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] }

    static func isFullScreen(on screen: CGRect) -> Bool { windows().map { !menuBarWindow(on: screen, $0) && isCovered(screen, $0) } ?? false }

    /// The same question while the terminal panel is out. Its shadow is a window over the whole display, so `isCovered` alone says
    /// yes on every Mac whose menu bar hides itself.
    static func isTakenByAnApp(_ screen: CGRect) -> Bool {
        guard let options = NSApp?.currentSystemPresentationOptions, let windows = windows() else { return false }
        return isTakenByAnApp(screen, options, windows)
    }

    /// The options speak of the app in front, wherever it is: a menu bar on this display says it is on another one. Where menu
    /// bars hide themselves none says so, and only a window over this display tells that it is here. The panel's shadow does not
    /// count, nor does the Dock's window, which is as large as the display too.
    static func isTakenByAnApp(_ screen: CGRect, _ options: NSApplication.PresentationOptions, _ windows: [[String: Any]]) -> Bool {
        guard !options.isDisjoint(with: [.fullScreen, .hideMenuBar]), !menuBarWindow(on: screen, windows) else { return false }
        let apps = windows.filter {
            ($0[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value != getpid() && $0[kCGWindowLayer as String] as? Int != Int(CGWindowLevelForKey(.dockWindow))
        }
        return isCovered(screen, apps, below: 40) // on a display with a notch, full screen begins under it
    }

    private static func bounds(_ w: [String: Any]) -> CGRect? {
        (w[kCGWindowBounds as String] as? NSDictionary).flatMap { CGRect(dictionaryRepresentation: $0) }
    }

    /// An app's window that reaches from the very top of the display, or less than `below` under it, to its bottom: nothing but
    /// full screen does that.
    static func isCovered(_ screen: CGRect, _ windows: [[String: Any]], below: CGFloat = 1) -> Bool {
        guard let main = NSScreen.screens.first else { return false }
        let area = CGRect(x: screen.minX, y: main.frame.maxY - screen.maxY, width: screen.width, height: screen.height)
        return windows.contains { w in
            guard let layer = w[kCGWindowLayer as String] as? Int, layer >= 0, layer < Int(CGWindowLevelForKey(.mainMenuWindow)), let b = bounds(w) else { return false }
            return b.minY > area.minY - 1 && b.minY < area.minY + below && b.maxY >= area.maxY - 1 && b.intersection(area).width > area.width / 4
        }
    }

    /// The window server draws one menu bar window per display, at the main menu level.
    static func menuBarWindow(on screen: CGRect, _ windows: [[String: Any]]) -> Bool {
        guard let main = NSScreen.screens.first else { return true }
        let top = main.frame.maxY - screen.maxY // y down from the main display's top
        return windows.contains { w in
            guard w[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.mainMenuWindow)), let b = bounds(w) else { return false }
            return abs(b.minX - screen.minX) < 2 && abs(b.width - screen.width) < 2 && b.maxY > top + 1 && b.minY < top + 40
        }
    }
}
