import Foundation

/// The locales for what Zembil shows, in the language the app is shown in (the language setting, or the system's choice).
///
/// - `numbers`: every number, percentage, size, duration and relative time, written as the shown language writes them,
///   whatever the Mac's region: an English Zembil on a Turkish Mac says "42%" and "6.5 hr", a Turkish one on an American Mac
///   "%42" and "6,5 sa.". The region keeps only what the language does not decide: the measurement system, the first
///   weekday, the 12- or 24-hour clock, the calendar, the currency and the time zone (pack9; before it the region decided
///   the decimal comma and the percent sign's side too).
/// - `current`: dates and times of day, the shown language with the user's region (the order of day and month as the
///   region writes it). A Mac set to Finnish shows Zembil in English (no Finnish yet): English words, the Finnish region.
public enum AppLocale {
    /// The localisation this run shows: the app bundle's, which lists every shipped language; a bare executable (a demo,
    /// the tests) has no list of its own and shows what LocaleKit's resource bundle resolves.
    public static let shown: String = {
        let declared = Bundle.main.localizations.filter { $0 != "Base" }
        let bundle = declared.count > 1 ? Bundle.main : Bundle.module
        return bundle.preferredLocalizations.first ?? AppLanguages.source
    }()

    /// Dates and times of day: the locale the run shows, or that of a `LanguageScope` (tests).
    public static var current: Locale { LanguageScope.locale ?? launched }
    private static let launched: Locale = make(shown: shown, base: .autoupdatingCurrent)

    /// Numbers, percentages, sizes, durations, relative times: the shown language's own way, or a `LanguageScope`'s (tests).
    public static var numbers: Locale { LanguageScope.locale ?? launchedNumbers }
    private static let launchedNumbers: Locale = numbers(shown: shown, base: .autoupdatingCurrent)

    /// `shown`: the localisation the bundle resolved; `base`: the user's locale. The language alone (with its script, and
    /// the region it names itself, pt-BR's), so its decimal mark, grouping and percent sign are its own; from `base` only
    /// what no language decides.
    public static func numbers(shown: String, base: Locale) -> Locale {
        let language = AppLanguages.find(shown) ?? AppLanguages.english
        var components = Locale.Components(identifier: language.code)
        components.measurementSystem = base.measurementSystem
        components.firstDayOfWeek = base.firstDayOfWeek
        components.hourCycle = base.hourCycle
        components.calendar = base.calendar.identifier
        components.currency = base.currency
        components.timeZone = base.timeZone
        return Locale(components: components)
    }

    /// `shown`: the localisation the bundle resolved.
    public static func make(shown: String, base: Locale) -> Locale {
        let language = AppLanguages.find(shown) ?? AppLanguages.english
        // Compared with their likely scripts filled in: zh-Hans is not zh_TW, en is en_TR.
        let wanted = Locale.Language(identifier: Locale.Language(identifier: language.code).maximalIdentifier)
        let have = Locale.Language(identifier: base.language.maximalIdentifier)
        if have.languageCode == wanted.languageCode, have.script == wanted.script { return base }
        return language.locale(region: base)
    }
}

/// Numbers as Zembil shows them, through Foundation's formatters, never by hand, in the shown language's way
/// (`AppLocale.numbers`).
public enum LocaleFormat {
    /// `0.42` → "42%" (en), "%42" (tr), "42 %" (de).
    public static func percent(_ fraction: Double, digits: Int = 0, locale: Locale = AppLocale.numbers) -> String {
        fraction.formatted(.percent.precision(.fractionLength(digits)).locale(locale))
    }

    /// Memory and other sizes counted in 1024s: "1.43 GB" (en), "1,43 GB" (tr), "1,43 Go" (fr).
    public static func bytes(_ count: Int64, locale: Locale = AppLocale.numbers) -> String {
        count.formatted(ByteCountFormatStyle(style: .memory, allowedUnits: .all, spellsOutZero: false, includesActualByteCount: false, locale: locale))
    }

    /// File sizes as Finder counts them, in 1000s.
    public static func fileBytes(_ count: Int64, locale: Locale = AppLocale.numbers) -> String {
        count.formatted(ByteCountFormatStyle(style: .file, allowedUnits: .all, spellsOutZero: false, includesActualByteCount: false, locale: locale))
    }

    /// The two largest units: "1 hr 4 min" (en), "1 sa. 4 dk." (tr), "1 Std. 4 Min." (de), "1時間4分" (ja).
    public static func duration(_ seconds: Double, locale: Locale = AppLocale.numbers) -> String {
        var style = Duration.UnitsFormatStyle(allowedUnits: [.days, .hours, .minutes, .seconds], width: .condensedAbbreviated, maximumUnitCount: 2)
        style.locale = locale
        let whole = seconds.isFinite ? max(0, seconds.rounded()) : 0
        return Duration.seconds(whole).formatted(style)
    }

    /// "3 min. ago" (en), "3 dk. önce" (tr), "vor 3 Min." (de), "3 分前" (ja); "now" and "yesterday" by name.
    public static func relative(_ date: Date, to now: Date = Date(), locale: Locale = AppLocale.numbers) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .short
        formatter.dateTimeStyle = .named
        formatter.formattingContext = .middleOfSentence
        return formatter.localizedString(for: date, relativeTo: now)
    }

    /// A count with the locale's grouping: "1,234" (en), "1.234" (tr, de), "1 234" (fr).
    public static func count(_ value: Int, locale: Locale = AppLocale.numbers) -> String {
        value.formatted(.number.locale(locale))
    }

    /// A number with a fixed count of decimals: "1.5" (en), "1,5" (tr).
    public static func decimal(_ value: Double, digits: Int = 1, locale: Locale = AppLocale.numbers) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }
}
