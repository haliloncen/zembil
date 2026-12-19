import AccountKit
import AppKit

/// The window of the accounts panel: hangs from the menu bar item (or below the island's line, the settings window's "Change
/// order…", the middle of the menu bar) and behaves like a menu bar extra (fix/v2-accounts-menubar). A click on what opened it opens
/// it, a second click on the same thing closes it, never closing and opening again; a click elsewhere or Esc closes it (on
/// the history page Esc goes back first, feat/acct-history). Opened by a click it takes the keyboard without activating Zembil, so its controls
/// draw in their active look from the first frame and Esc, Tab and the arrows work at once; when it closes the keyboard
/// goes back to the window of Zembil that had it, unless something else took it meanwhile.
@MainActor
public final class AccountsPanelController {
    public let view: AccountsPanelView
    /// The panel closed (the item lets go of its highlight).
    public var onClose: (() -> Void)?
    private var panel: HangingPanel?
    private var monitors: [Any] = []
    private var resignWatch: NSObjectProtocol?
    public private(set) var isOpen = false
    /// How the panel reaches the screen. Tests keep it off the screen.
    var present: (NSPanel) -> Void = { $0.orderFrontRegardless() }
    /// Makes the panel key without activating Zembil. Tests count the requests instead of taking the keyboard.
    var takeKey: (NSPanel) -> Void = { $0.makeKey() }
    /// Gives the keyboard back to the window of Zembil that had it before the panel took it.
    var giveKeyBack: (NSWindow) -> Void = { $0.makeKey() }
    /// The window of Zembil that has the keyboard, and whether a window has it; tests pretend.
    var keyWindow: () -> NSWindow? = { NSApp?.keyWindow }
    var isKey: (NSWindow) -> Bool = { $0.isKeyWindow }
    /// The event being handled (`NSApp.currentEvent`); tests give the click they hand out.
    var currentEvent: () -> NSEvent? = { NSApp?.currentEvent }
    /// Clicks in other apps close it. Tests turn this off, so that the owner's clicks never reach a test.
    var watchesOtherApps = true
    /// The room on the panel's screen; tests keep the panel off every screen and give it room.
    var visibleFrame: (NSPanel) -> NSRect? = { $0.screen?.visibleFrame }
    /// The menu bar item's button (`AccountStatusItem`): a global press on it is the item's own click, which its local
    /// press and the button's action decide (`MenuBarClicks.place`).
    public weak var ownButton: NSView?
    /// The screens' menu bar strips and our menu bar windows; tests give their own.
    var menuBarStrips: () -> [NSRect] = { MenuBarClicks.systemMenuBarStrips() }
    var ourMenuBars: () -> [NSRect] = { MenuBarClicks.ourMenuBarFrames() }
    /// Where the pointer is on the screen (`NSEvent.mouseLocation`, only read); tests move their own.
    var pointer: () -> NSPoint = { NSEvent.mouseLocation }
    /// A global press elsewhere on a menu bar, waiting for its local press (`MenuBarWait`).
    let menuBarWait = MenuBarWait()
    /// Where the panel's decisions are written down (`MenuBarTrace`).
    public var trace = MenuBarTrace.shared

    /// The click rules both menu bar panels share (`MenuBarClicks`): the click that closed the panel from outside, and
    /// when it opened.
    private var clicks = MenuBarClicks()
    /// The click that closed the panel from outside. The action that same click triggers (the item's button, or a copy of
    /// it on another display's menu bar; a button that acts on mouse-up, as the settings window's "Change order…") must not open the panel again.
    var closingClick: MenuBarClicks.Click? { clicks.closing }
    /// The panel faded out on Esc while the key was still down: it keeps the keyboard, out of sight, until the key comes up,
    /// so the key's repeats never reach the window behind it (a terminal would type them).
    private var waitingForEscapeUp: Timer?
    /// A shorter height waits for the page's springs (`fit`); a newer change or a close forgets it.
    private var pendingShrink: UUID?

    public init(view: AccountsPanelView) {
        self.view = view
        view.onHeightChange = { [weak self] _ in self?.fit(animated: true) }
    }

    // MARK: opening and closing

    /// What a click on an opener does: closes the panel when it is open; otherwise opens it with `open`, unless this very
    /// click is the one that just closed it from outside (`MenuBarClicks.toggle`, shared with Zembil's own panel).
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

    /// The click that closed the panel is `event`, or `event` ends it (`MenuBarClicks.isClosingClick`).
    func isClosingClick(_ event: NSEvent?) -> Bool { clicks.isClosingClick(event) }

