import Foundation

/// How long work has been running. The clock goes on while the Mac sleeps, like the one on the wall.
public enum RunClock {
    /// Seconds since some moment in the past.
    public static var now: Double { Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9 }

    /// "0:42", "12:08", from an hour on "1 hr 4 min" ("1 sa 4 dk").
    public static func text(_ seconds: Double) -> String {
        let s = whole(seconds)
        if s < 3600 { return "\(s / 60):" + (s % 60 < 10 ? "0" : "") + "\(s % 60)" }
        let minutes = s % 3600 / 60
        return minutes > 0 ? NotchKitStrings.shortHoursAndMinutes(s / 3600, minutes) : NotchKitStrings.shortHours(s / 3600)
    }

    /// The widest text of the span `seconds` is in: "0:00" up to 9:59, "00:00" up to 59:59, then "0 sa 00 dk" up to
    /// 9 sa 59 dk and "00 sa 00 dk". The digits are of equal width, so every text of the span fits in it, and it only ever
    /// grows: the capsule widens three times in ten hours and never narrows again on the hour.
    static func widest(_ seconds: Double) -> String {
        let s = whole(seconds)
        if s < 3600 { return String(text(seconds).map { $0.isNumber ? "0" : $0 }) }
        let nines = Int(String(repeating: "9", count: String(s / 3600).count)) ?? 9
        return String(NotchKitStrings.shortHoursAndMinutes(nines, 59).map { $0.isNumber ? "0" : $0 })
    }

    /// What a running time is laid out for: the widest text of its span, and from the last step before a new span that of
    /// the next one. So the capsule grows while the narrower text is still on show ("59:59" makes room for "1 sa 1 dk"),
    /// and the words never meet nor wait for the room.
    static func room(_ seconds: Double) -> String {
        let s = max(0, seconds)
        return widest(s + nextChange(after: s) + 0.01)
    }

    /// Seconds until `text` says something else.
    static func nextChange(after seconds: Double) -> Double {
        let s = max(0, seconds), unit = s < 3600 ? 1.0 : 60
        return unit - s.truncatingRemainder(dividingBy: unit)
    }

    /// For VoiceOver: "42 seconds", "12 minutes", "1 hour 4 minutes".
    static func spoken(_ seconds: Double) -> String {
        let s = whole(seconds)
        if s < 60 { return NotchKitStrings.seconds(s) }
        if s < 3600 { return NotchKitStrings.minutes(s / 60) }
        let minutes = s % 3600 / 60
        return minutes > 0 ? NotchKitStrings.hoursAndMinutes(s / 3600, minutes) : NotchKitStrings.hours(s / 3600)
    }

    /// For VoiceOver, how long work has been running: "for 42 seconds" ("42 saniyedir").
    static func spokenSince(_ seconds: Double) -> String {
        let s = whole(seconds)
        if s < 60 { return NotchKitStrings.runningFor(seconds: s) }
        if s < 3600 { return NotchKitStrings.runningFor(minutes: s / 60) }
        let minutes = s % 3600 / 60
        return minutes > 0 ? NotchKitStrings.runningFor(hours: s / 3600, minutes: minutes) : NotchKitStrings.runningFor(hours: s / 3600)
    }

    private static func whole(_ seconds: Double) -> Int { seconds.isFinite ? Int(min(max(0, seconds), 3.6e7)) : 0 }
}
