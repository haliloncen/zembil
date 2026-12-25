import AccountViewKit
import AppKit

/// The window of Zembil's menu bar panel. It behaves like a menu bar extra: the item's click opens it, the same click again
/// closes it, a click anywhere else or Esc closes it. Opened by a click it takes the keyboard without activating Zembil
/// (a non-activating panel), so its keys work at once and it draws in its active colours from the first frame; when it
/// closes the keyboard goes back to the window that had it. It never brings Zembil's terminal panel forward.
///
/// It reads the app's state only while it is open: closed, `setNeedsUpdate()` costs one comparison.
@MainActor
public final class ZembilMenuController {
    /// How the panel takes the keyboard and gives it back. The app's is the system's; tests count instead, because the
    /// real calls would take the keyboard of whoever sits at the Mac.
    @MainActor
    public struct Keyboard {
        /// The window that has the keyboard now (Zembil's own; nil when another app has it).
        public var current: () -> NSWindow?
        public var take: (NSWindow) -> Void
        public var giveBack: (NSWindow) -> Void
        /// Whether a window has the keyboard now.
        public var isKey: (NSWindow) -> Bool

        public init(current: @escaping () -> NSWindow?, take: @escaping (NSWindow) -> Void, giveBack: @escaping (NSWindow) -> Void,
                    isKey: @escaping (NSWindow) -> Bool = { $0.isKeyWindow }) {
            self.current = current
            self.take = take
            self.giveBack = giveBack
            self.isKey = isKey
        }

        public static var system: Keyboard {
            Keyboard(current: { NSApp.keyWindow }, take: { $0.makeKeyAndOrderFront(nil) }, giveBack: { $0.makeKey() }, isKey: { $0.isKeyWindow })
        }
    }

    public let view: ZembilMenuView
    /// The app's state; asked only while the panel is open.
    public var state: () -> ZembilMenuState
    /// A choice was made; the panel has closed already.
    public var onAction: ((ZembilMenuAction) -> Void)?
    /// The panel opened (true) or closed (false): the app's watchers.
    public var onOpenChange: ((Bool) -> Void)?
    /// The same for the item: its button stays pressed while the panel hangs from it.
    var onOpenChangeForItem: ((Bool) -> Void)?
    /// The menu bar item's button: a mouse-down on it is the item's own click (it toggles), never a click elsewhere.
    public weak var ownButton: NSView?
    public var keyboard = Keyboard.system
    /// The theme for the appearance the panel opens in; pictures and tests fix it.
    public var lookFor: (NSAppearance) -> PanelLook = { PanelLook(theme: PanelLook.theme(for: $0)) }
    /// The event being handled (`NSApp.currentEvent`); tests give the click they hand out.
    public var currentEvent: () -> NSEvent? = { NSApp?.currentEvent }
    /// The screens' menu bar strips and our menu bar windows (`MenuBarClicks.place`); tests give their own.
    public var menuBarStrips: () -> [NSRect] = { MenuBarClicks.systemMenuBarStrips() }
    public var ourMenuBars: () -> [NSRect] = { MenuBarClicks.ourMenuBarFrames() }
    /// Where the pointer is on the screen (`NSEvent.mouseLocation`, only read); tests move their own.
    public var pointer: () -> NSPoint = { NSEvent.mouseLocation }
    /// A global press elsewhere on a menu bar, waiting for its local press (`MenuBarWait`).
    public let menuBarWait = MenuBarWait()
    /// Where the panel's decisions are written down (`MenuBarTrace`).
    public var trace = MenuBarTrace.shared
    /// The longest the panel keeps the keyboard, out of sight, for a key whose press closed it (a key-up that never comes:
    /// another window took the keyboard meanwhile).
    public var keyHoldLimit: TimeInterval = 1.5

