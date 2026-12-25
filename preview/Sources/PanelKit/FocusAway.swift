import Foundation

/// "Hide when you switch to another window" (docs/v2/body.md, "Leaving with the keyboard"): when the panel goes because the
/// keyboard went to another app, and when it comes back by itself. Only the decision: events in, an action out. What macOS
/// tells comes from `FocusWatch`.
///
/// The panel is non-activating, so the app in front stays the active one while the panel has the keyboard. Its loss is
/// therefore told in two ways: an app comes to the front (`activated`), or only the keyboard goes (`keyboardLost`: back to
/// the app that was in front all along, but just as well to Spotlight or a password prompt). A click tells which it was;
/// without one a look at the windows does.
public struct FocusAway: Equatable, Sendable {
    /// Whose an app in front is. `helper`: no regular app (an agent, a prompt, the lock screen).
    public enum Front: Equatable, Sendable { case zembil, regular(pid_t), helper }

    /// Whose window lies under the pointer. `helper`: a window of something that is no regular app. `other`: the menu bar, the
    /// Dock, a widget on the desktop, nothing at all.
    public enum Spot: Equatable, Sendable { case zembil, regularApp, helper, other }

    /// What stands over the other windows after the keyboard went and nobody clicked or came to the front.
    public enum Standing: Equatable, Sendable {
        /// Spotlight, a launcher, a password prompt, the emoji picker …: it has the keyboard for a moment.
        case helper
        /// ⌘-Tab's row or Mission Control: the person is still choosing.
        case switching
        case nothing
    }

    public enum Event: Equatable, Sendable {
        /// The panel starts to come down.
        case willShow(front: Front)
        /// It stands.
        case rests
        /// It starts to go, whoever sent it.
        case willHide
        /// One of Zembil's windows has the keyboard.
        case keyboardTaken
        /// None of them has it any more. `closed`: the window that had it is gone, so nobody took it away.
        case keyboardLost(closed: Bool)
        /// A mouse button went down.
        case pressed(on: Spot)
        /// All buttons are up again. `intoZembil`: after a drag that ended over one of its windows.
        case released(intoZembil: Bool)
        case activated(Front)
        /// The answer to `Action.look`.
        case looked(Standing)
        /// The panel has just gone by this rule while the settings window was open, or not.
        case left(settingsOpen: Bool)
        /// The settings window got the keyboard.
        case settingsTaken
        case settingsClosed
    }

    public enum Action: Equatable, Sendable {
        case nothing
        case hide
        /// Look at the windows after this many seconds, then say `looked`.
        case look(after: TimeInterval)
        /// Show the panel without giving it the keyboard.
        case comeBack
    }

    /// A click or an app coming to the front belongs to a loss of the keyboard this close to it. macOS tells them in either
    /// order.
    static let together: TimeInterval = 1
    /// The windows are looked at this long after the keyboard went: a click that took it, or the app that did, has been told
    /// by then, and a prompt is on the screen.
    static let settle: TimeInterval = 0.15
    /// Between two looks while somebody is still choosing.
    static let again: TimeInterval = 0.25
    /// Nobody holds ⌘-Tab this long; a stack of the Dock or Mission Control may be open for a while. After it the Dock is taken
    /// to be there for good, shown after the panel was.
    static let choosing: TimeInterval = 20
    /// After a drop into the panel the app it came from may still come to the front.
    static let afterDrop: TimeInterval = 0.5
    /// The hotkey pressed this soon after the panel began to go meant the same: it does not bring it back.
    static let sameWish: TimeInterval = 0.3

    private enum Phase { case away, comingDown, out }
    /// `tookKeyboard`: the keyboard went while the button was down, or just before macOS told of the press.
    private struct Press: Equatable { var on: Spot, at: TimeInterval, tookKeyboard: Bool }

    private var phase = Phase.away
    /// One of Zembil's windows has the keyboard, as far as it was told.
    public private(set) var hasKeyboard = false
    private var front = Front.helper
    /// The regular app that was in front last.
    private var under: pid_t?
    private var press: Press?
    /// When the person went to another app: clicked there, or it came to the front.
    private var wentAt: TimeInterval?
    /// When a click in a helper's window was over.
    private var helpedAt: TimeInterval?
    /// The keyboard went and nothing has told where to: the windows are looked at since then, or will be once the panel stands.
    private var askedAt: TimeInterval?
    private var sparedUntil: TimeInterval = -.infinity
    private var leftAt: TimeInterval = -.infinity
    /// The panel went by this rule while the settings window was open: it comes back with that window.
    public private(set) var comesBack = false

