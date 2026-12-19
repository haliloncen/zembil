// Every word the app's own glue shows: the menu bar item's menu, the tab menu, the quit alert, the notices and the
// shortcut list of the settings. English source, translations in Resources/Localizable.xcstrings (docs/v2/i18n.md).
// The control channel's replies and the logs are for the scripts and stay as they are.

import Foundation
import LocaleKit

/// How to close anyway, after the notice that commands are running: the same gesture once more.
enum CloseAgain {
    /// The tab menu's item.
    case menu
    /// A pane's close mark.
    case closeButton
    /// ⌘W.
    case commandW
    /// A tab's close mark or a middle click.
    case click
    /// One of the ⌘W combinations that close several tabs.
    case sameKeys
    /// The control channel.
    case again
}

enum TerminalPreviewStrings {
    // MARK: the tab menu

    static var newTab: String { String(localized: "New Tab", bundle: .module, comment: "Tab menu item (right click on a tab): opens a new tab.") }
    static var rename: String { String(localized: "Rename…", bundle: .module, comment: "Tab menu item: starts editing the tab's name.") }
    static var automaticName: String {
        String(localized: "Revert to Automatic Name", bundle: .module, comment: "Tab menu item, only for a tab the user named: the tab goes back to the name Zembil gives it (from the running command or folder).")
    }
    /// The tab strip: the word at the right of a tab whose program waits for an answer.
    static var tabWaiting: String {
        String(localized: "waiting", bundle: .module, comment: "Tab strip: the small word at the right of a tab whose program (an AI agent, a prompt) waits for the user's answer. One short lowercase word; the tab is narrow.")
    }
    static var closeTab: String { String(localized: "Close Tab", bundle: .module, comment: "Tab menu item.") }
    static var closeOtherTabs: String { String(localized: "Close Other Tabs", bundle: .module, comment: "Tab menu item: closes every tab but this one.") }
    static var closeTabsRight: String { String(localized: "Close Tabs to the Right", bundle: .module, comment: "Tab menu item: closes the tabs after this one in the strip.") }
    static var closeTabsLeft: String { String(localized: "Close Tabs to the Left", bundle: .module, comment: "Tab menu item: closes the tabs before this one in the strip.") }
    static var closeAllTabs: String { String(localized: "Close All Tabs", bundle: .module, comment: "Tab menu item.") }
    static var resources: String {
        String(localized: "Resources…", bundle: .module, comment: "Tab menu item: opens the card with what the tab's processes use (CPU, memory, GPU).")
    }

    // MARK: the menu bar item

    static var showPanel: String {
        String(localized: "Show Panel", bundle: .module, comment: "Menu bar item's menu: opens Zembil's terminal panel. The global key follows in parentheses, e.g. (F1).")
    }
    static var hidePanel: String {
        String(localized: "Hide Panel", bundle: .module, comment: "Menu bar item's menu: hides Zembil's terminal panel. The global key follows in parentheses, e.g. (F1).")
    }
    static var settingsItem: String { String(localized: "Settings…", bundle: .module, comment: "Menu bar item's menu: opens Zembil's settings.") }
    static var about: String { String(localized: "About Zembil", bundle: .module, comment: "Menu bar item's menu: opens the about page.") }
    static var muteSounds: String {
        String(localized: "Mute Sounds", bundle: .module, comment: "Menu bar item's menu: turns off the short sounds the notch plays for news from a tab (Settings › Notch › Sounds).")
    }
    static var unmuteSounds: String {
        String(localized: "Unmute Sounds", bundle: .module, comment: "Menu bar item's menu, while the sounds are off: turns the notch's sounds on again.")
    }
    static var quit: String { String(localized: "Quit Zembil", bundle: .module, comment: "Menu bar item's menu: quits the app.") }

    // MARK: the global key

    /// In the menu bar item's menu while the global key does not work; choosing it opens the shortcut settings.
    static func hotKeyMenuProblem(_ key: String, error: Int32) -> String {
        String(localized: "\(key) couldn’t be registered (error \(String(error))); choose another shortcut…", bundle: .module,
               comment: "Menu bar item's menu, when the global key could not be taken; choosing it opens the shortcut settings. First argument: the key (F1, ⌃⌥Space); second: the system's error number.")
    }

