import AppKit

/// The click rules both menu bar panels share, the Claude accounts' (`AccountsPanelController`) and Zembil's own
/// (`ZembilMenuController`): they behave as a native menu bar extra (pack8 integration, one helper for the two lanes that
/// each wrote it). A click on the item opens the panel; the same click again closes it and it stays closed; a click
/// elsewhere, on the other panel's item included, or Esc closes it.
///
/// How a click on our own item really arrives (measured on the owner's Mac, macOS 27.3, fix/v2-menubar-real-clicks; the
/// menu bar is drawn by a process of the system's): TWICE. First the global monitor sees a mouse-down in a foreign window
/// (the menu bar host's) with a real event number at time T; 7–15 ms later the local monitor sees a mouse-down in our
/// NSStatusBarWindow with event number 0 at a time of its own; then the button's action runs with the local press as the
/// current event. (In the probe the panel lost the keyboard during that local press, but that came from the probe's own
/// close; whether the panel loses it on a press on the item without one is not known, and the rules hold either way.) A
/// click on the desktop: the panel loses the keyboard first (not a mouse event), then the global press. The rules before
/// took the global press as a click elsewhere, closed the panel and remembered it; the action's press was another event,
/// so the action opened the panel again: the item could never close its panel (the owner: "when I click again it does not
/// close"). So:
///
/// - A global press on the panel's own item (`place`, `.ownItem`: inside its button's frame) is left alone: the local press
///   and the action decide.
/// - A global press elsewhere on a menu bar (`.menuBar`: our item's copy on another display, the other panel's item,
///   another app's item, the few points just around our own button) waits `menuBarWait` for a local press in one of our
///   windows (`MenuBarWait`), which decides instead; none came: it closes the panel then.
/// - A global press anywhere else closes at once and is remembered (`closed(by:local:pointer:)`), and so is the keyboard
///   leaving the panel (`closedByLosingKey(during:pointer:)`), each with where the pointer was.
/// - The safety net, in whatever order the events come: an action whose event is a press in one of our menu bar windows
///   (or its mouse-up), less than `lateAction` after the panel closed from outside, at the same place, leaves it closed
///   (`toggle`), never asking the two events of one click for the same time or a non-zero event number. The same place:
///   the pointer was on the action's item when the panel closed, or within `sameClickReach` of where it is at the action
///   (one click cannot be both on the desktop or another item and on ours, the checker of fix/v2-menubar-real-clicks).
@MainActor
public struct MenuBarClicks: Equatable {
    /// A click, by its time, where it was on the screen, its event number (a click's mouse-down and mouse-up share it) and
    /// the window it went to.
    public struct Click: Equatable, Sendable {
        public var time: TimeInterval
        public var point: NSPoint
        public var number: Int
        public var window: Int
        /// It went to one of our own windows (a local monitor's press; the window number is one of ours).
        public var local: Bool
        /// Where it was is known (false: the keyboard left the panel without a mouse event to show for it).
        public var located: Bool
        /// Where the pointer was on the screen when the closing was seen (`NSEvent.mouseLocation`, also when the event has
        /// no place: the keyboard leaving first); nil: not known.
        public var pointer: NSPoint?

        public init(time: TimeInterval, point: NSPoint, number: Int = 0, window: Int = 0, local: Bool = false, located: Bool = true,
                    pointer: NSPoint? = nil) {
            self.time = time
            self.point = point
            self.number = number
            self.window = window
            self.local = local
            self.located = located
            self.pointer = pointer
        }

        /// A mouse event as a click. `eventNumber` only after the type is known: AppKit raises for it on other kinds of
        /// events.
        @MainActor
        public init(_ event: NSEvent, local: Bool? = nil, pointer: NSPoint? = nil) {
            self.init(time: event.timestamp, point: MenuBarClicks.screenPoint(of: event),
                      number: MenuBarClicks.isMouse(event) ? event.eventNumber : 0, window: event.windowNumber,
                      local: local ?? (event.window != nil), pointer: pointer)
        }
    }

