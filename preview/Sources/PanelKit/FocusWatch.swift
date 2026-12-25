import AppKit

/// What macOS tells about the keyboard, handed to `FocusAway`, and its answer carried out on the panel. Off, or with the panel
/// away, it watches nothing.
///
/// macOS does not say who has the keyboard (that takes the Accessibility permission). What it says without asking: which of
/// our own windows is key, which app comes to the front, that a button went down in another app, and which windows are on the
/// screen, whose they are and which one a click would hit.
@MainActor
public final class FocusWatch {
    /// Another process's window. `owner`: its bundle id, or the process's name.
    struct Window: Equatable, Sendable {
        var number: Int
        var owner: String
        var isRegular: Bool
    }

    /// Everything asked of the Mac; tests answer in its place.
    struct System {
        var front: @MainActor () -> FocusAway.Front
        /// One of our windows is key, or we are the app in front without one (on the way from one of our windows to another).
        var hasKeyboard: @MainActor () -> Bool
        var isPressed: @MainActor () -> Bool
        var pointer: @MainActor () -> CGPoint
        /// Whose window lies there. `isDrag`: something may be dragged, and its picture lies in between.
        var spot: @MainActor (_ at: CGPoint, _ isDrag: Bool) -> FocusAway.Spot
        /// The numbers of the windows on the screen.
        var numbers: @MainActor () -> Set<Int>
        /// Other processes' windows on the screen without these.
        var windows: @MainActor (_ without: Set<Int>) -> [Window]
        var now: @MainActor () -> TimeInterval
        var after: @MainActor (TimeInterval, @escaping @MainActor () -> Void) -> Void
    }

    public var isOn = false {
        didSet {
            guard isOn != oldValue else { return }
            rule = FocusAway()
            if isOn, panel.wantShown {
                panelWillShow()
                if !panel.isMoving { panelRests() }
            }
            update()
        }
    }

    /// The settings window's part: whether it is open, and whether it has the keyboard.
    public var settings: @MainActor () -> (isOpen: Bool, isKey: Bool) = { (false, false) }
    /// Shows the panel again behind the settings window, which keeps the keyboard.
    public var comeBack: @MainActor () -> Void = {}
    public var log: @MainActor (String) -> Void = { _ in }

    public private(set) var rule = FocusAway()
    private let panel: BodyPanelController
    private let system: System
    /// Every observer, with the way to be rid of it.
    private var watchers: [() -> Void] = []
    /// Where the button went down.
    private var pressedAt = CGPoint.zero
    /// Our window that let the keyboard go last.
    private weak var lastKey: NSWindow?
    private var isMenuOpen = false
    private var isCheckQueued = false
    /// The windows that were there while we had the keyboard: none of them took it.
    private var usual: Set<Int> = []
    /// Counted, so that a look or a count that is out of date does nothing.
    private var looks = 0, takes = 0

    private enum Watching: String { case nothing, settings, everything }
    private var watching = Watching.nothing

    public convenience init(panel: BodyPanelController) { self.init(panel: panel, system: .mac(panel)) }

    init(panel: BodyPanelController, system: System) {
        self.panel = panel
        self.system = system
    }

    // MARK: what the app tells

    public func panelWillShow() {
        guard isOn else { return }
        usual = system.numbers()
        tell(.willShow(front: system.front()))
        checkSoon()
    }

    public func panelRests() {
        guard isOn else { return }
        check()
        tell(.rests)
    }

    public func panelWillHide() { if isOn { tell(.willHide) } }
    public func settingsClosed() { if isOn { tell(.settingsClosed) } }

    /// The hotkey, the menu bar item or the island asks to toggle a panel that the same act has just sent away.
    public var swallowsToggle: Bool { isOn && rule.swallowsToggle(at: system.now()) }

    // MARK: events

    /// Public for `ctl`, which tells made-up ones in an agent run.
    public func tell(_ event: FocusAway.Event) {
        let action = rule.handle(event, at: system.now())
        // l10n-scan: off (a line for the log, not UI)
        log("focus: \(event) → \(action)")
        // l10n-scan: on
        switch action {
        case .nothing: break
        case .hide:
            panel.hide(byItself: true)
            tell(.left(settingsOpen: settings().isOpen))
        case let .look(delay):
            looks += 1
            let number = looks
            system.after(delay) { [weak self] in
                guard let self, number == looks, isOn else { return }
                tell(.looked(standing))
            }
        case .comeBack: comeBack()
        }
        update()
    }