    public private(set) var isOpen = false
    /// The panel took the keyboard when it opened (and has not given it back yet).
    public private(set) var tookKey = false
    /// For tests: how often it opened, and how often it asked the app for its state.
    public private(set) var openCount = 0
    public private(set) var stateReads = 0
    /// The click that closed the panel from outside (a monitor saw it, or the panel lost the keyboard to it). The action the
    /// same click triggers (the item's button, or its copy on another display's menu bar) must not open the panel again.
    public var closingClick: MenuBarClicks.Click? { clicks.closing }
    /// A key whose press closed the panel (Esc, or Return choosing) and that has not come up yet. Until it does the panel
    /// keeps the keyboard, out of sight and out of the pointer's way, so the key's repeats and its release never reach the
    /// window behind it: in the terminal a held Esc would reach the program (Claude Code stops its turn on Esc).
    public private(set) var holdingKey: UInt16?

    private var panel: HangingPanel?
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var updateQueued = false
    /// The click rules both menu bar panels share (`MenuBarClicks`, AccountViewKit): the click that closed the panel from
    /// outside, and when it opened (the monitors leave that click, and anything older, alone).
    private var clicks = MenuBarClicks()
    private var fading = false
    private var holdTimer: Timer?

    public init(state: @escaping () -> ZembilMenuState, look: PanelLook? = nil) {
        self.state = state
        view = ZembilMenuView(state: ZembilMenuState(version: nil, hotKeyLabel: "", panelShown: false, rows: []),
                              look: look ?? PanelLook(theme: PanelLook.theme(for: NSAppearance(named: .darkAqua)!)))
        view.onAction = { [weak self] action in self?.chosen(action) }
        view.onHeightChange = { [weak self] height, pace in self?.fit(height, pace) }
        view.onKeyUp = { [weak self] code in self?.keyCameUp(code) }
    }

    // MARK: opening and closing

    /// Opens hanging from a view of the menu bar (the item's button).
    public func open(below anchor: NSView, takeKey: Bool) {
        guard let window = anchor.window else { return }
        open(below: window.convertToScreen(anchor.convert(anchor.bounds, to: nil)), screen: window.screen, takeKey: takeKey)
    }

