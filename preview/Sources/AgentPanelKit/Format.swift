import Foundation

/// Numbers, shares, money and durations as the shown language writes them (`AppLocale.numbers`); dates in `dates` (the
/// user's region decides the order of day and month), or in `locale` when none is given.
struct Format {
    var locale: Locale
    var dates: Locale? = nil

    func tokens(_ n: Int64) -> String {
        n < 10_000 ? n.formatted(.number.locale(locale)) : n.formatted(.number.notation(.compactName).precision(.significantDigits(1 ... 3)).locale(locale))
    }

    func percent(_ share: Double) -> String {
        share.formatted(.percent.precision(.fractionLength(0 ... 1)).locale(locale))
    }

    func dollars(_ amount: Double) -> String {
        amount.formatted(.currency(code: "USD").precision(.fractionLength(amount >= 100 ? 0 : 2)).locale(locale))
    }

    /// "2026-11-03" as the user writes dates: "Nov 3, 2026", "3 Kas 2026". Unreadable input is shown as it is.
    func day(_ iso: String) -> String {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard parts.count == 3, let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { return iso }
        return date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: dates ?? locale, calendar: calendar, timeZone: .gmt))
    }

    /// Time at work: minutes below an hour ("42 min"), else hours with at most one decimal ("5.3 hr", "61 hr"), so sums
    /// over many sessions stay short and comparable.
    func hours(_ seconds: TimeInterval) -> String {
        let s = max(0, seconds)
        if s < 3600 { return Duration.seconds(Int64((s / 60).rounded()) * 60).formatted(.units(allowed: [.minutes], width: .abbreviated).locale(locale)) }
        let hours = Measurement(value: s / 3600, unit: UnitDuration.hours)
        return hours.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0 ... (s < 36000 ? 1 : 0)))).locale(locale))
    }

    func duration(_ seconds: TimeInterval) -> String {
        let s = max(0, seconds)
        let units: Set<Duration.UnitsFormatStyle.Unit> = s < 60 ? [.seconds] : s < 86400 ? [.hours, .minutes] : [.days, .hours]
        return Duration.seconds(Int64(s.rounded())).formatted(.units(allowed: units, width: .abbreviated, maximumUnitCount: 2).locale(locale))
    }
}