    /// The same when another app holds the key too, or for this launch when the move to F1 met another app: what HotKeyKit
    /// says about it, then the way to another key.
    static func hotKeyMenuLine(_ clause: String) -> String {
        String(localized: "\(clause); choose another shortcut…", bundle: .module,
               comment: "Menu bar item's menu, while another app holds Zembil's global key too; choosing it opens the shortcut settings and records a new key. The argument is a whole clause without a full stop, already in this language: “F1 is in use by another app”, or “Another app uses F1, so Zembil uses F2”.")
    }

    /// At the top of the terminal, once, when the island could not show the word about the key (its status is off, or no
    /// notch and no capsule).
    static func hotKeyPanelNotice(_ clause: String) -> String {
        String(localized: "\(clause). You can change it in Settings (⌘,).", bundle: .module,
               comment: "A short line at the top of the terminal panel, once, about Zembil's global key (the shortcut that shows and hides the panel). The argument is a whole clause without a full stop, already in this language: “F1 is in use by another app”, or “Another app uses F1, so Zembil uses F2”. ⌘, is a key cap and stays.")
    }

    static func hotKeyTaken(_ key: String, error: Int32) -> String {
        String(localized: "\(key) couldn’t be registered (error \(String(error))). Try another key.", bundle: .module,
               comment: "Shortcut settings, under the key, when the system did not give Zembil the key just pressed. First argument: the key (⌃⌥Space); second: the system's error number.")
    }

    // MARK: quitting

    /// The quit alert's words and the restored panes' line follow a test's `LanguageScope` (pictures in other languages).
    private static var scoped: Bundle { LanguageScope.bundle(.module) }

    static func stillRunning(_ count: Int) -> String {
        String(localized: "\(count) commands are still running", bundle: scoped,
               comment: "Title of the alert when quitting Zembil while commands run in its tabs. The number of running commands; the singular may say 'A command' without the number.")
    }
    static var quitStopsThem: String {
        String(localized: "Quitting Zembil stops what’s running.", bundle: scoped, comment: "Text of the alert when quitting Zembil while commands run in its tabs.")
    }
    static var cancel: String { String(localized: "Cancel", bundle: scoped, comment: "Button of the quit alert: Zembil stays open.") }
    static var quitAnyway: String { String(localized: "Quit Anyway", bundle: scoped, comment: "Destructive button of the quit alert: quits and ends the running commands.") }
    /// The dim line under a restored pane's saved text: "Restored from 14:02".
    static func restoredFrom(_ time: String) -> String {
        String(localized: "Restored from \(time)", bundle: scoped,
               comment: "A dim line in a terminal pane that Zembil brought back at launch, between the text the pane showed before Zembil quit and the new shell. The argument is when that was: a time (14:02), or a date and a time (18 Dec 14:02). Short, no full stop.")
    }