    /// Opens below a rectangle of a screen. `takeKey`: the keyboard comes to the panel (a click on the item); a script that
    /// opens it leaves the keyboard where it is.
    public func open(below rect: NSRect, screen: NSScreen?, takeKey: Bool) {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        endHold()
        fading = false
        // Opened again while it faded, its height still on its way: it opens in its own height, at once.
        view.motion.finish()
        clicks.opened(during: currentEvent())
        note(.open, currentEvent(), open: isOpen, takeKey ? .opensWithKey : .opens)
        panel.ignoresMouseEvents = false
        view.look = lookFor(NSApp?.effectiveAppearance ?? NSAppearance(named: .darkAqua)!)
        read(animated: false)
        view.resetFocus()
        // On a screen it stays inside its visible part; below a rectangle off every screen (pictures, agent runs) it hangs
        // there as it is.
        let visible = screen?.visibleFrame ?? NSScreen.screens.first { $0.frame.intersects(rect) }?.visibleFrame
            ?? NSRect(x: rect.midX - 2000, y: rect.minY - 2000, width: 4000, height: 2000)
        let height = view.preferredHeight(), frame = AccountsPanelController.frame(below: rect, height: height, on: visible, width: ZembilMenuView.width)
        view.motion.stands(at: height)
        panel.setFrame(frame, display: false)
        view.frame = NSRect(origin: .zero, size: frame.size)
        let wasOpen = isOpen
        isOpen = true
        openCount += 1
        panel.alphaValue = 0
        if takeKey {
            // Where the keyboard goes back: the window that has it, or where the accounts' panel (on its way out after
            // this item's press) would have given it back.
            panel.rememberKey(from: keyboard.current())
            tookKey = true
            panel.makeFirstResponder(view)
            keyboard.take(panel)
        } else {
            tookKey = false
            panel.orderFrontRegardless()
        }
        let reduced = view.look.reducedMotion
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = reduced ? 0.12 : 0.18
            panel.animator().alphaValue = 1
        }
        if !reduced, let layer = view.layer {
            // A short drop from the item on a spring, as the accounts panel's.
            let a = CASpringAnimation(keyPath: "transform.translation.y")
            a.fromValue = 8
            a.toValue = 0
            a.damping = 20
            a.stiffness = 320
            a.duration = a.settlingDuration
            layer.add(a, forKey: "drop")
        }
        watch()
        if !wasOpen {
            onOpenChangeForItem?(true)
            onOpenChange?(true)
        }
    }

    public func close(animated: Bool) { close(animated: animated, heldKey: nil) }

    /// `heldKey`: the key whose press closes the panel; the keyboard stays with the panel until that key comes up.
    func close(animated: Bool, heldKey: UInt16?) {
        guard isOpen, let panel else { return }
        isOpen = false
        menuBarWait.cancel()
        stopWatching()
        // A panel on its way out takes no clicks (a quick second click on New Tab would open two).
        panel.ignoresMouseEvents = true
        if tookKey, let heldKey, keyboard.isKey(panel) {
            hold(heldKey)
        } else {
            // The keyboard goes back at once, before the choice that closed the panel runs.
            releaseKeyboard()
        }
        onOpenChangeForItem?(false)
        onOpenChange?(false)
        if animated, !view.look.reducedMotion {
            fading = true
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.14
                panel.animator().alphaValue = 0
            }, completionHandler: { [weak self] in MainActor.assumeIsolated { self?.faded() } })
        } else {
            faded()
        }
    }

    private func faded() {
        fading = false
        // Opened again while it faded: it stays.
        guard !isOpen, let panel else { return }
        view.motion.finish()
        if holdingKey != nil {
            // Out of sight, but still holding the keyboard until the key comes up: ordered out now, the system would hand
            // the keyboard to the window behind, and the key's repeats with it.
            panel.alphaValue = 0
            return
        }
        panel.orderOut(nil)
        panel.alphaValue = 1
    }

    private func hold(_ key: UInt16) {
        holdingKey = key
        holdTimer?.invalidate()
        let timer = Timer(timeInterval: keyHoldLimit, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.releaseKeyboard() } }
        RunLoop.main.add(timer, forMode: .common)
        holdTimer = timer
    }

    private func endHold() {
        holdTimer?.invalidate()
        holdTimer = nil
        holdingKey = nil
    }

    /// A key came up in the panel: the one whose press closed it lets the keyboard go back.
    private func keyCameUp(_ code: UInt16) {
        guard !isOpen, holdingKey == code else { return }
        releaseKeyboard()
    }

    /// The keyboard goes back to the window of Zembil that had it: only while the panel still has it (a click in another
    /// app or window took it already) and only to a window that can be seen (a hidden terminal panel is never brought out).
    private func releaseKeyboard() {
        let held = holdingKey != nil
        endHold()
        guard let panel else { return }
        if tookKey {
            tookKey = false
            if let back = panel.keyReturnTarget(panelHasKey: keyboard.isKey(panel)) { keyboard.giveBack(back) }
        }
        panel.keyReturnsTo = nil
        if held, !isOpen, !fading {
            panel.orderOut(nil)
            panel.alphaValue = 1
        }
    }

    /// The item's click: open (with the keyboard) when closed, close when open.
    public func toggle(below anchor: NSView, event: NSEvent? = nil) {
        toggle(event: event) { open(below: anchor, takeKey: true) }
    }

    /// What a click on the item does: closes the panel when it is open; otherwise opens it with `open`, unless this very
    /// click is the one that just closed it from outside (a press on the item's copy on another display's menu bar, seen
    /// by the monitor first; the panel losing the keyboard to the press).
    public func toggle(event: NSEvent?, open: () -> Void) {
        let wasOpen = isOpen
        let answer = clicks.toggle(isOpen: isOpen, event: event, pointer: pointer())
        note(.action, event, open: wasOpen, clicks.lastReason)
        switch answer {
        case .close: close(animated: true)
        case .stayClosed: break
        case .open: open()
        }
    }

    /// `event` is the click that closed the panel: the same mouse-down, or its mouse-up (`MenuBarClicks.isClosingClick`).
    func isClosingClick(_ event: NSEvent?) -> Bool { clicks.isClosingClick(event) }

    // MARK: following the app

    /// Something the panel shows may have changed. Closed: nothing happens. Open: the state is read once on the next turn
    /// of the run loop, however many changes came.
    public func setNeedsUpdate() {
        guard isOpen, !updateQueued else { return }
        updateQueued = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.updateQueued = false
            guard self.isOpen else { return }
            self.read(animated: true)
        }
    }

    /// For tests: what the next turn of the run loop does.
    public func updateNowForTesting() {
        updateQueued = false
        if isOpen { read(animated: false) }
    }

    private func read(animated: Bool) {
        stateReads += 1
        view.apply(state(), animated: animated)
    }

    /// The panel follows its content's height, its top staying under the item, as the accounts panel does (`PanelMotion`).
    private func fit(_ height: CGFloat, _ pace: PanelMotion.Pace) {
        guard isOpen, let panel else { return }
        let visible = panel.screen?.visibleFrame ?? panel.frame.insetBy(dx: 0, dy: -2000)
        view.motion.setHeight(height, limit: visible.height - 16, pace)
    }

    /// A choice that changes something the panel itself shows and leaves it open (owner, 2026-12-19: the speaker mutes or
    /// unmutes without closing the panel); every other choice closes it first.
    public static func keepsOpen(_ action: ZembilMenuAction) -> Bool { action == .toggleSounds }

    private func chosen(_ action: ZembilMenuAction) {
        // A panel on its way out chooses nothing (a quick double-click on Show Zembil would show and hide it).
        guard isOpen else { return }
        if Self.keepsOpen(action) {
            onAction?(action)
            read(animated: true)
            return
        }
        close(animated: true, heldKey: view.choosingKey)
        onAction?(action)
    }

    // MARK: clicks elsewhere

    /// A mouse-down that did not reach the panel (the app's monitors; `window` nil for another process's window). A press
    /// on the item's own button is left to the button, which toggles; on macOS 27 that press comes to the global monitor
    /// first, in the menu bar host's window, and then to the local one (`MenuBarClicks`): a global press on the own
    /// item is left alone too, and one elsewhere on a menu bar waits a moment for its local press (`MenuBarWait`).
    /// Anything else closes the panel and is remembered, so that the action the same press triggers (the item's copy on
    /// another display) does not open it again. Returns true when it closed.
    ///
    /// Without these rules the item could never close its panel: the monitor closed the panel and the action, finding it
    /// closed, opened it again (`ToggleTests.theSameClickAgainClosesItAndItStaysClosed`, `RealClicksTests`).
    @discardableResult
    public func mouseDown(_ event: NSEvent?, in window: NSWindow?) -> Bool {
        let source: MenuBarTrace.Source = window == nil ? .global : .local
        guard isOpen else {
            note(source, event, open: false, .closedAlready)
            return false
        }
        // Where the pointer was as the press was seen: the safety net tells this click from the item's next one by it.
        let at = pointer()
        if window != nil, menuBarWait.cancel() { note(source, event, open: true, .waitedFor, at: at) }
        if let window, window === panel {
            note(source, event, open: true, .inThePanel, at: at)
            return false
        }
        if let event, clicks.predatesOpening(event) {
            note(source, event, open: true, .openingClick, at: at)
            return false
        }
        if let window, let button = ownButton, window === button.window {
            note(source, event, open: true, .ownItemLocal, at: at)
            return false
        }
        var item: NSRect?
        if window == nil, let event {
            item = ownItemFrame
            switch MenuBarClicks.place(of: MenuBarClicks.screenPoint(of: event), ownItem: item, strips: menuBarStrips(), ourBars: ourMenuBars()) {
            case .ownItem:
                note(source, event, open: true, .ownItemGlobal, at: at, item: item)
                return false
            case .menuBar:
                note(source, event, open: true, .waits, at: at, item: item)
                menuBarWait.start(event) { [weak self] event in
                    guard let self, self.isOpen else { return }
                    self.note(.wait, event, open: true, .noLocalPress, at: at)
                    self.clicks.closed(by: event, local: false, pointer: at)
                    self.close(animated: true)
                }
                return false
            case .elsewhere: break
            }
        }
        note(source, event, open: true, .elsewhere, at: at, item: item)
        menuBarWait.cancel()
        clicks.closed(by: event, local: window != nil, pointer: at)
        close(animated: true)
        return true
    }

    /// A decision in the trace, with where the pointer is (`at`: where it was when the press was seen).
    private func note(_ source: MenuBarTrace.Source, _ event: NSEvent?, open: Bool, _ decision: MenuBarTrace.Decision, at: NSPoint? = nil,
                      item: NSRect? = nil) {
        trace.note(.zembil, source, event, open: open, decision, at: at ?? pointer(), item: item)
    }

    /// The own item's button on the screen, while it shows.
    private var ownItemFrame: NSRect? {
        guard let button = ownButton, let window = button.window, window.isVisible else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    /// The same without the event (`ctl zpanel outside`).
    @discardableResult
    public func mouseDownElsewhere(in window: NSWindow?) -> Bool { mouseDown(nil, in: window) }

    private func watch() {
        stopWatching()
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] event in
            nonisolated(unsafe) let event = event
            MainActor.assumeIsolated { _ = self?.mouseDown(event, in: nil) }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .leftMouseUp], handler: { [weak self] event in
            nonisolated(unsafe) let event = event
            MainActor.assumeIsolated {
                guard let self else { return }
                if event.type == .leftMouseUp { self.mouseCameUp() } else { _ = self.mouseDown(event, in: event.window) }
            }
            return event
        }) { monitors.append(local) }
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.close(animated: false) }
        })
        if let panel {
            // The keyboard went elsewhere (⌘Tab, another panel took it): a menu closes then too.
            observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, self.isOpen, self.tookKey else { return }
                    self.tookKey = false
                    // A press took the keyboard (on the item itself, its copy, another window), or only the time is known
                    // (a click on the desktop takes it before any monitor sees the press): the action of a press on the
                    // menu bar that follows must not open the panel again (`MenuBarClicks`).
                    let event = self.currentEvent()
                    self.note(.resign, event, open: true, .lostKey)
                    self.menuBarWait.cancel()
                    self.clicks.closedByLosingKey(during: event, pointer: self.pointer())
                    self.close(animated: true)
                }
            })
        }
    }

    /// A real menu bar button ends its click on mouse-up and may let go of its highlight then: the item takes it again.
    private func mouseCameUp() {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isOpen else { return }
            self.onOpenChangeForItem?(true)
        }
    }

    private func stopWatching() {
        for m in monitors { NSEvent.removeMonitor(m) }
        monitors = []
        for o in observers {
            NotificationCenter.default.removeObserver(o)
            NSWorkspace.shared.notificationCenter.removeObserver(o)
        }
        observers = []
    }

    private func makePanel() -> HangingPanel {
        let p = HangingPanel(contentRect: NSRect(x: -30000, y: 0, width: ZembilMenuView.width, height: 300),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        p.isFloatingPanel = true
        // Clicks never ask for the keyboard; it is given when the item's click opens the panel.
        p.becomesKeyOnlyIfNeeded = true
        p.hidesOnDeactivate = false
        p.level = .popUpMenu
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        p.isReleasedWhenClosed = false
        p.animationBehavior = .none
        p.contentView = view
        // Clipped round, so the window server's shadow is round too (no grey square corners).
        p.cornerRadius = PanelLook.radius
        p.initialFirstResponder = view
        // Esc acts on its press (one per press, `HangingPanel`); the panel keeps the keyboard until it comes up.
        p.onEscape = { [weak self] in
            guard let self else { return }
            self.note(.esc, nil, open: self.isOpen, .escape)
            self.close(animated: true, heldKey: 53)
        }
        return p
    }

    /// The panel's window, for tests and pictures.
    public var windowForTesting: NSPanel? { panel }
}
