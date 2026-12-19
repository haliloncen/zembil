import AppKit

/// Where the settings window keeps its size, place and section between openings. The app passes its defaults; demos,
/// tests and agent runs keep them in memory, so they never touch the user's.
@MainActor
public protocol SettingsWindowMemory: AnyObject {
    var frame: String? { get set }
    var section: String? { get set }
}

@MainActor
public final class MemorySettingsWindowMemory: SettingsWindowMemory {
    public var frame: String?
    public var section: String?
    public init() {}
}

@MainActor
public final class DefaultsSettingsWindowMemory: SettingsWindowMemory {
    private let defaults: UserDefaults
    public init(_ defaults: UserDefaults) { self.defaults = defaults }
    public var frame: String? {
        get { defaults.string(forKey: "settingsWindow.frame") }
        set { defaults.set(newValue, forKey: "settingsWindow.frame") }
    }

    public var section: String? {
        get { defaults.string(forKey: "settingsWindow.section") }
        set { defaults.set(newValue, forKey: "settingsWindow.section") }
    }
}

/// Makes the app active and gives the activation back. The app passes `SystemActivator`; tests pass a fake that only
/// records, and demos pass none: nothing here may take the focus from the user's app by itself.
@MainActor
public protocol SettingsWindowActivator: AnyObject {
    /// Zembil is the active app (it has the keyboard and the menu bar's focus).
    var isActive: Bool { get }
    /// The window was opened by the user's act: Zembil becomes active, so that the window gets the keyboard.
    func activate()
    /// Nothing of Zembil that takes typing is left: the system returns the keyboard to the app that was in front.
    func deactivate()
}

/// The real one: `NSApp.activate()` and `NSApp.deactivate()`. Only the app's own run uses it, never a test or a demo.
@MainActor
public final class SystemActivator: SettingsWindowActivator {
    public init() {}
    public var isActive: Bool { NSApp.isActive }
    public func activate() { NSApp.activate() }
    public func deactivate() { NSApp.deactivate() }
}

/// A screen as the window's placement sees it: its whole frame and the part the menu bar and the Dock leave.
public struct SettingsScreenArea: Equatable, Sendable {
    public var frame: CGRect
    public var visible: CGRect

    public init(frame: CGRect, visible: CGRect) {
        self.frame = frame
        self.visible = visible
    }

    @MainActor init(_ screen: NSScreen) { self.init(frame: screen.frame, visible: screen.visibleFrame) }
}

/// A titled window without a visible title: the system's buttons over the sidebar, the section's name over the pane, the
/// whole content on the window's own glass. Key and main, as a normal window is (the quake panel never is).
final class SettingsWindow: NSWindow {
    /// The content, which knows whether a control holds the keys and how the window closes.
    weak var settings: SettingsWindowView?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    // Escape with no control focused: a click opens the window without a ring, so the window is its own first responder
    // and the key never passes the view; without these it would go on to the app and beep.
    override func keyDown(with event: NSEvent) {
        guard event.keyCode == 53, let settings else { return super.keyDown(with: event) }
        settings.escape(isARepeat: event.isARepeat)
    }

    override func cancelOperation(_ sender: Any?) {
        guard let settings else { return super.cancelOperation(sender) }
        settings.escape(isARepeat: NSApp.currentEvent.map { $0.type == .keyDown && $0.isARepeat } ?? false)
    }
}

