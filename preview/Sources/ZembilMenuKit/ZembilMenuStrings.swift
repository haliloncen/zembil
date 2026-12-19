import Foundation
import LocaleKit

/// Every word of Zembil's menu bar panel, English source with the translations in `Resources/Localizable.xcstrings`
/// (docs/v2/i18n.md). The classic menu on a right click keeps the app's own words (TerminalPreviewStrings).
public enum ZembilMenuStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    // l10n-scan: off (the app's name, never translated)
    /// The app's name in the header.
    public static let appName = "Zembil"
    // l10n-scan: on

    // MARK: header

    /// Under the name: the global key shows and hides the terminal panel. The key is drawn a little stronger.
    public static func hotKeyHint(_ key: String) -> String {
        String(localized: "\(key) shows and hides", bundle: bundle,
               comment: "Menu bar panel, under the app's name: the global key (F2, ⌃⌥Space) shows and hides Zembil's terminal panel. Short, one line.")
    }

    /// VoiceOver: the header with the version.
    public static func spokenHeader(_ version: String) -> String {
        String(localized: "Zembil, version \(version)", bundle: bundle, comment: "VoiceOver: the panel's header, the app's name and its version (0.2).")
    }

    // MARK: actions

    public static var show: String { String(localized: "Show Zembil", bundle: bundle, comment: "Menu bar panel, the large button: shows Zembil's terminal panel.") }
    public static var hide: String { String(localized: "Hide Zembil", bundle: bundle, comment: "Menu bar panel, the large button while the terminal panel shows: hides it.") }
    public static var newTab: String { String(localized: "New Tab", bundle: bundle, comment: "Menu bar panel, a small tile: opens a new tab and shows Zembil. One or two short words.") }
    public static var settings: String { String(localized: "Settings", bundle: bundle, comment: "Menu bar panel, a small tile: opens Zembil's settings. One short word.") }
    public static var agents: String { String(localized: "Agents", bundle: bundle, comment: "Menu bar panel, a small tile: opens the agents dashboard (what the AI coding agents spent). One short word.") }

    // MARK: sounds

    /// The header's speaker while the sounds play: its tooltip and what VoiceOver says.
    public static var muteSounds: String {
        String(localized: "Mute Sounds", bundle: bundle,
               comment: "Menu bar panel, the speaker button at the header's right, its tooltip and VoiceOver label: turns off the short sounds the notch plays for news from a tab (Settings › Notch › Sounds). As the menu's item says it.")
    }
    /// The same button while the sounds are off.
    public static var unmuteSounds: String {
        String(localized: "Unmute Sounds", bundle: bundle,
               comment: "Menu bar panel, the speaker button while the sounds are off, its tooltip and VoiceOver label: turns the notch's sounds on again. As the menu's item says it.")
    }

    // MARK: tabs

    public static var tabs: String { String(localized: "Tabs", bundle: bundle, comment: "Menu bar panel: caption over the list of open tabs. One word.") }
    public static var noTabs: String { String(localized: "No open tabs", bundle: bundle, comment: "Menu bar panel: in place of the list when no tab is open.") }
    public static var running: String { String(localized: "running", bundle: bundle, comment: "Menu bar panel, right of a tab: a command runs in it. One short lowercase word.") }
    public static var waitingForYou: String {
        String(localized: "waiting for you", bundle: bundle, comment: "Menu bar panel, right of a tab: its program (an AI agent, a prompt) waits for the user's answer. Short, lowercase.")
    }
    public static var finished: String { String(localized: "finished", bundle: bundle, comment: "Menu bar panel, right of a tab: its command or agent turn ended well. One short lowercase word.") }
    public static var failed: String { String(localized: "failed", bundle: bundle, comment: "Menu bar panel, right of a tab: its command or agent turn ended with an error. One short lowercase word.") }
    /// VoiceOver: said after a tab's title when it is the one Zembil shows.
    public static var currentTab: String { String(localized: "current tab", bundle: bundle, comment: "VoiceOver: said after a tab's title in the menu bar panel when it is the tab Zembil shows.") }
    /// VoiceOver: said after a tab's title when something new happened in it since it was last seen.
    public static var unread: String { String(localized: "new output", bundle: bundle, comment: "VoiceOver: said after a tab's title in the menu bar panel when it has output the user has not seen.") }

    // MARK: accounts

    public static var accountsHelp: String {
        String(localized: "Opens the accounts panel", bundle: bundle, comment: "VoiceOver hint of the Claude accounts row in Zembil's menu bar panel.")
    }

    // MARK: footer

    public static var about: String { String(localized: "About", bundle: bundle, comment: "Menu bar panel, footer: opens the page about Zembil. One short word.") }
    public static var tour: String { String(localized: "Tour", bundle: bundle, comment: "Menu bar panel, footer: starts Zembil's guided tour again. One short word.") }
    public static var quit: String { String(localized: "Quit", bundle: bundle, comment: "Menu bar panel, footer: quits Zembil. One short word; ⌘Q follows it.") }
    public static var aboutSpoken: String { String(localized: "About Zembil", bundle: bundle, comment: "VoiceOver: the footer's About button in the menu bar panel.") }
    public static var tourSpoken: String { String(localized: "Start the Zembil tour", bundle: bundle, comment: "VoiceOver: the footer's Tour button in the menu bar panel.") }
    public static var quitSpoken: String { String(localized: "Quit Zembil", bundle: bundle, comment: "VoiceOver: the footer's Quit button in the menu bar panel.") }

    /// VoiceOver: the global key could not be taken; the button opens the shortcut settings.
    public static var hotKeyHelp: String {
        String(localized: "Opens the shortcut settings", bundle: bundle, comment: "VoiceOver hint of the warning in Zembil's menu bar panel when the global key could not be registered.")
    }
}
