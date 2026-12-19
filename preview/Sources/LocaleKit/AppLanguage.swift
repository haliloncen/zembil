import Foundation

/// One language Zembil ships. `code` is the localisation name used for `<code>.lproj` and in `AppleLanguages`.
public struct AppLanguage: Identifiable, Hashable, Sendable {
    public let code: String
    /// The language's name for itself, as it is shown in the picker in every language.
    public let nativeName: String
    public let englishName: String

    public var id: String { code }

    public init(_ code: String, native: String, english: String) {
        self.code = code
        nativeName = native
        englishName = english
    }

    /// The language with the user's region and number preferences, for formatting while this language is shown.
    public func locale(region base: Locale = .current) -> Locale {
        var components = Locale.Components(locale: base)
        var language = Locale.Language.Components(identifier: code)
        // The language's components carry the region too: keep the user's.
        language.region = components.languageComponents.region ?? base.region
        components.languageComponents = language
        return Locale(components: components)
    }
}

/// The languages Zembil is translated into. English is the source; the rest follow the order the owner chose.
public enum AppLanguages {
    public static let source = "en"

    // Each name is the language's own; never translated. l10n-scan: off
    public static let all: [AppLanguage] = [
        AppLanguage("en", native: "English", english: "English"),
        AppLanguage("tr", native: "Türkçe", english: "Turkish"),
        AppLanguage("de", native: "Deutsch", english: "German"),
        AppLanguage("fr", native: "Français", english: "French"),
        AppLanguage("es", native: "Español", english: "Spanish"),
        AppLanguage("it", native: "Italiano", english: "Italian"),
        AppLanguage("pt-BR", native: "Português (Brasil)", english: "Portuguese (Brazil)"),
        AppLanguage("nl", native: "Nederlands", english: "Dutch"),
        AppLanguage("pl", native: "Polski", english: "Polish"),
        AppLanguage("ru", native: "Русский", english: "Russian"),
        AppLanguage("uk", native: "Українська", english: "Ukrainian"),
        AppLanguage("ja", native: "日本語", english: "Japanese"),
        AppLanguage("ko", native: "한국어", english: "Korean"),
        AppLanguage("zh-Hans", native: "简体中文", english: "Chinese, Simplified"),
        AppLanguage("zh-Hant", native: "繁體中文", english: "Chinese, Traditional"),
        AppLanguage("sv", native: "Svenska", english: "Swedish"),
        AppLanguage("cs", native: "Čeština", english: "Czech"),
        AppLanguage("id", native: "Bahasa Indonesia", english: "Indonesian"),
        AppLanguage("vi", native: "Tiếng Việt", english: "Vietnamese"),
        AppLanguage("hi", native: "हिन्दी", english: "Hindi"),
    ]
    // l10n-scan: on

    public static var codes: [String] { all.map(\.code) }

    public static var english: AppLanguage { all[0] }

    /// Exact code first, then without regard to case and with `_` for `-`.
    public static func find(_ code: String) -> AppLanguage? {
        if let exact = all.first(where: { $0.code == code }) { return exact }
        let wanted = code.replacingOccurrences(of: "_", with: "-").lowercased()
        return all.first { $0.code.lowercased() == wanted }
    }

    /// The language the system's rules pick for a list of preferred languages (`de-AT` → German, `zh-HK` →
    /// Traditional Chinese, `pt-PT` → Portuguese (Brazil)); English when none of them is offered.
    public static func match(_ preferred: [String]) -> AppLanguage {
        let picked = Bundle.preferredLocalizations(from: codes, forPreferences: preferred).first
        return picked.flatMap(find) ?? english
    }
}
