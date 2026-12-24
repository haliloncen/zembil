import AccountKit
import Foundation
import LocaleKit

/// Every word the accounts views show, English source with translations in `Resources/Localizable.xcstrings`.
/// Numbers, percentages, times and durations go through Foundation's formatters with the current locale.
public enum AccountStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // MARK: section

    public static var title: String { String(localized: "Claude accounts", bundle: bundle, comment: "Title of the accounts section (the settings window's Claude accounts) and of the menu item") }
    public static func accountCount(_ n: Int) -> String {
        String(localized: "\(n) accounts", bundle: bundle, comment: "How many Claude accounts are saved; plural")
    }
    public static var autoSwitch: String { String(localized: "Auto-switch", bundle: bundle, comment: "Switch: change accounts on its own before a usage limit") }
    public static func autoSwitchDetail(_ fiveHour: String, _ weekly: String) -> String {
        String(localized: "Switches at \(fiveHour) of the 5-hour or \(weekly) of the weekly limit", bundle: bundle,
               comment: "Under the auto-switch toggle; the two values are percentages such as 90 %")
    }
    public static var addCurrent: String { String(localized: "Save current login", bundle: bundle, comment: "Button: keep the login Claude Code uses now as an account") }
    public static var signInAnother: String { String(localized: "Sign in another account", bundle: bundle, comment: "Button: open a tab that signs in to one more Claude account") }
    public static var signingIn: String { String(localized: "Finish signing in in the new tab", bundle: bundle, comment: "While a sign-in runs in a terminal tab") }

    // MARK: card

    public static var fiveHours: String { String(localized: "5 hours", bundle: bundle, comment: "Label of the 5-hour usage window") }
    public static var week: String { String(localized: "Week", bundle: bundle, comment: "Label of the weekly usage window") }
    public static var active: String { String(localized: "Active", bundle: bundle, comment: "Mark on the account Claude Code uses now") }
    public static var switchTo: String { String(localized: "Switch", bundle: bundle, comment: "Button on an account card: make Claude Code use this account") }
    public static var switching: String { String(localized: "Switching…", bundle: bundle, comment: "Button while the switch runs") }
    public static var inAutoSwitch: String { String(localized: "In auto-switch", bundle: bundle, comment: "Small toggle on a card: auto-switch may use this account") }
    public static var signInAgain: String { String(localized: "Sign in again", bundle: bundle, comment: "Button on a card whose login is over") }
    public static var remove: String { String(localized: "Remove", bundle: bundle, comment: "Confirm removing an account") }
    public static var keep: String { String(localized: "Keep", bundle: bundle, comment: "Do not remove the account") }
    public static func removeQuestion(_ name: String) -> String {
        String(localized: "Remove \(name)? Its keychain copy goes too.", bundle: bundle, comment: "Inline confirmation on a card")
    }
    public static var rename: String { String(localized: "Rename", bundle: bundle, comment: "Context menu of a card") }
    public static var removeAccount: String { String(localized: "Remove Account", bundle: bundle, comment: "Context menu of a card") }
    public static var usageUnknown: String { String(localized: "No reading yet", bundle: bundle, comment: "Instead of a percentage when usage has not been read") }
    public static func resets(_ when: String) -> String {
        String(localized: "resets \(when)", bundle: bundle, comment: "After the window label; the value is a time such as 14:30 or Fri 08:00")
    }
    public static func backIn(_ duration: String) -> String {
        String(localized: "back in \(duration)", bundle: bundle, comment: "On an account at its limit; the value is a duration such as 2 h 10 min")
    }
    public static func updatedAgo(_ duration: String) -> String {
        String(localized: "read \(duration) ago", bundle: bundle, comment: "When the usage reading is old; the value is a duration")
    }

    // MARK: the end of a login

    /// How long a card's account can go on without signing in again. The words are true for a login whose time was up and for
    /// one the server refused sooner.
    public static func loginLeft(_ time: String) -> String {
        String(localized: "Login: \(time) left", bundle: bundle,
               comment: "On every account card, always in sight: how long this account's sign-in lasts still, after which it must sign in again. The value is one unit in words: 24 days, 5 hours, 40 minutes. Short; also the title of a notice")
    }
    public static var loginEnded: String {
        String(localized: "Login ended", bundle: bundle,
               comment: "On an account card: the sign-in is over (its 30 days were up, or the server refused it sooner); the button beside it says Sign in again. Short")
    }
    public static var loginEndUnknown: String {
        String(localized: "Login end not known", bundle: bundle, comment: "Quiet line on an account card: this sign-in does not say when it ends. Short")
    }
    public static func loginEndsBy(_ date: String) -> String {
        String(localized: "Login ends by \(date)", bundle: bundle,
               comment: "In an open account card and in the tooltip of Login: 24 days left: the latest moment this sign-in ends; the value is a date with the time of day, such as 27 Dec, 11:41")
    }
    public static var loginMayEndSooner: String {
        String(localized: "Claude may end it a few days sooner.", bundle: bundle, comment: "Tooltip, second line, after Login ends by a date: the server may end the sign-in (it) earlier")
    }
    public static func loginEndedAt(_ date: String) -> String {
        String(localized: "Login ended on \(date)", bundle: bundle,
               comment: "In an open account card and in the tooltip of Login ended: when the sign-in ended; the value is a date with the time of day")
    }
    public static var loginNotAccepted: String {
        String(localized: "Claude no longer accepts this login.", bundle: bundle, comment: "Under Login ended on an account card: the server refused the sign-in before its date, or its date was not known")
    }
    public static var signInToUse: String {
        String(localized: "Sign in again to use this account.", bundle: bundle, comment: "Tooltip, second line, of a sign-in that is over")
    }
    public static var loginEndUnknownDetail: String {
        String(localized: "This login does not say when it ends. The date shows after the next sign-in.", bundle: bundle, comment: "Tooltip of Login end not known")
    }
    public static var renewSignIn: String {
        String(localized: "Renew sign-in…", bundle: bundle,
               comment: "Button on an account card whose sign-in ends within three days, and in every card's context menu: opens a tab that signs in to this account again, so that it goes on for another 30 days. Short")
    }

    // MARK: banners

    public static var swapToolTitle: String { String(localized: "claude-swap is managing accounts", bundle: bundle, comment: "Banner when the claude-swap tool runs") }
    public static var swapToolDetail: String {
        String(localized: "Zembil does not switch while it runs. Quit claude-swap to let Zembil switch.", bundle: bundle, comment: "Banner detail when claude-swap runs")
    }
    public static func unsaved(_ email: String) -> String {
        String(localized: "Claude Code is signed in as \(email), which is not saved here.", bundle: bundle, comment: "Banner: the live login is not among the saved accounts")
    }
    public static var save: String { String(localized: "Save", bundle: bundle, comment: "Button: save the live login as an account") }
    public static var offTitle: String { String(localized: "Account switching is off", bundle: bundle, comment: "The accounts feature has not been turned on") }
    public static var offDetail: String { String(localized: "Turn it on in Settings to keep several Claude accounts and switch between them.", bundle: bundle, comment: "Under the off title") }
    public static var openSettings: String { String(localized: "Settings", bundle: bundle, comment: "Button that opens Zembil's settings") }
    public static var emptyTitle: String { String(localized: "No accounts yet", bundle: bundle, comment: "When no account is saved") }
    public static var emptyDetail: String {
        String(localized: "Save the login Claude Code uses now, then sign in to the next account.", bundle: bundle, comment: "When no account is saved")
    }
    public static var allExhaustedNoTime: String {
        String(localized: "Every account is at its limit.", bundle: bundle, comment: "Auto-switch has nowhere to go and no reset time is known")
    }
    public static func allExhausted(_ duration: String) -> String {
        String(localized: "Every account is at its limit. The first is back in \(duration).", bundle: bundle, comment: "Auto-switch has nowhere to go")
    }

    // MARK: notices

    public static func switched(_ name: String) -> String { String(localized: "Switched to \(name)", bundle: bundle, comment: "Notice after a switch") }
    public static func autoSwitched(_ from: String, _ to: String) -> String {
        String(localized: "\(from) reached its limit; switched to \(to)", bundle: bundle, comment: "Notice after an automatic switch")
    }
    public static func leftEnded(_ from: String, _ to: String) -> String {
        String(localized: "The login of \(from) ended; switched to \(to)", bundle: bundle,
               comment: "Notice after an automatic switch: the sign-in of the account in use was over (its time was up, or the server refused it)")
    }
    public static var noneUsable: String {
        String(localized: "No other account could be used", bundle: bundle, comment: "Notice: auto-switch tried every other account and none worked; may be followed by · and the accounts that have to sign in again")
    }
    public static var busy: String { String(localized: "Claude Code is renewing its login. Try again in a moment.", bundle: bundle, comment: "A switch could not take Claude Code's lock") }
    public static var nothingChanged: String { String(localized: "Could not switch; nothing was changed.", bundle: bundle, comment: "A switch failed and was rolled back") }
    public static var rollbackFailed: String {
        String(localized: "Could not switch or restore the login. Run /login in Claude Code.", bundle: bundle, comment: "A switch failed and the rollback failed too")
    }
    public static var keychainLocked: String { String(localized: "The keychain is locked or refused access.", bundle: bundle, comment: "A keychain error") }
    public static func saved(_ name: String) -> String { String(localized: "Saved \(name)", bundle: bundle, comment: "Notice after saving a login") }
    public static func refreshed(_ name: String) -> String { String(localized: "Updated the login of \(name)", bundle: bundle, comment: "Notice after saving a login that was already saved") }
    public static var rescued: String {
        String(localized: "The login Claude Code had belonged to no saved account; a copy is kept in the keychain.", bundle: bundle, comment: "Notice after a switch")
    }
    public static var notSignedIn: String { String(localized: "Claude Code is not signed in.", bundle: bundle, comment: "Notice") }
    public static var apiKey: String { String(localized: "Claude Code uses an API key; only Claude logins can be switched.", bundle: bundle, comment: "Notice") }
    public static var signInFailed: String { String(localized: "The sign-in did not finish.", bundle: bundle, comment: "Notice") }
    public static var unsupportedStorage: String {
        String(localized: "Claude Code keeps this login in a newer form that Zembil cannot switch yet. Nothing was changed.", bundle: bundle,
               comment: "Notice: the login is sealed or split by a newer Claude Code")
    }
    public static var loginEndedNobodyElse: String {
        String(localized: "Login ended; no other account can take over", bundle: bundle,
               comment: "Notice about the account named beside it, the one in use: its sign-in is over and auto-switch found no other account. 48 characters at most")
    }
    public static func signedInAs(_ name: String, insteadOf other: String) -> String {
        String(localized: "Signed in as \(name), not \(other)", bundle: bundle,
               comment: "Notice: the person pressed Sign in again on the second account's card but signed in as the first one; followed by · and what was saved. Both values are account names")
    }
    public static func needsSignInNotice(_ name: String) -> String { String(localized: "\(name) has to sign in again", bundle: bundle, comment: "Notice") }

    // MARK: plans

    public static func plan(_ plan: Plan) -> String {
        if let name = plan.serverName { return name }
        return switch plan.kind {
        case .free: String(localized: "Free", bundle: bundle, comment: "Claude plan")
        // l10n-scan: off (Anthropic's plan names stay as they are)
        case .pro: "Pro"
        case .max5x: "Max 5×"
        case .max20x: "Max 20×"
        case .team: "Team"
        case .enterprise: "Enterprise"
        // l10n-scan: on
        case .other: String(localized: "Other plan", bundle: bundle, comment: "Claude plan that Zembil does not know")
        }
    }

    // MARK: island and menu

    public static func islandLine(_ name: String, _ percent: String) -> String {
        String(localized: "\(name) · 5 h \(percent)", bundle: bundle, comment: "Island hover list: active account and its 5-hour usage")
    }
    public static func menuUsage(_ fiveHour: String, _ weekly: String) -> String {
        String(localized: "5 h \(fiveHour) · week \(weekly)", bundle: bundle, comment: "Second line of an account in the menu")
    }
    public static var showInPanel: String { String(localized: "Show accounts", bundle: bundle, comment: "Menu item: open the settings window at Claude accounts, where the account cards are") }

    // MARK: settings (the app's settings place the toggle)

    public static var settingsTitle: String { String(localized: "Claude accounts", bundle: bundle, comment: "Settings toggle title") }
    public static var settingsDetail: String {
        String(localized: "Keep several Claude Code logins and switch between them, by hand or before a limit.", bundle: bundle, comment: "Settings toggle detail")
    }
    /// The switch in the settings window's Claude accounts section, whose own name stands above it (feat/v2-sw-sections-b):
    /// the section's name again as the switch's label said nothing.
    public static var switchingTitle: String {
        String(localized: "Account switching", bundle: bundle,
               comment: "Settings switch title in the settings window's Claude accounts section: keep several logins and switch between them (the section's own name is above it)")
    }

    // MARK: menu bar item (accounts2)

    public static var menuBarTitle: String { String(localized: "Show in menu bar", bundle: bundle, comment: "Settings switch: the accounts get their own menu bar item") }
    public static var menuBarShows: String { String(localized: "Menu bar shows", bundle: bundle, comment: "Caption over the choice of what the accounts' menu bar item shows") }
    public static var displayIcon: String { String(localized: "Icon", bundle: bundle, comment: "Menu bar item choice: the glyph only. Keep short.") }
    public static var displayFiveHour: String { String(localized: "5 h", bundle: bundle, comment: "Menu bar item choice: the glyph and the 5-hour percentage. Keep very short.") }
    public static var displayBoth: String { String(localized: "5 h + week", bundle: bundle, comment: "Menu bar item choice: the glyph, the 5-hour and the weekly percentage. Keep short.") }
    public static var displayBars: String { String(localized: "Bars", bundle: bundle, comment: "Menu bar item choice: the glyph and two tiny usage bars. Keep short.") }
    public static func itemLabel(_ name: String, _ fiveHour: String, _ weekly: String) -> String {
        String(localized: "Claude accounts: \(name), 5 hours \(fiveHour), week \(weekly)", bundle: bundle,
               comment: "VoiceOver label of the menu bar item: the active account's name and its two usage percentages")
    }
    public static var itemLabelNoAccount: String {
        String(localized: "Claude accounts: no saved account is active", bundle: bundle, comment: "VoiceOver label of the menu bar item when no saved account is active")
    }

    // MARK: rules (accounts2)

    public static var rules: String { String(localized: "Rules", bundle: bundle, comment: "Disclosure in the accounts panel that shows the auto-switch rules") }
    public static var more: String { String(localized: "More", bundle: bundle, comment: "Disclosure for the less used auto-switch rules") }
    public static var fiveHourLineTitle: String { String(localized: "5-hour line", bundle: bundle, comment: "Auto-switch rule: the 5-hour usage at which an account is left") }
    public static var fiveHourLineDetail: String {
        String(localized: "Leaves an account when its 5-hour usage reaches this.", bundle: bundle, comment: "One plain sentence under the 5-hour line slider")
    }
    public static var weeklyLineTitle: String { String(localized: "Weekly line", bundle: bundle, comment: "Auto-switch rule: the weekly usage at which an account is left") }
    public static var weeklyLineDetail: String {
        String(localized: "Leaves an account when its weekly usage reaches this.", bundle: bundle, comment: "One plain sentence under the weekly line slider")
    }
    public static var strategyTitle: String { String(localized: "Next account", bundle: bundle, comment: "Auto-switch rule: how the next account is chosen (by priority or by room)") }
    public static var byPriority: String { String(localized: "By priority", bundle: bundle, comment: "Auto-switch strategy: the highest account in the list that has room. Keep short.") }
    public static var mostRoom: String { String(localized: "Most room", bundle: bundle, comment: "Auto-switch strategy: the account with the most room left. Keep short.") }
    public static var byPriorityDetail: String {
        String(localized: "Uses the highest account in the list that has room.", bundle: bundle, comment: "One plain sentence under the strategy choice, By priority")
    }
    public static var mostRoomDetail: String {
        String(localized: "Uses the account with the most room left.", bundle: bundle, comment: "One plain sentence under the strategy choice, Most room")
    }
    public static var returnTitle: String { String(localized: "Go back to priority", bundle: bundle, comment: "Auto-switch rule switch: return to a higher account once it has room again") }
    public static var returnDetail: String {
        String(localized: "When a higher account resets and has room again, goes back to it.", bundle: bundle, comment: "One plain sentence under the Go back to priority switch")
    }
    public static var gainTitle: String { String(localized: "Minimum gain", bundle: bundle, comment: "Auto-switch rule: how many points more room the next account needs") }
    public static var gainDetail: String {
        String(localized: "The next account needs at least this many points more room.", bundle: bundle, comment: "One plain sentence under the minimum gain slider")
    }
    public static var pauseTitle: String { String(localized: "Pause between switches", bundle: bundle, comment: "Auto-switch rule: the least time between two automatic switches") }
    public static var pauseDetail: String {
        String(localized: "At least this long between two automatic switches, unless an account is at its limit.", bundle: bundle,
               comment: "One plain sentence under the pause slider")
    }
    public static var staleTitle: String { String(localized: "Readings count for", bundle: bundle, comment: "Auto-switch rule: how long a usage reading is trusted; the value is a duration") }
    public static var staleDetail: String {
        String(localized: "An older reading counts as unknown until the account is read again. Shorter times read more often.", bundle: bundle,
               comment: "Two plain sentences under the reading age slider; the second says a shorter time makes Zembil ask for usage more often")
    }
    public static func points(_ n: Int) -> String {
        String(localized: "\(n) points", bundle: bundle, comment: "Value of the minimum gain slider: percentage points; plural")
    }
    public static var noPause: String { String(localized: "None", bundle: bundle, comment: "Value of the pause slider at zero. Keep short.") }
    public static var goesBack: String { String(localized: "goes back", bundle: bundle, comment: "Part of the one-line rules summary: Go back to priority is on. Keep short.") }

    // MARK: forecast (accounts2)

    public static func wouldMove(_ name: String, _ percent: String, weekly: Bool) -> String {
        weekly ? String(localized: "Would move to \(name) at \(percent) of the week", bundle: bundle,
                        comment: "Auto-switch prediction: at this weekly percentage it would switch to the named account")
            : String(localized: "Would move to \(name) at \(percent) of 5 h", bundle: bundle,
                     comment: "Auto-switch prediction: at this 5-hour percentage it would switch to the named account")
    }
    public static func wouldStay(_ percent: String, weekly: Bool) -> String {
        weekly ? String(localized: "At \(percent) of the week no other account would have room", bundle: bundle,
                        comment: "Auto-switch prediction: nowhere to go when the weekly line is reached")
            : String(localized: "At \(percent) of 5 h no other account would have room", bundle: bundle,
                     comment: "Auto-switch prediction: nowhere to go when the 5-hour line is reached")
    }
    public static func movingTo(_ name: String) -> String { String(localized: "Moving to \(name)", bundle: bundle, comment: "Auto-switch prediction: it switches now") }
    public static func goingBack(_ name: String) -> String { String(localized: "Going back to \(name)", bundle: bundle, comment: "Auto-switch prediction: it returns to a higher account now") }
    public static func pausedUntil(_ time: String) -> String {
        String(localized: "Paused until \(time) after the last switch", bundle: bundle, comment: "Auto-switch prediction: the pause between switches holds it; the value is a time")
    }
    public static var noOtherAccount: String {
        String(localized: "No other account is signed in and in auto-switch", bundle: bundle,
               comment: "Auto-switch prediction: there is no other account it may use at all (none saved, signed out, or Use in auto-switch is off)")
    }
    public static var noRoom: String { String(localized: "No other account has room now", bundle: bundle, comment: "Auto-switch prediction: the active account is over its line and nobody has room") }
    public static var waitingForReading: String {
        String(localized: "Waiting for a fresh reading of the active account", bundle: bundle, comment: "Auto-switch prediction: the active account's reading is too old")
    }
    public static var noActiveAccount: String {
        String(localized: "Claude Code is not using a saved account", bundle: bundle, comment: "Auto-switch prediction and panel: the live login is not one of the saved accounts")
    }
    public static var autoSwitchOff: String { String(localized: "Auto-switch is off", bundle: bundle, comment: "Auto-switch prediction when it is turned off") }

    // MARK: panel (accounts2)

    public static var priority: String { String(localized: "Priority", bundle: bundle, comment: "Caption over the accounts in priority order in the accounts panel") }
    public static var dragHint: String { String(localized: "Drag to change the order", bundle: bundle, comment: "Quiet hint beside the Priority caption") }
    public static func priorityNumber(_ n: Int) -> String {
        String(localized: "Priority \(n)", bundle: bundle, comment: "VoiceOver: an account's place in the priority order")
    }
    public static var rulesAndOrder: String {
        String(localized: "Rules and order", bundle: bundle,
               comment: "Menu item (with …) and button: opens the accounts panel with the priority order and the auto-switch rules")
    }
    /// The settings window's way to the priority order (feat/acct-settings): the cards stand there, the order is dragged in
    /// the accounts panel this button opens.
    public static var changeOrder: String {
        String(localized: "Change order…", bundle: bundle,
               comment: "Button under the account cards in the settings window: opens the accounts panel, where the priority order is changed by dragging")
    }
    public static var moveUp: String { String(localized: "Move up", bundle: bundle, comment: "VoiceOver action on an account card: one place higher in priority") }
    public static var moveDown: String { String(localized: "Move down", bundle: bundle, comment: "VoiceOver action on an account card: one place lower in priority") }
    public static var useInAutoSwitch: String { String(localized: "Use in auto-switch", bundle: bundle, comment: "Small switch on an account card in the panel: auto-switch may move to this account") }
    public static var refresh: String { String(localized: "Refresh", bundle: bundle, comment: "Button: read the accounts' usage now") }
    public static var reading: String { String(localized: "Reading…", bundle: bundle, comment: "While the usage is being read after Refresh") }
    public static func nextRead(_ time: String) -> String {
        String(localized: "Next read \(time)", bundle: bundle, comment: "Instead of Refresh while the rate budget does not allow a read yet; the value is a time such as 11:43")
    }
    public static func resetsIn(_ duration: String) -> String {
        String(localized: "resets in \(duration)", bundle: bundle, comment: "Under a usage bar: the window resets after this duration, such as 2 h 10 min")
    }
    public static var stateStandby: String { String(localized: "Standby", bundle: bundle, comment: "State chip: a saved account that is not the active one. Keep short.") }
    public static var stateNearLimit: String { String(localized: "Near limit", bundle: bundle, comment: "State chip: usage is within 15 points of the switch line. Keep short.") }
    public static var stateAtLimit: String { String(localized: "At limit", bundle: bundle, comment: "State chip: a usage window is at 100 %. Keep short.") }
    public static var stateNeedsSignIn: String { String(localized: "Needs sign-in", bundle: bundle, comment: "State chip: the sign-in is over. Keep short.") }
    public static var errorRateLimited: String { String(localized: "Rate limited", bundle: bundle, comment: "State chip: the usage server asked to wait. Keep short.") }
    public static var errorOffline: String { String(localized: "Offline", bundle: bundle, comment: "State chip: the usage could not be read over the network. Keep short.") }
    public static var errorServer: String { String(localized: "Server error", bundle: bundle, comment: "State chip: the usage server failed. Keep short.") }
    public static var errorPaused: String { String(localized: "Reading paused", bundle: bundle, comment: "State chip: the usage of the account in use cannot be read until Claude Code runs again and renews its short-lived token; the sign-in itself is fine. Keep short.") }
    public static var errorKeychain: String { String(localized: "Keychain locked", bundle: bundle, comment: "State chip: the keychain refused. Keep short.") }
    public static var errorAnswer: String { String(localized: "Unreadable answer", bundle: bundle, comment: "State chip: the usage server's answer could not be read. Keep short.") }

    // MARK: accessibility

    public static func cardLabel(_ name: String, _ email: String, _ fiveHour: String, _ weekly: String) -> String {
        String(localized: "\(name), \(email), 5 hours \(fiveHour), week \(weekly)", bundle: bundle, comment: "VoiceOver label of an account card")
    }
    public static var unknownShort: String { String(localized: "unknown", bundle: bundle, comment: "VoiceOver: usage not read yet") }

    // MARK: missing windows (fix/v2-accounts-menubar)

    /// The quiet line in place of a window the account does not have.
    public static func noLimit(_ kind: UsageWindowKind) -> String { kind == .fiveHour ? noFiveHourLimit : noWeeklyLimit }
    public static var noFiveHourLimit: String {
        String(localized: "No 5-hour limit", bundle: bundle, comment: "Quiet line in an account card where the 5-hour usage bar would be: this account has no 5-hour limit")
    }
    public static var noWeeklyLimit: String {
        String(localized: "No weekly limit", bundle: bundle, comment: "Quiet line in an account card where the weekly usage bar would be: this account has no weekly limit")
    }
    public static var noLimitShort: String {
        String(localized: "no limit", bundle: bundle, comment: "Said in place of a percentage for a usage window the account does not have (menu line, VoiceOver). Lowercase, short.")
    }
    public static func islandLineWeekly(_ name: String, _ percent: String) -> String {
        String(localized: "\(name) · week \(percent)", bundle: bundle, comment: "Island hover list: active account and its weekly usage (it has no 5-hour limit)")
    }
    public static func islandLineNoLimit(_ name: String) -> String {
        String(localized: "\(name) · no usage limit", bundle: bundle, comment: "Island hover list: the active account has no usage limit at all")
    }
    public static var linesOnlyWhatItHas: String {
        String(localized: "A line counts only for the limits an account has.", bundle: bundle,
               comment: "One plain sentence under the 5-hour and weekly line sliders: an account without a 5-hour (or weekly) limit is judged by the other one")
    }
    public static var forecastNoLimit: String {
        String(localized: "This account has no usage limit; it stays.", bundle: bundle, comment: "Auto-switch prediction: the active account has no usage limit, so nothing switches away from it")
    }

    // MARK: menu bar display (fix/v2-accounts-menubar)

    public static var displayAutomatic: String {
        String(localized: "Auto", bundle: bundle, comment: "Menu bar item choice: shows what the active account has (5 hours, week or both). Keep very short.")
    }
    /// The tiny caption beside a single percentage in the menu bar, so it is clear which window it is.
    public static var captionFiveHour: String {
        String(localized: "5h", bundle: bundle, comment: "Tiny caption beside the 5-hour percentage in the menu bar. At most 3 characters, no space if possible.")
    }
    public static var captionWeek: String {
        String(localized: "wk", bundle: bundle, comment: "Tiny caption beside the weekly percentage in the menu bar. At most 3 characters.")
    }
    // MARK: one-line cards (feat/v2-compact-cards)

    /// "42 % used · 58 % left" in an open card of the accounts panel.
    public static func usedAndLeft(_ used: String, _ left: String) -> String {
        String(localized: "\(used) used · \(left) left", bundle: bundle,
               comment: "Open account card in the accounts panel, beside a usage window's name: how much of the window is used and how much is left; both values are percentages such as 42 %")
    }
    public static var details: String {
        String(localized: "Details", bundle: bundle,
               comment: "VoiceOver: the disclosure at the end of an account card in the accounts panel that opens or closes the card's details (usage, reset times, auto-switch, Switch)")
    }

    public static var readIntervalTitle: String {
        String(localized: "Read interval", bundle: bundle, comment: "Slider in the accounts panel: how often the active account's usage is read; the value is a duration in seconds or minutes")
    }
    public static var readIntervalDetail: String {
        String(localized: "The active account is read this often; Refresh reads again after the same time at the earliest. If Anthropic answers 429, Zembil waits longer on its own.", bundle: bundle,
               comment: "Plain sentences under the read interval slider; Refresh is the panel's refresh button")
    }

    public static var showAccountName: String {
        String(localized: "Show account name", bundle: bundle, comment: "Switch in the accounts panel: the menu bar item shows the active account's name before its figures")
    }

    // MARK: history (feat/acct-history)

    /// The panel's history page: its title, and the tooltip and VoiceOver label of the clock button that opens it.
    public static var history: String {
        String(localized: "History", bundle: bundle,
               comment: "Title of the accounts panel's page that lists what happened to the accounts (switches by hand and automatic ones, failures, accounts added or removed); also the tooltip and VoiceOver label of the clock button that opens it")
    }
    public static var back: String { String(localized: "Back", bundle: bundle, comment: "Button at the top of the accounts panel's history page: back to the accounts") }
    public static var historyEmpty: String {
        String(localized: "Switches, by you or automatic, will show here with the time and the limits at that moment.", bundle: bundle,
               comment: "The accounts panel's history page when nothing has happened yet")
    }
    public static var historyKept: String {
        String(localized: "Kept for 30 days, up to 1000 entries", bundle: bundle,
               comment: "Quiet note at the foot of the accounts history: entries older than 30 days are dropped, and the oldest when there are more than 1000")
    }
    public static var historyClear: String {
        String(localized: "Clear…", bundle: bundle, comment: "Button at the foot of the accounts history; asks before it clears every entry")
    }
    public static var historyClearQuestion: String {
        String(localized: "Clear the whole history? This cannot be undone.", bundle: bundle,
               comment: "Inline confirmation at the foot of the accounts history, beside the Keep and Clear buttons")
    }
    public static var historyClearConfirm: String {
        String(localized: "Clear", bundle: bundle, comment: "Button that confirms clearing the whole accounts history")
    }
    public static var historyShowOlder: String {
        String(localized: "Show older", bundle: bundle, comment: "Button under the accounts history: shows the next older entries")
    }
    public static var today: String { String(localized: "Today", bundle: bundle, comment: "Day header in the accounts history") }
    public static var yesterday: String { String(localized: "Yesterday", bundle: bundle, comment: "Day header in the accounts history") }
    public static var historyManual: String {
        String(localized: "Manual", bundle: bundle, comment: "Accounts history: the switch was made by hand (Switch button, menu). Short; may be followed by · and more")
    }
    public static var historyAutomatic: String {
        String(localized: "Automatic", bundle: bundle, comment: "Accounts history: auto-switch made the switch. Short; followed by · and why, such as 5-hour limit at 95 %")
    }
    public static func historyFiveHourAt(_ percent: String) -> String {
        String(localized: "5-hour limit at \(percent)", bundle: bundle,
               comment: "Accounts history, after Automatic ·: the account left had reached this share of its 5-hour limit; the value is a percentage such as 95 %")
    }
    public static func historyWeeklyAt(_ percent: String) -> String {
        String(localized: "weekly limit at \(percent)", bundle: bundle,
               comment: "Accounts history, after Automatic ·: the account left had reached this share of its weekly limit; the value is a percentage such as 96 %")
    }
    public static var historyLimitReached: String {
        String(localized: "limit reached", bundle: bundle, comment: "Accounts history, after Automatic ·: the account left was at 100 % of a limit")
    }
    public static var historyLoginEnded: String {
        String(localized: "its login ended", bundle: bundle, comment: "Accounts history, after Automatic ·: the sign-in of the account left was over (its time was up, or the server refused it)")
    }
    public static var historyBackToPriority: String {
        String(localized: "back to priority: it has room again", bundle: bundle,
               comment: "Accounts history, after Automatic ·: auto-switch went back to a higher account in the priority order because its limit reset (the rule Go back to priority)")
    }
    /// The target's figures at the moment of a switch: "Work: 5 h 12 % · week 30 %".
    public static func historyFigures(_ name: String, _ usage: String) -> String {
        String(localized: "\(name): \(usage)", bundle: bundle,
               comment: "Accounts history: an account's name and its usage when the switch was made; the second value is a line such as 5 h 12 % · week 30 %")
    }
    public static func historyFiguresSpoken(_ name: String, _ fiveHour: String, _ weekly: String) -> String {
        String(localized: "\(name): 5 hours \(fiveHour), week \(weekly)", bundle: bundle,
               comment: "VoiceOver, accounts history: an account's usage when the switch was made; the values are percentages or no limit")
    }
    public static func historyFromTo(_ from: String, _ to: String) -> String {
        String(localized: "From \(from) to \(to)", bundle: bundle, comment: "VoiceOver, accounts history: a switch from one account to another (shown as From → To); both values are account names")
    }
    /// VoiceOver's "From → To" when a side is no saved account ("Another login", "No login"): a list, no case to agree with.
    public static func historyThen(_ before: String, _ after: String) -> String {
        String(localized: "\(before), then \(after)", bundle: bundle,
               comment: "VoiceOver, accounts history: what Claude Code was signed in as before and after (shown as Before → After); a value may be an account name, Another login or No login, so keep both values in their plain form")
    }
    public static var historyOtherLogin: String {
        String(localized: "Another login", bundle: bundle, comment: "Accounts history: the login Claude Code had before or after was not one of the saved accounts")
    }
    public static var historyNoLogin: String {
        String(localized: "No login", bundle: bundle, comment: "Accounts history: Claude Code was not signed in at all (before a switch, or after a sign-out); shown in place of an account name")
    }
    public static var historyOutside: String {
        String(localized: "Changed outside Zembil", bundle: bundle,
               comment: "Accounts history: Claude Code's login changed without Zembil (/login in a terminal, a sign-out, another tool); under Before → After")
    }
    /// After an account's figures in a switch: the reading was this old when the switch was made.
    public static func historyReadBefore(_ duration: String) -> String {
        String(localized: "read \(duration) before the switch", bundle: bundle,
               comment: "Accounts history, after an account's figures: that reading was taken this long before the switch; the value is a duration such as 2 d 3 h")
    }
    public static var historyAdded: String { String(localized: "Account added", bundle: bundle, comment: "Accounts history: the account named above was saved") }
    public static var historyRemoved: String { String(localized: "Account removed", bundle: bundle, comment: "Accounts history: the account named above was removed") }
    public static var historySignInNeeded: String {
        String(localized: "Login ended; it has to sign in again", bundle: bundle,
               comment: "Accounts history, and a notice about the account in use: the sign-in of the account named beside it is over (its time was up, or the server refused it). 48 characters at most")
    }
    public static var historyAllExhausted: String {
        String(localized: "Every account at its limit", bundle: bundle, comment: "Accounts history: auto-switch found no account with room left")
    }
    public static func historyBackAt(_ time: String) -> String {
        String(localized: "The first is back at \(time)", bundle: bundle,
               comment: "Accounts history, under Every account at its limit: when the first account could be used again; the value is a time such as 14:30 or Fri 08:00")
    }
    public static var historyNoResetKnown: String {
        String(localized: "No reset time known", bundle: bundle, comment: "Accounts history, under Every account at its limit, when no reset time was known")
    }
    public static var historyRescued: String {
        String(localized: "Unsaved login kept", bundle: bundle,
               comment: "Accounts history: a switch replaced a login that belonged to no saved account; a copy was kept in the keychain")
    }
    /// Why a switch did not happen, after "Manual ·" or "Automatic ·".
    public static func historyFailed(_ reason: AccountHistoryEntry.FailureReason) -> String {
        switch reason {
        case .needsSignIn:
            String(localized: "not switched: it has to sign in again", bundle: bundle, comment: "Accounts history, after Manual · or Automatic ·: the target account's login was refused")
        case .busy:
            String(localized: "not switched: Claude Code was renewing its login", bundle: bundle,
                   comment: "Accounts history, after Manual · or Automatic ·: Claude Code held its lock while it renewed its login")
        case .keychain:
            String(localized: "not switched: the keychain refused", bundle: bundle, comment: "Accounts history, after Manual · or Automatic ·: the keychain was locked or refused access")
        case .unsupportedStorage:
            String(localized: "not switched: the login is in a newer form", bundle: bundle,
                   comment: "Accounts history, after Manual · or Automatic ·: Claude Code keeps the login in a newer form Zembil cannot switch yet")
        case .network:
            String(localized: "not switched: no connection", bundle: bundle,
                   comment: "Accounts history, after Manual · or Automatic ·: the target's login could not be renewed: the Mac had no connection")
        case .server:
            String(localized: "not switched: the server did not renew the login", bundle: bundle,
                   comment: "Accounts history, after Manual · or Automatic ·: Anthropic's server failed or asked to wait while the target's login was renewed")
        case .rollbackFailed:
            String(localized: "failed, and the login could not be put back; run /login", bundle: bundle,
                   comment: "Accounts history, after Manual · or Automatic ·: the switch failed and restoring the old login failed too; /login is Claude Code's command")
        case .other:
            String(localized: "not switched; nothing was changed", bundle: bundle, comment: "Accounts history, after Manual · or Automatic ·: the switch failed and was undone")
        }
    }
}