    public init() {}

    /// The panel is out, or on its way in.
    public var isOut: Bool { phase != .away }
    /// A button is down and what it does is not known yet.
    public var isPressed: Bool { press != nil }

    /// The hotkey, the menu or the island asked to toggle a panel that has only just begun to go.
    public func swallowsToggle(at time: TimeInterval) -> Bool { phase == .away && time - leftAt < Self.sameWish }

    public mutating func handle(_ event: Event, at time: TimeInterval) -> Action {
        switch event {
        case let .willShow(front):
            let pid = under
            self = FocusAway()
            phase = .comingDown
            under = pid
            see(front)
        case .rests:
            guard phase == .comingDown else { break }
            phase = .out
            // A click beside the panel while it came down counts. An app that came to the front meanwhile does not by itself: it
            // was on its way before the hotkey.
            guard !hasKeyboard, press == nil else { break }
            if wentAt != nil { return leave(at: time) }
            // But the keyboard was here and is still gone: that is not the show's own to and fro.
            if askedAt != nil { return ask(at: time) }
        case .willHide:
            // By this rule: `leave` has noted it.
            guard phase != .away else { break }
            self = FocusAway()
        case .keyboardTaken:
            hasKeyboard = true
            askedAt = nil
            wentAt = nil
            helpedAt = nil
        case let .keyboardLost(closed):
            guard hasKeyboard else { break }
            hasKeyboard = false
            if !closed { press?.tookKeyboard = true }
            guard press == nil, time >= sparedUntil else { break }
            if phase == .out, let wentAt, time - wentAt < Self.together { return leave(at: time) }
            if let helpedAt, time - helpedAt < Self.together { break }
            if !closed { return ask(at: time) }
        case let .pressed(spot):
            press = Press(on: spot, at: time, tookKeyboard: askedAt != nil)
            // Whatever the keyboard does next belongs to this press.
            askedAt = nil
            wentAt = nil
            helpedAt = nil
        case let .released(intoZembil):
            guard let press else { break }
            self.press = nil
            if press.on != .zembil, intoZembil {
                // Something was dragged into the panel: from Finder, a stack of the Dock, a helper's shelf. The keyboard stays
                // where the drag left it.
                wentAt = nil
                sparedUntil = time + Self.afterDrop
                break
            }
            if press.on == .regularApp { wentAt = time }
            if press.on == .helper { helpedAt = time }
            guard !hasKeyboard else { break }
            if phase == .out, wentAt != nil { return leave(at: time) }
            // A helper that was clicked has it: a banner's reply field, the character viewer, a launcher. No look: its window
            // may have been there all along.
            if press.tookKeyboard, press.on != .helper { return ask(at: time) }
        case let .activated(app):
            let before = front, home = under
            see(app)
            guard case let .regular(pid) = app, phase == .out, time >= sparedUntil else { break }
            // The prompt or the lock screen is over and the app from before is in front again: nobody went anywhere.
            if before == .helper, home == nil || pid == home { break }
            wentAt = time
            if !hasKeyboard, press == nil { return leave(at: time) }
        case let .looked(standing):
            guard phase == .out, let since = askedAt else { break }
            askedAt = nil
            guard !hasKeyboard, front != .helper else { break }
            switch standing {
            case .helper: break
            case .switching where time - since < Self.choosing:
                askedAt = since
                return .look(after: Self.again)
            case .switching, .nothing: return leave(at: time)
            }
        case let .left(settingsOpen):
            comesBack = phase == .away && settingsOpen
        case .settingsTaken:
            guard comesBack else { break }
            comesBack = false
            return .comeBack
        case .settingsClosed:
            comesBack = false
        }
        return .nothing
    }

    private mutating func see(_ app: Front) {
        front = app
        if case let .regular(pid) = app { under = pid }
    }

    /// While the panel comes down nothing is decided: `rests` asks then.
    private mutating func ask(at time: TimeInterval) -> Action {
        askedAt = time
        return phase == .out ? .look(after: Self.settle) : .nothing
    }

    private mutating func leave(at time: TimeInterval) -> Action {
        self = FocusAway()
        leftAt = time
        return .hide
    }
}