    /// Opens below a view of the menu bar (the item's button).
    public func open(below anchor: NSView, takesKey: Bool = true) {
        guard let window = anchor.window else { return }
        let rect = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        show(at: rect, screen: window.screen, takesKey: takesKey)
    }

    /// Opens below a rectangle on a screen (the island's line, the settings window's "Change order…", a copy of the item
    /// on another display, the middle of the menu bar).
    public func open(at rect: NSRect, screen: NSScreen?, takesKey: Bool = true) { show(at: rect, screen: screen, takesKey: takesKey) }

    private func show(at rect: NSRect, screen: NSScreen?, takesKey: Bool) {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        cancelEscapeWait()
        // An Esc that went down in an earlier opening and came up elsewhere is over.
        panel.forgetEscape()
        clicks.opened(during: currentEvent())
        note(.open, currentEvent(), open: isOpen, takesKey ? .opensWithKey : .opens)
        // The system's appearance, as menus take it; the menu bar's own follows the wallpaper and is only the item's.
        view.theme = Self.theme(for: NSApp.effectiveAppearance)
        // On the accounts, whichever page it closed on.
        view.resetPages()
        // Every card closed: the list at a glance (an open card is remembered only while the panel stays open).
        view.collapseCards()
        view.refresh(animated: false)
        let frame = Self.frame(below: rect, height: view.preferredHeight(), on: (screen ?? NSScreen.main)?.visibleFrame ?? rect)
        panel.setFrame(frame, display: false)
        view.frame = NSRect(origin: .zero, size: frame.size)
        isOpen = true
        view.startTicking()
        panel.ignoresMouseEvents = false
        panel.alphaValue = 0
        present(panel)
        if takesKey {
            // Key before the first frame is drawn (it fades in from nothing): a panel that is not key shows the inactive
            // look of a window, faded glass and a lighter shadow, until a control that takes the keyboard is clicked.
            // Where the keyboard goes back: the window that has it, or where the other menu bar panel (Zembil's own, on its
            // way out after this item's press) would have given it back.
            panel.rememberKey(from: keyWindow())
            takeKey(panel)
        }
        // No control has the focus until Tab: AppKit gives a window's first key view the focus when it first comes on
        // screen (here the active account's "In auto-switch" switch), and a stray Space after a peek at the panel would
        // turn that account out of auto-switch. Esc closes it all the same.
        panel.makeFirstResponder(nil)
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = reduced ? 0.12 : 0.18
            panel.animator().alphaValue = 1
        }
        if !reduced, let layer = view.layer {
            // A short drop from the item on a spring.
            let a = CASpringAnimation(keyPath: "transform.translation.y")
            a.fromValue = 8
            a.toValue = 0
            a.damping = 20
            a.stiffness = 320
            a.duration = a.settlingDuration
            layer.add(a, forKey: "drop")
        }
        watchOutside()
    }

    public func close(animated: Bool) {
        guard isOpen, let panel else { return }
        isOpen = false
        pendingShrink = nil
        menuBarWait.cancel()
        stopWatching()
        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.14
                panel.animator().alphaValue = 0
            }, completionHandler: { [weak self] in MainActor.assumeIsolated { self?.closed() } })
        } else {
            closed()
        }
    }

    private func closed() {
        // Opened again while it faded: it stays.
        guard !isOpen, let panel else { return }
        view.stopTicking()
        if isKey(panel), panel.escapeIsDown {
            // Out of sight and out of the pointer's way, but still holding the keyboard until Esc comes up.
            panel.alphaValue = 0
            panel.ignoresMouseEvents = true
            panel.onEscapeUp = { [weak self] in self?.finishClosing() }
            let t = Timer(timeInterval: 1.5, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.finishClosing() } }
            RunLoop.main.add(t, forMode: .common)
            waitingForEscapeUp = t
        } else {
            finishClosing()
        }
        onClose?()
    }

    private func finishClosing() {
        cancelEscapeWait()
        guard !isOpen, let panel else { return }
        // Whether Esc came up here or the wait ran out: the next close must not wait for a key-up that went elsewhere.
        panel.forgetEscape()
        // The keyboard goes back only if the panel still has it: a click in another app or window took it already.
        let hadKey = isKey(panel)
        panel.orderOut(nil)
        panel.alphaValue = 1
        panel.ignoresMouseEvents = false
        if let back = panel.keyReturnTarget(panelHasKey: hadKey) { giveKeyBack(back) }
        panel.keyReturnsTo = nil
    }

    private func cancelEscapeWait() {
        waitingForEscapeUp?.invalidate()
        waitingForEscapeUp = nil
        panel?.onEscapeUp = nil
    }

    /// The panel's frame: centred under the item, inside the screen's visible part, as tall as its content or the screen.
    public static func frame(below rect: NSRect, height: CGFloat, on visible: NSRect, width: CGFloat = AccountsPanelView.width) -> NSRect {
        let h = min(height, visible.height - 16)
        let x = min(max(visible.minX + 8, rect.midX - width / 2), visible.maxX - 8 - width)
        let top = min(rect.minY - 6, visible.maxY)
        return NSRect(x: x, y: top - h, width: width, height: h)
    }

    static func theme(for appearance: NSAppearance) -> AccountTheme {
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light
    }

    private func makePanel() -> HangingPanel {
        let p = HangingPanel(contentRect: NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 400),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        p.isFloatingPanel = true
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
        p.cornerRadius = PanelGlass.standardRadius
        p.onEscape = { [weak self] in self?.escape() }
        // ↑ and ↓ with no card in focus (the panel just opened): the first or the last card takes it.
        p.onArrow = { [weak self] step in self?.view.moveKeyFocus(by: step) ?? false }
        // Like a menu: when the keyboard goes elsewhere (another app comes forward, another window of Zembil is made key),
        // the panel goes.
        resignWatch = NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: p, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isOpen else { return }
                // The press that took the keyboard (on the item itself, its copy, another window), or only the time: the
                // action of a press on the menu bar that follows must not open the panel again (`MenuBarClicks`).
                let event = self.currentEvent()
                self.note(.resign, event, open: true, .lostKey)
                self.menuBarWait.cancel()
                self.clicks.closedByLosingKey(during: event, pointer: self.pointer())
                self.close(animated: true)
            }
        }
        return p
    }

    /// A press of Esc in the panel: on the history page it answers the foot's question or goes back to the accounts first
    /// (as the rules page did before it went to the settings window); on the accounts Esc closes.
    func escape() {
        guard !view.goBack() else { return }
        note(.esc, nil, open: isOpen, .escape)
        close(animated: true)
    }

    /// The panel follows the page's height, its top staying under the item. Taller at once, so what springs down has
    /// room; shorter only when the page's springs are at rest (a card that closes: what lies under it rises from its old
    /// place, which would be under the window's edge for a moment), at once when nothing moves (Reduce Motion).
    private func fit(animated: Bool) {
        guard isOpen, let panel else { return }
        pendingShrink = nil
        let top = panel.frame.maxY
        let visible = visibleFrame(panel) ?? panel.frame
        let h = min(view.preferredHeight(), visible.height - 16)
        guard abs(h - panel.frame.height) > 0.5 else { return }
        let wait = h < panel.frame.height ? view.secondsUntilStill : 0
        if animated, wait > 0 {
            let token = UUID()
            pendingShrink = token
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                guard let self, self.pendingShrink == token else { return }
                self.fit(animated: true)
            }
            return
        }
        panel.setFrame(NSRect(x: panel.frame.minX, y: top - h, width: panel.frame.width, height: h), display: true, animate: false)
    }

    /// A shorter height is waiting for the springs (tests).
    var isWaitingToShrink: Bool { pendingShrink != nil }

    /// A click in another app or anywhere in Zembil but the panel closes it. A click on what opened it closes it too; that
    /// click's own action then finds it closed by that click and leaves it so (`toggle`).
    private func watchOutside() {
        stopWatching()
        if watchesOtherApps, let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] event in
            nonisolated(unsafe) let event = event
            MainActor.assumeIsolated { self?.clickedElsewhere(event, inOtherApp: true) }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] event in
            // Local monitors run on the main thread.
            nonisolated(unsafe) let event = event
            MainActor.assumeIsolated { self?.clickedElsewhere(event, inOtherApp: false) }
            return event
        }) { monitors.append(local) }
    }

    /// A mouse button went down somewhere while the panel is open: in another app's window (`inOtherApp`: the global
    /// monitor; on macOS 27 a press on our own item comes this way first, in the menu bar host's window), or in a window of
    /// Zembil. On the panel's own item a global press is left to the item's local press and action; elsewhere on a menu
    /// bar it waits a moment for a local press (`MenuBarWait`); anywhere else but the panel it closes the panel and is
    /// remembered (`MenuBarClicks`).
    func clickedElsewhere(_ event: NSEvent, inOtherApp: Bool) {
        let source: MenuBarTrace.Source = inOtherApp ? .global : .local
        guard isOpen else { return note(source, event, open: false, .closedAlready) }
        guard !clicks.predatesOpening(event) else { return note(source, event, open: true, .openingClick) }
        // Where the pointer was as the press was seen: the safety net tells this click from the item's next one by it.
        let at = pointer()
        if inOtherApp {
            let item = ownItemFrame
            switch MenuBarClicks.place(of: MenuBarClicks.screenPoint(of: event), ownItem: item, strips: menuBarStrips(), ourBars: ourMenuBars()) {
            case .ownItem:
                return note(source, event, open: true, .ownItemGlobal, at: at, item: item)
            case .menuBar:
                note(source, event, open: true, .waits, at: at, item: item)
                menuBarWait.start(event) { [weak self] event in
                    guard let self, self.isOpen else { return }
                    self.note(.wait, event, open: true, .noLocalPress, at: at)
                    self.clicks.closed(by: event, local: false, pointer: at)
                    self.close(animated: true)
                }
                return
            case .elsewhere:
                note(source, event, open: true, .elsewhere, at: at, item: item)
            }
        } else {
            if menuBarWait.cancel() { note(source, event, open: true, .waitedFor, at: at) }
            if let panel, event.window === panel { return note(source, event, open: true, .inThePanel, at: at) }
            note(source, event, open: true, .elsewhere, at: at)
        }
        menuBarWait.cancel()
        clicks.closed(by: event, local: !inOtherApp, pointer: at)
        close(animated: true)
    }

    /// A decision in the trace, with where the pointer is (`at`: where it was when the press was seen).
    private func note(_ source: MenuBarTrace.Source, _ event: NSEvent?, open: Bool, _ decision: MenuBarTrace.Decision, at: NSPoint? = nil,
                      item: NSRect? = nil) {
        trace.note(.accounts, source, event, open: open, decision, at: at ?? pointer(), item: item)
    }

    /// The own item's button on the screen, while it shows.
    private var ownItemFrame: NSRect? {
        guard let button = ownButton, let window = button.window, window.isVisible else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    private func stopWatching() {
        for m in monitors { NSEvent.removeMonitor(m) }
        monitors = []
    }

    public var windowForTesting: NSPanel? { panel }
}

