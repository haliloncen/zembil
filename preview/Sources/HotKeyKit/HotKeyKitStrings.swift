// Every word the global key's parts show: the recorder panel, the refusals, the name of the space bar, and the notice when
// the key cannot be had (the island's card, the settings' shortcut row; docs/v2/hotkey.md).
// English source, translations in Resources/Localizable.xcstrings (docs/v2/i18n.md). Key caps (⌘, ⌥, ⌃, F1, F2) stay.

import Foundation
import LocaleKit

public enum HotKeyKitStrings {
    /// `.module`, the system picking the app's language; a test pins one with `LanguageScope.$code.withValue("tr") { … }`
    /// (LocaleKit) and reads that language's part of the catalog, as every module's strings do.
    static var bundle: Bundle { LanguageScope.bundle(.module) }

    static var space: String {
        String(localized: "Space", bundle: bundle,
               comment: "The space bar as a key cap, in a shortcut such as ⌃⌥Space (menus, settings, the recorder). The name macOS uses for the key in this language; short.")
    }

    static func needsModifier(_ key: String) -> String {
        String(localized: "\(key) won’t work alone; add ⌘, ⌥ or ⌃", bundle: bundle,
               comment: "Shortcut settings, under the key, when the key just pressed needs a modifier. Argument: the key (Space, T). The symbols are key caps and stay.")
    }

    static func needsModifierWhileTyping(_ key: String) -> String {
        String(localized: "\(key) won’t work alone: it’s used for typing. Add ⌘, ⌥ or ⌃.", bundle: bundle,
               comment: "Shortcut recorder panel, when the key just pressed needs a modifier because it types text. Argument: the key (Space, T). The symbols are key caps and stay.")
    }

    static var recorderHint: String {
        String(localized: "Press the new shortcut. Function keys (F1–F20) work alone; other keys need ⌘, ⌥ or ⌃. A key that another app holds may not reach this window.",
               bundle: bundle,
               comment: "Shortcut recorder panel, under the key: what to do. Wraps in a 320 pt wide panel. The symbols are key caps and stay.")
    }

    static var recorderTitle: String {
        String(localized: "Shortcut", bundle: bundle, comment: "Title of the small panel that records the global key that shows and hides Zembil's panel. Short.")
    }

    /// "Use F1", "Use F2": the recorder's way back to the default, and the notice's way out to the other plain key.
    public static func use(_ key: String) -> String {
        String(localized: "Use \(key)", bundle: bundle,
               comment: "Button that sets the global key to the key named: the recorder's way back to Zembil's default (F1), or, when another app holds the key, the way out to the other one (F2). %@ is a key cap and stays. Short.")
    }

    /// The notice's second way out: record another key.
    public static var changeShortcut: String {
        String(localized: "Change Shortcut…", bundle: bundle,
               comment: "Button of the notice that the global key is not wholly Zembil's (another app holds it too, or the system refused it; the island's card, the settings' shortcut row): starts recording another key in the settings. Short.")
    }

    /// Another app holds the key too (Carbon refused it to Zembil alone, `eventHotKeyExistsErr`); Zembil registered it anyway.
    public static func inUse(_ key: String) -> String {
        String(localized: "\(key) is in use by another app", bundle: bundle,
               comment: "Title of the notice on the island and the line in the shortcut settings when another app holds the global key that shows and hides Zembil too, so a press may open the other app, or only it. %@ is the key (F1, ⌃⌥Space). At most 48 characters.")
    }

    /// Carbon refused the key for another reason.
    public static func notRegistered(_ key: String, error: Int32) -> String {
        String(localized: "\(key) couldn’t be registered (error \(String(error)))", bundle: bundle,
               comment: "Title of the notice on the island and the line in the shortcut settings when the system refused Zembil's global key for a reason other than another app. First argument: the key (F1); second: the system's error number. At most 48 characters.")
    }

    /// The second line of the notice's card: whose key it is.
    public static var noticeName: String {
        String(localized: "Zembil’s shortcut", bundle: bundle,
               comment: "Second line of the island's card when Zembil's global key (the shortcut that shows and hides its panel) is held by another app too or was refused. At most 32 characters.")
    }

    /// The move to F1 found another app on F1, and the user's stored F2 stays.
    static func stayedOn(_ key: String) -> String {
        String(localized: "Zembil stays on \(key)", bundle: bundle,
               comment: "Title of the island's card, once, when Zembil's new default key F1 was held by another app and Zembil kept the old key the user had. %@ is the key it kept (F2). At most 48 characters.")
    }

    /// The same for a Zembil that had no key stored: it was never on F2 by choice.
    static func usesKey(_ key: String) -> String {
        String(localized: "Zembil uses \(key)", bundle: bundle,
               comment: "Title of the island's card, once, when Zembil's default key F1 was held by another app and Zembil took the other plain key instead. %@ is that key (F2). At most 48 characters.")
    }

    static func inAnotherApp(_ key: String) -> String {
        String(localized: "Another app uses \(key)", bundle: bundle,
               comment: "Second line of that card: why Zembil did not take its default key. %@ is the key another app holds (F1). At most 32 characters.")
    }

    /// All of it in one clause, for the menu and the panel's line.
    static func usesBecause(wanted: String, kept: String) -> String {
        String(localized: "Another app uses \(wanted), so Zembil uses \(kept)", bundle: bundle,
               comment: "One clause, without a full stop, in the menu bar item's menu and on the panel, when Zembil's default key was held by another app and Zembil took the other plain key. First argument: the key another app holds (F1); second: the key Zembil uses (F2).")
    }

    static var cancel: String {
        String(localized: "Cancel", bundle: bundle, comment: "Button of the shortcut recorder: closes it and keeps the current key.")
    }
}
