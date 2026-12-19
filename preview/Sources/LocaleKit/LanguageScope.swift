import Foundation

/// One language for the current task alone, whatever the run shows. Tests that assert the words of a language run in it
/// (`LanguageScope.$code.withValue("tr") { … }`, or the `.language("tr")` trait the test targets define); shipped code
/// never sets it, so a run shows what `AppLocale.shown` resolved (docs/v2/i18n.md, "Tests in a language").
///
/// A target's strings read their bundle through `bundle(_:)`: the target's own `.module`, or its `<code>.lproj` while a
/// scope is set. `AppLocale.current` and `AppLocale.numbers`, and with them every `LocaleFormat` call, follow the scope too.
public enum LanguageScope {
    @TaskLocal public static var code: String?
    /// Where the `<code>.lproj` folders are looked up instead of inside each bundle: `<folder>/<bundle name>/<code>.lproj`.
    /// For pseudo-localisation checks (English made 40 % longer, `scripts/l10n-pseudo.py`); nil: the bundles' own.
    @TaskLocal public static var folder: URL?

    /// `module` itself, or its localisation for the scope's language when it has one.
    public static func bundle(_ module: Bundle) -> Bundle {
        guard let code else { return module }
        if let folder {
            let path = folder.appendingPathComponent(module.bundleURL.lastPathComponent).appendingPathComponent("\(code).lproj").path
            if let pseudo = Bundle(path: path) { return pseudo }
        }
        guard let path = module.path(forResource: code, ofType: "lproj"), let localized = Bundle(path: path) else { return module }
        return localized
    }

    /// The locale of the scope's language with that language's own region rules, nil outside a scope.
    static var locale: Locale? {
        code.map { Locale(identifier: $0) }
    }
}