    /// What the item's click does now.
    public enum Toggle: Equatable, Sendable {
        /// The panel is open: it closes.
        case close
        /// This click closed the panel a moment ago (a monitor saw its press first): it stays closed.
        case stayClosed
        /// It opens.
        case open
    }

    /// Where a press the global monitor saw happened (another process's window, screen coordinates).
    public enum Place: Equatable, Sendable {
        /// On the panel's own item: its local press and the button's action follow and decide.
        case ownItem
        /// Elsewhere on a menu bar: wait a moment for a local press in one of our windows.
        case menuBar
        /// Anywhere else: a click elsewhere.
        case elsewhere
    }

    /// The safety net's reach: the longest from the panel closing from outside to the action of a press on the menu bar
    /// that still counts as that same click (measured: 7–15 ms; room for a busy main thread).
    public static let lateAction: TimeInterval = 0.35
    /// How long a global press elsewhere on a menu bar waits for its local press (measured 7–15 ms).
    public static let menuBarWait: TimeInterval = 0.1
    /// Around the own item's button: a press this close may be the item's (the menu bar host's rectangle and ours may
    /// differ by a point) or a neighbouring app's item (tight spacing on a Mac with a camera housing): it waits for a local
    /// press like any press on a menu bar.
    public static let ownItemMargin: CGFloat = 4
    /// How far the pointer may be from where it was when the panel closed for the action to be the same click (a click
    /// holds still; the items next to ours are further).
    public static let sameClickReach: CGFloat = 12

    /// The press that closed the panel from outside, until the action it triggers has seen it or the panel opens again.
    public private(set) var closing: Click?
    /// When the panel opened: the monitors leave that click, and anything older, alone.
    public private(set) var openedAt: TimeInterval = 0
    /// Why the last `toggle` answered as it did, for the trace.
    public private(set) var lastReason = MenuBarTrace.Decision.toggleOpens

    public init() {}

    /// The panel opened, during `event` (the click that opened it; nil: by a script or a key, now).
    public mutating func opened(during event: NSEvent?) {
        closing = nil
        openedAt = event?.timestamp ?? ProcessInfo.processInfo.systemUptime
    }

    /// A monitor's press at the opening or before it is the opening click itself (or older), never a click elsewhere.
    public func predatesOpening(_ event: NSEvent) -> Bool { event.timestamp <= openedAt }

    /// The panel closed because of this press (nil: no event to remember, a script's "outside"). `local`: the press went
    /// to one of our windows (nil: an event with a window of ours is local). `pointer`: where the pointer was when the press
    /// was seen.
    public mutating func closed(by event: NSEvent?, local: Bool? = nil, pointer: NSPoint? = nil) {
        closing = event.map { Click($0, local: local, pointer: pointer) }
    }

    /// The panel closed because it lost the keyboard, during `event` (the current event then). A press is remembered as
    /// such; otherwise only the time and the pointer are known (a click on the desktop takes the keyboard before any monitor
    /// sees it).
    public mutating func closedByLosingKey(during event: NSEvent?, pointer: NSPoint? = nil) {
        if let event, Self.isPress(event) {
            closed(by: event, pointer: pointer)
        } else {
            closing = Click(time: event?.timestamp ?? ProcessInfo.processInfo.systemUptime, point: .zero, number: 0, window: 0, local: false,
                            located: false, pointer: pointer)
        }
    }

    /// What a click on an opener does: closes an open panel; otherwise opens it, unless this very click is the one that
    /// just closed it from outside, or the panel closed from outside just before this press on the menu bar, at the same
    /// place (`pointer`: where the pointer is now). The caller acts on the answer (no callbacks here: opening writes
    /// `opened(during:)`).
    public mutating func toggle(isOpen: Bool, event: NSEvent?, pointer: NSPoint? = nil) -> Toggle {
        if isOpen {
            lastReason = .toggleCloses
            return .close
        }
        if isClosingClick(event) {
            closing = nil
            lastReason = .sameClick
            return .stayClosed
        }
        if followsClosing(event, pointer: pointer) {
            closing = nil
            lastReason = .lateAction
            return .stayClosed
        }
        lastReason = .toggleOpens
        return .open
    }