/// Makes, shows and remembers the settings window (docs/v2/settingswindow.md, "Window"). Nothing here activates or
/// deactivates the app by itself: the `activator`, `focusPanel` and `otherWindowOnScreen` are the app's (the user's click
/// or ⌘, comes first); a demo, a test or an agent run passes no real activator.
@MainActor
public final class SettingsWindowController: NSObject, NSWindowDelegate {
    public let view: SettingsWindowView
    public let window: NSWindow
    private let memory: SettingsWindowMemory
    /// Makes the app active when the window opens, gives the activation back when it closes with nothing of Zembil left;
    /// nil: never (demos, agent runs).
    public var activator: (any SettingsWindowActivator)?
    /// The quake panel's frame while it is on screen, so that the window opens on its screen and beside it rather than
    /// under it, and so that closing gives the keyboard back to it.
    public var panelFrame: (() -> CGRect?)?
    /// The window went away (✕, ⌘W, Esc).
    public var onClose: (() -> Void)?
    /// After closing, the quake panel is on screen: the app makes it key again and puts its focused pane first, so that
    /// typing goes on in the shell (the panel is non-activating; the app is still active).
    public var focusPanel: (() -> Void)?
    /// Another of Zembil's windows that takes typing is on screen (a file panel, an alert): the app stays active.
    public var otherWindowOnScreen: (() -> Bool)?
    /// The displays and the pointer; tests give made-up ones.
    var screens: @MainActor () -> [SettingsScreenArea] = { NSScreen.screens.map { SettingsScreenArea($0) } }
    var pointer: @MainActor () -> CGPoint = { NSEvent.mouseLocation }
    /// The window server's number of the front window of the app now in front; nil when it cannot tell.
    var frontWindow: @MainActor () -> Int? = { SettingsWindowController.frontAppWindow() }
    /// Puts the window in front: key and in front, or in front regardless (the activation was declined). Tests record it
    /// instead, so that no window comes on screen.
    var orderFront: @MainActor (_ window: NSWindow, _ regardless: Bool) -> Void = { window, regardless in
        if regardless { window.orderFrontRegardless() } else { window.makeKeyAndOrderFront(nil) }
    }
    /// Runs the check for a declined activation a moment after the request (`activationWait`): `NSApp.activate()` only
    /// asks, and the app turns active some run-loop turns later. Tests run it when they choose.
    var afterActivation: @MainActor (_ check: @escaping @MainActor () -> Void) -> Void = { check in
        Task { @MainActor in
            try? await Task.sleep(for: SettingsWindowController.activationWait)
            check()
        }
    }
    /// How long a granted activation may take before the window comes forward regardless.
    static let activationWait: Duration = .milliseconds(250)
    private var watchers: [NSObjectProtocol] = []
    /// An opening asked to activate the app and it has not come through yet; cleared when it does and when the window
    /// closes meanwhile.
    private var awaitsActivation = false