/// A borderless panel that may take the keyboard (for a choice's arrows) and closes on Esc. One Esc acts once per press: its
/// repeats do nothing (pack7 integration; on the panel's former rules page they used to go back and then close it too). Public since feat/v2-zembil-panel: Zembil's own menu bar panel (ZembilMenuKit) hangs in the same window.
@MainActor
public final class HangingPanel: NSPanel {
    public var onEscape: (() -> Void)?
    /// ↓ (+1) or ↑ (-1) that no control took (none has the focus); true when the panel used it (feat/v2-compact-cards).
    public var onArrow: ((Int) -> Bool)?
    /// Esc went down here and has not come up yet. Forgotten when the panel lets the keyboard go: Esc's key-up then goes
    /// to another window and would never clear it (`forgetEscape`).
    public private(set) var escapeIsDown = false
    /// Esc came up (the controller waits for it after a close by Esc).
    public var onEscapeUp: (() -> Void)?
    /// The event being handled; tests give their own (`NSApp.currentEvent` is nil there).
    public var handledEvent: () -> NSEvent? = { NSApp.currentEvent }
    /// Whether the panel may take the keyboard at all. Tests that hand it a click through `sendEvent` turn it off, so a
    /// click never makes a test's window key (it would take the owner's keyboard).
    public var mayBecomeKey = true
    /// The window the keyboard goes back to when the panel closes (`rememberKey(from:)`, `keyReturnTarget`).
    public weak var keyReturnsTo: NSWindow?