    /// The click that closed the panel is `event`, or `event` ends it: the same mouse-down (seen by a monitor first, then
    /// by a button that acts on mouse-down), or its mouse-up (a button that acts then). The mouse-up is known by the
    /// click's event number in the same window, however long the press or small the drag (accfix's checker found a press
    /// of over 2 s on the agents dashboard's accounts button, gone since feat/acct-settings, reopening the panel); a menu item chosen by dragging from the island's line
    /// ends the same click in another window and opens it. Time and place remain for a mouse-up without that number.
    public func isClosingClick(_ event: NSEvent?) -> Bool {
        guard let c = closing, let event else { return false }
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return abs(event.timestamp - c.time) < 1e-6
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            if c.number != 0, event.eventNumber == c.number, event.windowNumber == c.window, event.timestamp >= c.time { return true }
            guard c.located else { return false }
            let p = Self.screenPoint(of: event)
            return event.timestamp >= c.time && event.timestamp - c.time < 2 && hypot(p.x - c.point.x, p.y - c.point.y) <= 8
        default:
            return false
        }
    }

    /// The safety net: `event` is a press (or a release) in one of our menu bar windows, less than `lateAction` after the
    /// panel closed from outside, at the same place (`samePlace`); then it is the same click as the one that closed it,
    /// whatever order its two events came in. A press in one of our windows that closed it is known exactly: only one in
    /// that same window counts.
    public func followsClosing(_ event: NSEvent?, pointer: NSPoint? = nil) -> Bool {
        guard let c = closing, let event, Self.isMouse(event), Self.isMenuBarWindow(event.window) else { return false }
        if c.local, c.window != event.windowNumber { return false }
        let gap = event.timestamp - c.time
        guard gap > -0.5 && gap < Self.lateAction else { return false }
        return Self.samePlace(closedAt: c.pointer, item: event.window?.frame, now: pointer)
    }

    /// Whether the pointer at a closing (`closedAt`) and the action of a press on a menu bar item (`item`: that item's
    /// window on the screen; `now`: the pointer at the action) are one click: the pointer was on that item (2 pt around
    /// it), or has hardly moved since. Either point unknown: no way to tell them apart, the same click as before
    /// (the panels always pass both; old callers and some tests none).
    public static func samePlace(closedAt: NSPoint?, item: NSRect?, now: NSPoint?) -> Bool {
        guard let spot = closedAt else { return true }
        if let item, item.width > 0, item.insetBy(dx: -2, dy: -2).contains(spot) { return true }
        guard let now else { return item == nil }
        return hypot(now.x - spot.x, now.y - spot.y) <= sameClickReach
    }

    /// Where a press the global monitor saw happened: on the panel's own item (`ownItem`: inside its button's frame on the
    /// screen), elsewhere on a menu bar (one of the screens' menu bar strips, one of our menu bar windows: the item's copy on
    /// another display; or within `ownItemMargin` around the own button, which may be a neighbour's item), or anywhere else.
    public static func place(of point: NSPoint, ownItem: NSRect?, strips: [NSRect], ourBars: [NSRect]) -> Place {
        if let item = ownItem, item.width > 0 {
            // Inclusive of the button's own edges.
            if item.insetBy(dx: -0.5, dy: -0.5).contains(point) { return .ownItem }
            if item.insetBy(dx: -ownItemMargin, dy: -ownItemMargin).contains(point) { return .menuBar }
        }
        // Inclusive of the screen's top edge.
        if (strips + ourBars).contains(where: { $0.insetBy(dx: -1, dy: -1).contains(point) }) { return .menuBar }
        return .elsewhere
    }

    /// One of our menu bar windows: an item's NSStatusBarWindow (or its copy on another display's menu bar). Known by its
    /// class, or as a window at the status bar's level that cannot take the keyboard (the terminal panel can).
    public static func isMenuBarWindow(_ window: NSWindow?) -> Bool {
        guard let window else { return false }
        return String(describing: type(of: window)) == "NSStatusBarWindow" || (window.level == .statusBar && !window.canBecomeKey)
    }

    /// Every screen's menu bar strip: the top of the screen, as tall as the menu bar there (taller on a screen with a
    /// camera housing; the bar's usual height when it is hidden).
    public static func systemMenuBarStrips() -> [NSRect] {
        NSScreen.screens.map { screen in
            let f = screen.frame
            let h = max(f.maxY - screen.visibleFrame.maxY, NSStatusBar.system.thickness, screen.safeAreaInsets.top, 24)
            return NSRect(x: f.minX, y: f.maxY - h, width: f.width, height: h)
        }
    }

    /// Our menu bar windows on the screen now.
    public static func ourMenuBarFrames() -> [NSRect] {
        NSApp?.windows.filter { $0.isVisible && isMenuBarWindow($0) }.map(\.frame) ?? []
    }

    static func isMouse(_ event: NSEvent) -> Bool {
        [.leftMouseDown, .rightMouseDown, .otherMouseDown, .leftMouseUp, .rightMouseUp, .otherMouseUp].contains(event.type)
    }

    static func isPress(_ event: NSEvent) -> Bool { [.leftMouseDown, .rightMouseDown, .otherMouseDown].contains(event.type) }

    /// Where a mouse event happened on the screen (events from other apps carry screen coordinates already).
    public static func screenPoint(of event: NSEvent) -> NSPoint {
        guard let window = event.window else { return event.locationInWindow }
        return window.convertPoint(toScreen: event.locationInWindow)
    }
}

