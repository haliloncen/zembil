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
        /// A mouse button went down: on a window of a regular app, or anywhere else (Zembil itself, the menu bar, the Dock).
        case pressed(onRegularApp: Bool)
        /// All buttons are up again.
        case released(overZembil: Bool)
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
    /// After a drop into the panel the app it came from may still come to the front.
    static let afterDrop: TimeInterval = 0.5
    /// The hotkey pressed this soon after the panel began to go meant the same: it does not bring it back.
    static let sameWish: TimeInterval = 0.3

    private enum Phase { case away, comingDown, out }
    /// `tookKeyboard`: the keyboard went while the button was down, or just before macOS told of the press.
    private struct Press: Equatable { var onRegularApp: Bool, at: TimeInterval, tookKeyboard: Bool }

    private var phase = Phase.away
    /// One of Zembil's windows has the keyboard, as far as it was told.
    public private(set) var hasKeyboard = false
    private var front = Front.helper
    /// The regular app that was in front last.
    private var under: pid_t?
    private var press: Press?
    /// When the person went to another app: clicked there, or it came to the front.
    private var wentAt: TimeInterval?
    private var isLooking = false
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
            // A click beside the panel while it came down counts. An app that came to the front meanwhile does not: it was on
            // its way before the hotkey, and the panel would come and go in one breath.
            if !hasKeyboard, press == nil, wentAt != nil { return leave(at: time) }
        case .willHide:
            // By this rule: `leave` has noted it.
            guard phase != .away else { break }
            self = FocusAway()
        case .keyboardTaken:
            hasKeyboard = true
            isLooking = false
            wentAt = nil
        case let .keyboardLost(closed):
            guard hasKeyboard else { break }
            hasKeyboard = false
            if !closed { press?.tookKeyboard = true }
            guard phase == .out, press == nil, time >= sparedUntil else { break }
            if let wentAt, time - wentAt < Self.together { return leave(at: time) }
            if !closed { return look(after: Self.settle) }
        case let .pressed(onRegularApp):
            press = Press(onRegularApp: onRegularApp, at: time, tookKeyboard: isLooking)
            isLooking = false
        case let .released(overZembil):
            guard let press else { break }
            self.press = nil
            if press.onRegularApp, overZembil {
                // Something was dragged into the panel. The keyboard stays where the drag left it.
                wentAt = nil
                sparedUntil = time + Self.afterDrop
                break
            }
            if press.onRegularApp { wentAt = time }
            guard phase == .out, !hasKeyboard else { break }
            if let wentAt, wentAt >= press.at { return leave(at: time) }
            if press.tookKeyboard { return look(after: Self.settle) }
        case let .activated(app):
            let before = front, home = under
            see(app)
            guard case let .regular(pid) = app, phase == .out, time >= sparedUntil else { break }
            // The prompt or the lock screen is over and the app from before is in front again: nobody went anywhere.
            if before == .helper, home == nil || pid == home { break }
            wentAt = time
            if !hasKeyboard, press == nil { return leave(at: time) }
        case let .looked(standing):
            guard isLooking else { break }
            isLooking = false
            guard phase == .out, !hasKeyboard, front != .helper else { break }
            switch standing {
            case .helper: break
            case .switching: return look(after: Self.again)
            case .nothing: return leave(at: time)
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

    private mutating func look(after delay: TimeInterval) -> Action {
        isLooking = true
        return .look(after: delay)
    }

    private mutating func leave(at time: TimeInterval) -> Action {
        self = FocusAway()
        leftAt = time
        return .hide
    }
}