    /// When the session was saved, as the restored line says it: the time today, else the day and month (and the year
    /// when it is not this one) with the time, as the app's language and the user's region write them.
    static func restoredTime(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let locale = AppLocale.current
        if calendar.isDate(date, inSameDayAs: now) { return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)) }
        if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            return date.formatted(Date.FormatStyle().day().month(.abbreviated).hour().minute().locale(locale))
        }
        return date.formatted(Date.FormatStyle().day().month(.abbreviated).year().hour().minute().locale(locale))
    }

    // MARK: closing what runs

    /// The notice over the panel when closing would end a running command: what runs, and how to close anyway.
    static func running(_ title: String, _ how: CloseAgain) -> String {
        switch how {
        case .menu:
            String(localized: "“\(title)” is running. To close it, choose the menu item again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a tab menu item would end a running command. Argument: the command as the tab shows it (npm run dev).")
        case .closeButton:
            String(localized: "“\(title)” is running. To close it, click the ✕ again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a click on a pane's close mark (✕) would end a running command. Argument: the command as the tab shows it.")
        case .commandW:
            String(localized: "“\(title)” is running. To close it, press ⌘W again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after ⌘W would end a running command. Argument: the command as the tab shows it.")
        case .click:
            String(localized: "“\(title)” is running. To close it, click again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a click on a tab's close mark (or a middle click) would end a running command. Argument: the command as the tab shows it.")
        case .sameKeys:
            String(localized: "“\(title)” is running. To close it, press the same keys again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a key combination that closes tabs would end a running command. Argument: the command as the tab shows it.")
        case .again:
            String(localized: "“\(title)” is running. To close it, try again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after closing would end a running command. Argument: the command as the tab shows it.")
        }
    }

    /// The same, for several running commands.
    static func running(count: Int, _ how: CloseAgain) -> String {
        switch how {
        case .menu:
            String(localized: "\(count) commands are running. To close them, choose the menu item again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a tab menu item would end running commands. The number of running commands.")
        case .closeButton:
            String(localized: "\(count) commands are running. To close them, click the ✕ again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a click on a close mark (✕) would end running commands. The number of running commands.")
        case .commandW:
            String(localized: "\(count) commands are running. To close them, press ⌘W again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after ⌘W would end running commands. The number of running commands.")
        case .click:
            String(localized: "\(count) commands are running. To close them, click again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a click on a tab's close mark (or a middle click) would end running commands. The number of running commands.")
        case .sameKeys:
            String(localized: "\(count) commands are running. To close them, press the same keys again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after a key combination that closes tabs would end running commands. The number of running commands.")
        case .again:
            String(localized: "\(count) commands are running. To close them, try again.", bundle: .module,
                   comment: "Notice over the panel for a few seconds after closing would end running commands. The number of running commands.")
        }
    }

    // MARK: the shortcut list in the settings

    static var shortcutNewTab: String { String(localized: "Open a new tab", bundle: .module, comment: "Shortcut list in the settings: what ⌘T does. Short, one line beside the keys.") }
    static var shortcutClose: String {
        String(localized: "Close pane, then tab", bundle: .module, comment: "Shortcut list in the settings: what ⌘W does (the pane; with the last pane, the tab). Short, one line beside the keys.")
    }
    static var shortcutGoToTab: String { String(localized: "Go to tab", bundle: .module, comment: "Shortcut list in the settings: what ⌘1 – 9 does. Short, one line beside the keys.") }
    static var shortcutNextTab: String {
        String(localized: "Next, previous tab", bundle: .module, comment: "Shortcut list in the settings: two shortcuts follow, for the next and the previous tab. Short, one line beside the keys.")
    }
    static var shortcutSplit: String {
        String(localized: "Split right, split down", bundle: .module, comment: "Shortcut list in the settings: two shortcuts follow, splitting the pane side by side and one under the other. Short.")
    }
    static var shortcutNextPane: String {
        String(localized: "Next, previous pane", bundle: .module, comment: "Shortcut list in the settings: two shortcuts follow, for the next and the previous pane. Short, one line beside the keys.")
    }
    static var shortcutPaneBeside: String {
        String(localized: "Go to the pane beside", bundle: .module, comment: "Shortcut list in the settings: ⌥⌘ and an arrow moves to the pane on that side. Short, one line beside the keys.")
    }
    static var shortcutResize: String { String(localized: "Resize pane", bundle: .module, comment: "Shortcut list in the settings: ⌃⌘ and an arrow moves the pane's edge. Short.") }
    static var shortcutZoom: String {
        String(localized: "Zoom pane, restore", bundle: .module, comment: "Shortcut list in the settings: one shortcut makes the pane fill the tab, the same again brings the others back. Short.")
    }
    static var shortcutEqualize: String { String(localized: "Equalize panes", bundle: .module, comment: "Shortcut list in the settings: gives every pane the same size. Short.") }
    static var shortcutSettings: String { String(localized: "Open settings", bundle: .module, comment: "Shortcut list in the settings: what ⌘, does (opens and closes the settings). Short.") }
}