    public init(view: SettingsWindowView, memory: SettingsWindowMemory = MemorySettingsWindowMemory()) {
        self.view = view
        self.memory = memory
        let window = SettingsWindow(contentRect: CGRect(origin: .zero, size: SettingsWindowMetrics.defaultSize),
                                    styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: true)
        window.settings = view
        self.window = window
        super.init()
        window.title = SettingsKitStrings.settings
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        // An empty toolbar in the unified style: the title bar is as tall as the strip the content leaves for it, and the
        // window's buttons sit in its middle, inside the sidebar's card (as System Settings has them).
        let toolbar = NSToolbar(identifier: "works.halil.zembil.settings")
        window.toolbar = toolbar
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = false
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.contentMinSize = SettingsWindowMetrics.minimumSize
        window.contentMaxSize = SettingsWindowMetrics.maximumSize
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.tabbingMode = .disallowed
        window.animationBehavior = .documentWindow
        window.contentView = Self.backdrop(around: view)
        window.delegate = self
        view.onClose = { [weak self] in self?.close() }
        // Only the user's choice is remembered; a notice or a menu that opens the window on its section is not.
        view.onSectionChange = { [weak self] in self?.memory.section = $0.rawValue }
        view.onSectionShown = { [weak self] in self?.window.title = Self.title(for: $0) }
        if let remembered { view.section = remembered }
        window.title = Self.title(for: view.section)
        // Normal while another app is in front; while Zembil is, it stands with the quake panel (level floating), so that
        // the panel does not cover the window it was opened from (docs/v2/settingswindow.md, "Level").
        let center = NotificationCenter.default
        watchers = [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification].map { name in
            center.addObserver(forName: name, object: NSApp, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.followActivation() } }
        }
    }

    isolated deinit { for watcher in watchers { NotificationCenter.default.removeObserver(watcher) } }

    /// The window's own glass under the content: what lies behind the window, blurred. Off screen it draws nothing; the
    /// theme's wash over it is what pictures show.
    private static func backdrop(around view: SettingsWindowView) -> NSView {
        let glass = NSVisualEffectView(frame: view.frame)
        glass.material = .underWindowBackground
        glass.blendingMode = .behindWindow
        glass.state = .active
        view.frame = glass.bounds
        view.autoresizingMask = [.width, .height]
        glass.addSubview(view)
        return glass
    }

    /// On screen, or in the Dock as a miniature (minimised with ⌘M or the yellow button): still open, so that the next
    /// opening brings it back where it was instead of placing it anew.
    public var isOpen: Bool { Self.isOpen(visible: window.isVisible, miniaturized: window.isMiniaturized) }

    static func isOpen(visible: Bool, miniaturized: Bool) -> Bool { visible || miniaturized }

    /// The section the user chose last (the sidebar, ⌘1–9), kept between openings; nil before the first choice.
    public var remembered: SettingsWindowSection? { memory.section.flatMap(SettingsWindowSection.init(rawValue:)) }

    /// The window's title (hidden, but VoiceOver, Mission Control and the Window list say it): "Settings — Appearance",
    /// both words in the language shown.
    public static func title(for section: SettingsWindowSection) -> String {
        // Two localised words with a dash between them, as macOS writes a window's document and state. l10n-scan: off
        SettingsKitStrings.settings + " — " + section.title
        // l10n-scan: on
    }

    /// Opens on `section`, on the screen the user is working on, and brings it forward. nil: the section the user chose
    /// last when the window was closed, the one it shows when it is open (the gear and ⌘, bring it forward as it is).
    /// A section given here is shown, not remembered: only the user's own choice is (`remembered`). `byKeyboard`: the
    /// sidebar takes the keyboard with its ring (⌘,), as the surface's first control did. A window that sank behind
    /// other apps (an agent app has no Dock icon and no ⌘-Tab entry) comes back this way: the gear, ⌘, and the menus'
    /// "Settings…" all call here.
    public func show(_ section: SettingsWindowSection? = nil, byKeyboard: Bool = false) {
        let wasOpen = isOpen
        if let section {
            view.section = section
        } else if !wasOpen, let remembered {
            view.section = remembered
        }
        if !wasOpen { place() }
        // A miniature in the Dock comes back where it was.
        if window.isMiniaturized { window.deminiaturize(nil) }
        activator?.activate()
        followActivation(switched: false)
        orderFront(window, false)
        // Activation is only a request from macOS 14 on, and a granted one arrives some turns later (`isActive` is still
        // false right after the call). When the system declines it, `makeKeyAndOrderFront` leaves the window behind the
        // app in front and the click seems to do nothing: still not active a moment later, the window comes forward all
        // the same, and takes the keyboard when it is clicked or once the activation comes through.
        if let activator, !activator.isActive {
            awaitsActivation = true
            afterActivation { [weak self] in
                guard let self, self.awaitsActivation else { return }
                self.awaitsActivation = false
                if !activator.isActive { self.orderFront(self.window, true) }
            }
        }
        if byKeyboard { view.focusSidebar() }
    }

    public func close() { window.performClose(nil) }

    // MARK: place

    /// Where the window opens (`frame(stored:on:screens:avoiding:)`), on the screen the user is working on.
    func place() {
        let screens = screens()
        let panel = panelFrame?()
        guard let target = Self.workingScreen(screens, panel: panel, pointer: pointer()) else { return }
        window.setFrame(Self.frame(stored: memory.frame.map(NSRectFromString), on: target, screens: screens, avoiding: panel), display: false)
    }

    /// The quake panel's screen while it is out, else the one under the pointer, else the one with the menu bar.
    static func workingScreen(_ screens: [SettingsScreenArea], panel: CGRect?, pointer: CGPoint) -> SettingsScreenArea? {
        if let panel, let home = screens.max(by: { overlap($0.frame, panel) < overlap($1.frame, panel) }), overlap(home.frame, panel) > 0 { return home }
        return screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? screens.first
    }

    /// The size it was left at, where it was left when that is this screen; left on another screen, at the same place
    /// relative to this one (as much of the free room on each side as before); its screen gone, centred. Always inside
    /// the visible part: never larger than it (down to the window's minimum), its title strip, the only place to drag it
    /// by, never out of it. Nothing stored: `firstFrame`.
    static func frame(stored: CGRect?, on target: SettingsScreenArea, screens: [SettingsScreenArea], avoiding panel: CGRect?) -> CGRect {
        guard let stored, stored.width > 0, stored.height > 0 else { return firstFrame(in: target.visible, avoiding: panel) }
        let area = target.visible, least = SettingsWindowMetrics.minimumSize
        let size = CGSize(width: max(least.width, min(stored.width, area.width)), height: max(least.height, min(stored.height, area.height)))
        let home = screens.max { overlap($0.frame, stored) < overlap($1.frame, stored) }.flatMap { overlap($0.frame, stored) > 0 ? $0 : nil }
        var origin: CGPoint
        if let home, home == target {
            // Its top edge stays where it was: that is where the title strip is.
            origin = CGPoint(x: stored.minX, y: stored.maxY - size.height)
        } else if let home {
            let from = home.visible
            func share(_ offset: CGFloat, of room: CGFloat) -> CGFloat { room > 0 ? min(1, max(0, offset / room)) : 0.5 }
            let x = share(stored.minX - from.minX, of: from.width - stored.width), y = share(stored.minY - from.minY, of: from.height - stored.height)
            origin = CGPoint(x: area.minX + x * (area.width - size.width), y: area.minY + y * (area.height - size.height))
        } else {
            origin = CGPoint(x: area.midX - size.width / 2, y: area.midY - size.height / 2)
        }
        return constrained(CGRect(origin: CGPoint(x: origin.x.rounded(), y: origin.y.rounded()), size: size), to: area)
    }

    /// Whole inside `area` when it fits; on a screen smaller than the window's minimum, its top left corner (the buttons
    /// and the title strip) inside.
    static func constrained(_ frame: CGRect, to area: CGRect) -> CGRect {
        var origin = frame.origin
        origin.x = frame.width > area.width ? area.minX : min(max(origin.x, area.minX), area.maxX - frame.width)
        origin.y = frame.height > area.height ? area.maxY - frame.height : min(max(origin.y, area.minY), area.maxY - frame.height)
        return CGRect(origin: origin, size: frame.size)
    }

    private static func overlap(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let common = a.intersection(b)
        return common.isNull ? 0 : common.width * common.height
    }

    /// Centred; below a panel that hangs from the top when the window fits there whole, else centred over everything.
    static func firstFrame(in area: CGRect, avoiding panel: CGRect?) -> CGRect {
        let size = CGSize(width: min(SettingsWindowMetrics.defaultSize.width, area.width), height: min(SettingsWindowMetrics.defaultSize.height, area.height))
        var origin = CGPoint(x: (area.midX - size.width / 2).rounded(), y: (area.midY - size.height / 2).rounded())
        if let panel, panel.intersects(area) {
            let below = panel.minY - area.minY
            if below >= size.height + 16 { origin.y = (area.minY + (below - size.height) / 2).rounded() }
        }
        return CGRect(origin: origin, size: size)
    }

    // MARK: level

    /// Floating while Zembil is active, normal while another app is. A window whose level drops goes to the top of the
    /// normal windows, over the app the user has just gone to (⌘-Tab, or System Settings opened from General): it goes
    /// back under that app's front window, or under every window when the window server does not say which that is.
    private func followActivation(switched: Bool = true) {
        let active = activator?.isActive ?? NSApp.isActive
        if active { awaitsActivation = false }
        let level: NSWindow.Level = active ? .floating : .normal
        guard window.level != level else { return }
        window.level = level
        guard switched, !active, window.isVisible else { return }
        if let front = frontWindow() { window.order(.below, relativeTo: front) } else { window.orderBack(nil) }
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

    // MARK: closing

    /// Who takes the keyboard once the window has gone.
    public enum Handback: Equatable, Sendable {
        /// The quake panel, still on screen: typing goes on in its focused pane.
        case panel
        /// Another of Zembil's windows that takes typing: the app stays active.
        case stay
        /// Nothing of Zembil: the app that was in front before.
        case previousApp
    }

    public static func handback(panelOnScreen: Bool, otherWindowOnScreen: Bool) -> Handback {
        panelOnScreen ? .panel : otherWindowOnScreen ? .stay : .previousApp
    }

    /// Decided on the run loop's next turn: while the window closes it is still key, so asking then which window is key
    /// would always answer "none of the app's" and send the keyboard away from a panel the user can still see.
    /// Only while Zembil is the active app: a window closed by its ✕ while another app is in front (a click there does
    /// not activate Zembil) leaves the keyboard where it is, with the app the user is typing in; the panel is not made key
    /// over it and nothing is deactivated.
    private func handBack() {
        guard !window.isVisible, activator?.isActive ?? NSApp.isActive else { return }
        switch Self.handback(panelOnScreen: panelFrame?() != nil, otherWindowOnScreen: otherWindowOnScreen?() ?? false) {
        case .panel: focusPanel?()
        case .stay: break
        case .previousApp: activator?.deactivate()
        }
    }

    // MARK: NSWindowDelegate

    /// Recording a key lets go of the app's global key; whoever goes elsewhere meanwhile (another app, the quake panel)
    /// gets it back: the control that holds every key lets go of the keyboard, which ends the recording (and closes an open
    /// list), as the surface did when the panel lost the keyboard.
    public func windowDidResignKey(_: Notification) {
        if view.wantsEveryKey, window.attachedSheet == nil { window.makeFirstResponder(nil) }
    }

    public func windowDidMove(_: Notification) { remember() }
    public func windowDidEndLiveResize(_: Notification) { remember() }

    public func windowWillClose(_: Notification) {
        awaitsActivation = false
        remember()
        onClose?()
        RunLoop.main.perform { [weak self] in MainActor.assumeIsolated { self?.handBack() } }
    }

    private func remember() { memory.frame = NSStringFromRect(window.frame) }
}