    /// Who has the keyboard now: asked on the turn after one of our windows took it or let it go, when it is known whether
    /// another of ours has it.
    func check() {
        guard isOn else { return }
        if rule.comesBack, settings().isKey { return tell(.settingsTaken) }
        let has = isMenuOpen || system.hasKeyboard()
        guard rule.isOut, has != rule.hasKeyboard else { return }
        if has {
            tell(.keyboardTaken)
            // A second later: a prompt that has just given the keyboard back is still fading, and is no usual window.
            takes += 1
            let number = takes
            system.after(1) { [weak self] in
                guard let self, number == takes, rule.isOut, rule.hasKeyboard else { return }
                usual = system.numbers()
            }
        } else {
            notePress()
            tell(.keyboardLost(closed: lastKey.map { !$0.isVisible } ?? true))
        }
    }

    private func checkSoon() {
        guard !isCheckQueued else { return }
        isCheckQueued = true
        system.after(0) { [weak self] in
            self?.isCheckQueued = false
            self?.check()
        }
    }

    /// A button that is down already: macOS takes the keyboard first and tells of the press after it (macOS 27.3,
    /// docs/v2/zembilpanel.md), and a press in our own window reaches no monitor.
    private func notePress() { if system.isPressed() { pressed() } }

    func pressed() {
        guard rule.isOut, !rule.isPressed else { return }
        pressedAt = system.pointer()
        tell(.pressed(on: system.spot(pressedAt, false)))
        followPress()
    }

    /// Further than a hand moves in a click. A click does not drag anything into the panel, though the panel may be under the
    /// pointer once it is over: ⌘-Tab's row and Mission Control lie above it and go.
    private static let drag: CGFloat = 10

    /// Asked for, not only heard: a drag from one app to another may swallow the button's way up.
    private func followPress() {
        system.after(0.05) { [weak self] in
            guard let self, rule.isPressed else { return }
            released()
            if rule.isPressed { followPress() }
        }
    }

    func released() {
        guard rule.isPressed, !system.isPressed() else { return }
        check()
        let at = system.pointer(), isDrag = hypot(at.x - pressedAt.x, at.y - pressedAt.y) >= Self.drag
        tell(.released(intoZembil: isDrag && system.spot(at, true) == .zembil))
    }

    func activated(_ app: FocusAway.Front) {
        guard rule.isOut else { return }
        check()
        notePress()
        tell(.activated(app))
    }

    // MARK: the windows

    // Processes' names, not UI. l10n-scan: off
    /// They draw ⌘-Tab's row and Mission Control.
    private static let switchers: Set<String> = ["com.apple.dock", "com.apple.WindowManager"]

    /// They come and go while somebody types and do not take the keyboard by themselves: banners, the volume, what an input
    /// method shows. (A click in one does, for a banner's reply: `FocusAway.Spot.helper`.)
    private static func isQuiet(_ owner: String) -> Bool {
        ["com.apple.notificationcenterui", "com.apple.OSDUIHelper"].contains(owner)
            || ["com.apple.TextInput", "com.apple.inputmethod."].contains { owner.hasPrefix($0) }
    }
    /// The menu bar and the pointer's own pictures are its windows.
    fileprivate static let windowServer = "Window Server"
    /// The menu bar's items, where they are windows. What opens under one is a new window.
    private static let menuBar: Set<String> = ["com.apple.controlcenter", "com.apple.systemuiserver"]
    // l10n-scan: on

    /// What a click in another process's window means. `nil`: the window server's own, which says nothing about it.
    /// The widgets on the desktop are Notification Center's, as the banners are, but lie below every window.
    static func spot(owner: String, isRegular: Bool, layer: Int) -> FocusAway.Spot? {
        if isRegular { return .regularApp }
        if owner == windowServer { return nil }
        return layer < 0 || switchers.contains(owner) || menuBar.contains(owner) ? .other : .helper
    }

    private var standing: FocusAway.Standing {
        let new = system.windows(usual).filter { !$0.isRegular && !Self.isQuiet($0.owner) }
        if new.contains(where: { !Self.switchers.contains($0.owner) }) { return .helper }
        return new.isEmpty ? .nothing : .switching
    }

    // MARK: watching