/// A global press elsewhere on a menu bar, waiting `MenuBarClicks.menuBarWait` for the local press that may follow it
/// (our item's copy on another display, the other panel's item: the system hands those to us too). A local press in one of
/// our windows cancels it and decides instead; when none comes, `fire` closes the panel.
@MainActor
public final class MenuBarWait {
    /// Runs `work` after a delay; tests run it when they choose.
    public var schedule: (TimeInterval, @escaping @MainActor () -> Void) -> Void = { delay, work in
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { MainActor.assumeIsolated { work() } }
    }
    /// The press waiting.
    public private(set) var pending: NSEvent?
    private var generation = 0

    public init() {}

    /// Waits for a local press after `event`; `fire` gets the event if none came.
    public func start(_ event: NSEvent, fire: @escaping @MainActor (NSEvent) -> Void) {
        generation += 1
        let mine = generation
        pending = event
        schedule(MenuBarClicks.menuBarWait) { [weak self] in
            guard let self, self.generation == mine, let event = self.pending else { return }
            self.pending = nil
            fire(event)
        }
    }

    /// Stops waiting. Returns whether a press was waiting.
    @discardableResult
    public func cancel() -> Bool {
        generation += 1
        defer { pending = nil }
        return pending != nil
    }
}

extension HangingPanel {
    /// Remembers where the keyboard goes back when the panel closes: the window that has it now. When that is the other
    /// menu bar panel (its item was clicked while that one hung, and it is on its way out), this one takes over where that
    /// one would have given it back, so the keyboard ends where it was before either opened, never in a closed panel.
    public func rememberKey(from current: NSWindow?) {
        guard current !== self else { return }
        keyReturnsTo = (current as? HangingPanel).map { $0.keyReturnsTo } ?? current
    }

    /// The window the keyboard goes back to as the panel closes: only while the panel still has it (a click in another
    /// app or window took it already), and only to a window that can be seen and take it (a hidden terminal panel is
    /// never brought out). nil: the keyboard stays where it is.
    public func keyReturnTarget(panelHasKey: Bool) -> NSWindow? {
        guard panelHasKey, let back = keyReturnsTo, back !== self, back.isVisible, back.canBecomeKey else { return nil }
        return back
    }
}