    /// The panel's rounded shape (both menu bar panels: `PanelGlass.standardRadius`, continuous). Everything the content
    /// view draws is clipped to it, so the window's pixels outside the rounded rectangle stay empty whatever a part draws
    /// there. The window server cuts the shadow and its rim from those pixels: anything in the corners turns them into a
    /// grey square frame around the round panel (the owner's picture, pack8; that the key look's glass draws past its own
    /// rounded edge is the likely cause, not captured: it needs the owner's keyboard). 0: no clip.
    public var cornerRadius: CGFloat = 0 { didSet { shapeContent() } }
    override public var contentView: NSView? { didSet { shapeContent() } }
    /// How often the shadow was asked to follow the content again (tests).
    public private(set) var shadowRefreshes = 0
    private var shadowRefreshQueued = false

    private func shapeContent() {
        guard let view = contentView else { return }
        view.wantsLayer = true
        guard let layer = view.layer else { return }
        layer.cornerRadius = cornerRadius
        layer.cornerCurve = .continuous
        layer.masksToBounds = cornerRadius > 0
        refreshShadow()
    }

    /// The window server keeps the shadow it cut until it is told the shape may have changed: once the content has drawn
    /// after the panel comes on screen or takes the keyboard, after its size changes, and after the fade-in. Coalesced
    /// to one per turn of the run loop.
    public func refreshShadow() {
        guard !shadowRefreshQueued else { return }
        shadowRefreshQueued = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.shadowRefreshQueued = false
            self.shadowRefreshes += 1
            self.invalidateShadow()
        }
    }

    // Every way the panels come on screen and change size: the accounts panel appears with `orderFrontRegardless`, Zembil's
    // with `makeKeyAndOrderFront` or `orderFrontRegardless`, both resize with `setFrame(_:display:animate:)` as their
    // content grows; AppKit does not route these through `order(_:relativeTo:)` or `setFrame(_:display:)` (fix/v2-menubar-
    // real-clicks' checker counted none), so each one asks for itself.

    override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
        super.order(place, relativeTo: otherWin)
        if place != .out { cameOnScreen() }
    }

    override public func orderFrontRegardless() {
        super.orderFrontRegardless()
        cameOnScreen()
    }

    override public func makeKeyAndOrderFront(_ sender: Any?) {
        super.makeKeyAndOrderFront(sender)
        cameOnScreen()
    }

    override public func setFrame(_ frameRect: NSRect, display flag: Bool) {
        let resized = frameRect.size != frame.size
        super.setFrame(frameRect, display: flag)
        if resized { refreshShadow() }
    }

    override public func setFrame(_ frameRect: NSRect, display displayFlag: Bool, animate animateFlag: Bool) {
        let resized = frameRect.size != frame.size
        super.setFrame(frameRect, display: displayFlag, animate: animateFlag)
        if resized { refreshShadow() }
    }

    /// On screen: the shadow now, and again after the fade-in (0.18 s) and the drop, when the glass has settled.
    private func cameOnScreen() {
        guard isVisible else { return }
        refreshShadow()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.isVisible else { return }
            self.refreshShadow()
        }
    }

    override public func becomeKey() {
        super.becomeKey()
        // The key look draws more (the glass's edge): the shadow is cut again from what it draws now.
        refreshShadow()
    }

    override public var canBecomeKey: Bool { mayBecomeKey }
    override public var canBecomeMain: Bool { false }
    /// Esc through a control's own key handling: a repeat of the key does nothing.
    override public func cancelOperation(_ sender: Any?) {
        guard handledEvent().map({ $0.type == .keyDown && $0.isARepeat }) != true else { return }
        onEscape?()
    }
    override public func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 53:
            if !event.isARepeat { onEscape?() }
        case 48:
            // Tab and Shift-Tab walk the controls, also when none has the focus yet (the panel just opened).
            if event.modifierFlags.contains(.shift) { selectPreviousKeyView(nil) } else { selectNextKeyView(nil) }
        case 125, 126:
            if onArrow?(event.keyCode == 125 ? 1 : -1) != true { super.keyDown(with: event) }
        default:
            super.keyDown(with: event)
        }
    }
    /// Whether Esc is down, whichever view handles it (a control sends it on as `cancelOperation`). Every event the panel
    /// gets comes through here: clicks, moves, scrolls, key presses.
    override public func sendEvent(_ event: NSEvent) {
        noteEscape(event)
        super.sendEvent(event)
    }
    public func noteEscape(_ event: NSEvent) {
        // The type first: `keyCode` exists only on key events, and AppKit raises an exception when it is asked of a
        // mouse, scroll or tracking event (the checker of fix/v2-accounts-menubar found every click lost so).
        guard event.type == .keyDown || event.type == .keyUp, event.keyCode == 53 else { return }
        escapeIsDown = event.type == .keyDown
        if event.type == .keyUp { onEscapeUp?() }
    }
    /// Esc's key-up will not come here (the keyboard went elsewhere, or the wait for it ran out).
    public func forgetEscape() { escapeIsDown = false }
    override public func resignKey() {
        super.resignKey()
        forgetEscape()
    }
}