    private func update() {
        let now: Watching = !isOn ? .nothing : rule.isOut ? .everything : rule.comesBack ? .settings : .nothing
        guard now != watching else { return }
        watchers.forEach { $0() }
        watchers = []
        isMenuOpen = false
        watching = now
        guard now != .nothing else { return }
        let ours = NotificationCenter.default
        watch(ours, NSWindow.didBecomeKeyNotification) { watch, _ in watch.checkSoon() }
        guard now == .everything else { return }
        watch(ours, NSWindow.didResignKeyNotification) { watch, note in
            watch.lastKey = note.object as? NSWindow
            watch.checkSoon()
        }
        // A menu of ours: the keyboard is with it, whatever window is key.
        watch(ours, NSMenu.didBeginTrackingNotification) { watch, _ in watch.isMenuOpen = true }
        watch(ours, NSMenu.didEndTrackingNotification) { watch, _ in
            watch.isMenuOpen = false
            watch.checkSoon()
        }
        watch(NSWorkspace.shared.notificationCenter, NSWorkspace.didActivateApplicationNotification) { watch, note in
            watch.activated(System.front(note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication))
        }
        // Presses in other apps only; no permission is needed for the mouse.
        let monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .leftMouseUp, .rightMouseUp, .otherMouseUp]) { [weak self] event in
            let isDown = [.leftMouseDown, .rightMouseDown, .otherMouseDown].contains(event.type)
            MainActor.assumeIsolated { isDown ? self?.pressed() : self?.released() }
        }
        if let monitor { watchers.append { NSEvent.removeMonitor(monitor) } }
    }

    private func watch(_ center: NotificationCenter, _ name: Notification.Name, _ body: @escaping @MainActor (FocusWatch, Notification) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
            nonisolated(unsafe) let note = note
            MainActor.assumeIsolated { if let self { body(self, note) } }
        }
        watchers.append { center.removeObserver(token) }
    }

    /// For `ctl`.
    public var state: [String: Any] {
        ["on": isOn, "watching": watching.rawValue, "out": rule.isOut, "hasKeyboard": rule.hasKeyboard, "comesBack": rule.comesBack,
         "front": "\(system.front())", "spot": "\(system.spot(system.pointer(), false))", "standing": "\(standing)"]
    }
}

extension FocusWatch.System {
    @MainActor static func mac(_ panel: BodyPanelController) -> Self {
        Self(
            front: { front(NSWorkspace.shared.frontmostApplication) },
            // Not `NSApp.isActive`: it is true for as long as the panel is key, whatever app is in front (docs/m0/panel.md).
            hasKeyboard: { NSApp.keyWindow != nil || front(NSWorkspace.shared.frontmostApplication) == .zembil },
            isPressed: { NSEvent.pressedMouseButtons != 0 || panel.isHeld },
            pointer: { NSEvent.mouseLocation },
            spot: { at, isDrag in
                let number = NSWindow.windowNumber(at: at, belowWindowWithWindowNumber: 0)
                if NSApp.window(withWindowNumber: number) != nil { return .zembil }
                let window = number > 0 ? list([.optionIncludingWindow], CGWindowID(number)).first : nil
                // The picture of what is dragged may lie between the pointer and the panel, and be its app's window.
                let layer = window?[kCGWindowLayer as String] as? Int ?? 0, isPicture = isDrag && layer >= Int(CGWindowLevelForKey(.draggingWindow))
                if !isPicture, let window, let pid = window[kCGWindowOwnerPID as String] as? pid_t {
                    // A menu of ours.
                    if pid == getpid() { return .zembil }
                    let app = NSRunningApplication(processIdentifier: pid)
                    let owner = app?.bundleIdentifier ?? window[kCGWindowOwnerName as String] as? String ?? FocusWatch.windowServer
                    if let spot = FocusWatch.spot(owner: owner, isRegular: app?.activationPolicy == .regular, layer: layer) { return spot }
                }
                return panel.isVisible && panel.restingRect.contains(at) ? .zembil : .other
            },
            numbers: { Set(list(onScreen).compactMap { $0[kCGWindowNumber as String] as? Int }) },
            windows: { without in
                list(onScreen).compactMap { window in
                    guard let number = window[kCGWindowNumber as String] as? Int, !without.contains(number),
                          let pid = window[kCGWindowOwnerPID as String] as? pid_t, pid != getpid(),
                          // The desktop lies below.
                          (window[kCGWindowLayer as String] as? Int ?? 0) >= 0, (window[kCGWindowAlpha as String] as? Double ?? 1) > 0.01,
                          let name = window[kCGWindowOwnerName as String] as? String, name != FocusWatch.windowServer else { return nil }
                    let app = NSRunningApplication(processIdentifier: pid)
                    return FocusWatch.Window(number: number, owner: app?.bundleIdentifier ?? name, isRegular: app?.activationPolicy == .regular)
                }
            },
            now: { ProcessInfo.processInfo.systemUptime },
            after: { delay, body in
                Task { @MainActor in
                    if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
                    body()
                }
            })
    }

    @MainActor static func front(_ app: NSRunningApplication?) -> FocusAway.Front {
        guard let app else { return .helper }
        if app.processIdentifier == getpid() { return .zembil }
        return app.activationPolicy == .regular ? .regular(app.processIdentifier) : .helper
    }

    private static let onScreen: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]

    /// The window server's list: numbers, owners and layers need no permission (0.3 ms).
    private static func list(_ option: CGWindowListOption, _ window: CGWindowID = kCGNullWindowID) -> [[String: Any]] {
        CGWindowListCopyWindowInfo(option, window) as? [[String: Any]] ?? []
    }
}
