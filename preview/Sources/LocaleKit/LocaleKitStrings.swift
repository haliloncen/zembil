import Foundation

/// Every user-visible string of LocaleKit, and of the language row it serves in the settings (docs/v2/i18n.md).
public enum LocaleKitStrings {
    /// `.module`, or its localisation in a test's `LanguageScope`, as every module's strings.
    private static var bundle: Bundle { LanguageScope.bundle(.module) }

    /// Settings section of app-wide choices.
    public static var general: String {
        String(localized: "General", bundle: bundle, comment: "Settings section with app-wide choices; holds the language picker.")
    }

    public static var language: String {
        String(localized: "Language", bundle: bundle, comment: "Caption over the language picker in settings.")
    }

    /// The choice that follows the Mac's own language list.
    public static var system: String {
        String(localized: "System", bundle: bundle, comment: "Language picker choice that follows the Mac's language. Keep it short; the language it means is shown next to it.")
    }

    public static var nextLaunch: String {
        String(localized: "Takes effect next time Zembil opens.", bundle: bundle, comment: "Under the language picker after another language was chosen. Zembil never restarts itself: quitting would end the user's shells.")
    }

    /// "20 languages". Not shown on the language row; kept for a page that counts the languages, and as the plural
    /// that CatalogTests compiles.
    public static func languages(_ count: Int) -> String {
        String(localized: "\(count) languages", bundle: bundle, comment: "A count of the languages Zembil ships, as in \"20 languages\"; stands alone, not inside a sentence.")
    }

    /// VoiceOver: "System, Türkçe".
    public static func systemFollowing(_ nativeName: String) -> String {
        String(localized: "System, \(nativeName)", bundle: bundle, comment: "VoiceOver label of the System choice; the argument is the native name of the language the Mac uses.")
    }
}
