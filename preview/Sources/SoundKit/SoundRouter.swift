import Foundation

/// One moment that may deserve a sound: which event, where it came from, and whether the user was looking there.
public struct SoundOccurrence: Equatable, Sendable {
    public var event: SoundEvent
    /// A pane's id, or `SoundOccurrence.accounts`. Repeats and echoes are counted per source.
    public var source: String
    /// The user is looking at that source right now (`docs/v2/sounds.md`, "Looking").
    public var looking: Bool

    public init(_ event: SoundEvent, source: String, looking: Bool = false) {
        self.event = event
        self.source = source
        self.looking = looking
    }

    /// The source of the accounts' switches.
    public static let accounts = "accounts"
    /// The source of the update notices.
    public static let updates = "updates"
}

/// What the router decided for a moment: one sound to play now, with its name and volume.
public struct SoundCue: Equatable, Sendable {
    public var event: SoundEvent
    public var name: String
    public var volume: Double
    /// Every occurrence that went into this one sound (several panes at once, a bell with its agent).
    public var gathered: Int
}

/// Turns the app's moments into at most one sound each, by these rules (`docs/v2/sounds.md`):
///
/// 1. **Launch quiet**: nothing in the first `launchQuiet` seconds, while shells start and settle; nor from a source that
///    was hushed (`hush`, a pane while it opens or a restored session catches up).
/// 2. **Off**: "Play sounds" off (or "Mute Sounds"), the event's switch off, or its sound "None".
/// 3. **Once per event**: the same event from the same source again within `repeatWindow` is the same news (Claude Code
///    says "done" twice; the notch shows a notice again when its tab changes).
/// 4. **Looking**: not for the source the user is looking at, unless "Also when I am looking" is on.
/// 5. **Echoes**: a bell within `echoWindow` before or after another event of the same source is that event's echo, and
///    never plays on its own; this holds whatever that event's own choice is (one moment, one decision). So that the
///    news a bell heralds can still take it, a bell waits `echoWindow` before it plays (every other event `gather`).
/// 6. **Gathering**: what comes while a moment waits is one sound, the most important (`SoundEvent.rank`): many panes
///    finishing at once play once, and "needs you" wins over "finished".
/// 7. **Spacing**: at most one sound every `gap` seconds (what comes meanwhile waits and is gathered), and the same event
///    at most once every `sameEvent` seconds (the next most important one in the gathering plays instead, if any). Another
///    pane's "needs you" is not dropped by that: it waits until the same event may sound again (two agents asking, two
///    calls).
///
/// What is kept per source is bounded (one time per event): a flood of bells (`cat` of a binary file) costs every bell the
/// same few lookups, whether sounds are on or not.
///
/// A plain value with an outside clock: `receive` takes moments, `due` says what to play once `nextDeadline` has come.
public struct SoundRouter: Sendable {
    public struct Timing: Equatable, Sendable {
        public var launchQuiet: TimeInterval = 8
        public var repeatWindow: TimeInterval = 5
        public var echoWindow: TimeInterval = 2
        public var gather: TimeInterval = 0.5
        public var gap: TimeInterval = 1.2
        public var sameEvent: TimeInterval = 4

        public init() {}
    }

    public var settings: SoundSettings
    public var timing: Timing
    public let launchedAt: TimeInterval

    /// What a source had lately, played or not, for repeats and echoes: when it last had each event, and when it last had
    /// news other than a bell. At most one time per event, whatever comes.
    private struct Memory: Sendable {
        var last: [SoundEvent: TimeInterval] = [:]
        var news: TimeInterval?
    }

    private struct Waiting: Sendable {
        var occurrence: SoundOccurrence
        var at: TimeInterval
        /// When this moment's gathering may end at the latest.
        var deadline: TimeInterval
    }

    private var memory: [String: Memory] = [:]
    private var hushed: [String: TimeInterval] = [:]
    private var waiting: [Waiting] = []
    private var gatherEnds: TimeInterval?
    private var lastPlayed: TimeInterval?
    private var lastByEvent: [SoundEvent: TimeInterval] = [:]
    private var lastSourceByEvent: [SoundEvent: String] = [:]
    /// The latest decisions in words, newest last, for ctl and tests; the same line again is counted, not repeated.
    public private(set) var log: [String] = []
    /// How many lines the log ever had (it keeps the last `logLength`): a reader passes on those since its own count.
    public private(set) var logged = 0
    public static let logLength = 64
    private var lastLine: String?
    private var again = 0

    public init(settings: SoundSettings = SoundSettings(), timing: Timing = Timing(), launchedAt: TimeInterval) {
        self.settings = settings
        self.timing = timing
        self.launchedAt = launchedAt
    }

    /// When `due` should be asked next; nil while nothing waits.
    public var nextDeadline: TimeInterval? { gatherEnds }
    public var isWaiting: Bool { !waiting.isEmpty }

    /// How many times are kept about the sources, all told (tests: it stays small, whatever comes).
    var kept: Int { memory.values.reduce(0) { $0 + $1.last.count + ($1.news == nil ? 0 : 1) } + waiting.count }

    /// Nothing from this source until `until` (a pane that opens, a session that is restored and replays).
    public mutating func hush(_ source: String, until: TimeInterval) {
        hushed[source] = max(hushed[source] ?? -.infinity, until)
    }

    /// A source is gone (a pane closed): what was kept about it goes too.
    public mutating func forget(_ source: String) {
        memory[source] = nil
        hushed[source] = nil
        waiting.removeAll { $0.occurrence.source == source }
        regather()
    }

    /// Why a moment did not wait for a sound.
    public enum Drop: String, Sendable {
        case launch, hushed, off, echo, repeated, looking, silent
    }

    /// A moment happened at `now`. Returns why it was dropped, or nil when it waits for `due`.
    @discardableResult
    public mutating func receive(_ occurrence: SoundOccurrence, at now: TimeInterval) -> Drop? {
        let source = occurrence.source, event = occurrence.event
        if now - launchedAt < timing.launchQuiet { return note(.launch, occurrence) }
        if let until = hushed[source], now < until { return note(.hushed, occurrence) }
        // Kept before the other rules: a repeat is a repeat and an echo an echo, also of a moment that plays nothing.
        var known = memory[source] ?? Memory()
        let repeated = known.last[event].map { now - $0 <= timing.repeatWindow } ?? false
        let echo = event == .bell && known.news.map { now - $0 <= timing.echoWindow } == true
        known.last[event] = now
        if event != .bell { known.news = now }
        memory[source] = known
        // News takes with it the bells its source rang just before (an agent rings, then says why).
        if event != .bell { swallowBells(of: source, at: now) }
        if !settings.enabled { return note(.off, occurrence) }
        if echo { return note(.echo, occurrence) }
        if repeated { return note(.repeated, occurrence) }
        if occurrence.looking, !settings.alsoWhenLooking { return note(.looking, occurrence) }
        if !settings[event].plays { return note(.silent, occurrence) }
        // A bell waits as long as news may still come that it is the echo of; the rest only for the gathering.
        let deadline = now + (event == .bell ? timing.echoWindow : timing.gather)
        waiting.append(Waiting(occurrence: occurrence, at: now, deadline: deadline))
        gatherEnds = min(gatherEnds ?? deadline, deadline)
        record("wait \(event.rawValue) \(source)")
        return nil
    }

    // The router's log is for logs and ctl, never shown. l10n-scan: off
    /// The sound to play now, if the gathering is over and the spacing allows one.
    public mutating func due(at now: TimeInterval) -> SoundCue? {
        guard let end = gatherEnds, now >= end - 0.000_1 else { return nil }
        guard !waiting.isEmpty, settings.enabled else { return finish(nil) }
        if let last = lastPlayed, now - last < timing.gap - 0.000_1 {
            // Too soon after the last one: wait, and gather what comes meanwhile.
            gatherEnds = last + timing.gap
            return nil
        }
        let ordered = waiting.sorted { a, b in
            a.occurrence.event.rank != b.occurrence.event.rank ? a.occurrence.event.rank < b.occurrence.event.rank : a.at < b.at
        }
        var held: [Waiting] = []
        for item in ordered {
            let event = item.occurrence.event, source = item.occurrence.source
            if let last = lastByEvent[event], now - last < timing.sameEvent - 0.000_1 {
                if event == .needsYou, source != lastSourceByEvent[event] {
                    // Another agent asks too: heard once the same sound may come again, never lost.
                    held.append(Waiting(occurrence: item.occurrence, at: item.at, deadline: last + timing.sameEvent))
                    record("hold needsYou \(source)")
                } else {
                    record("drop spacing \(event.rawValue) \(source)")
                }
                continue
            }
            let choice = settings[event]
            guard choice.plays else { continue }
            lastPlayed = now
            lastByEvent[event] = now
            lastSourceByEvent[event] = source
            let gathered = waiting.count - held.count
            let cue = SoundCue(event: event, name: choice.name, volume: settings.volume, gathered: gathered)
            record("play \(event.rawValue) \(choice.name) from \(source) gathered=\(gathered)")
            return finish(cue, holding: held)
        }
        return finish(nil, holding: held)
    }

    /// A gathering is over: what was held waits for its own time, the rest is done.
    private mutating func finish(_ cue: SoundCue?, holding held: [Waiting] = []) -> SoundCue? {
        waiting = held
        regather()
        return cue
    }

    private mutating func regather() { gatherEnds = waiting.map(\.deadline).min() }

    /// Bells of `source` still waiting that rang within the echo window before `now`: its news', dropped.
    private mutating func swallowBells(of source: String, at now: TimeInterval) {
        let count = waiting.count
        waiting.removeAll { $0.occurrence.source == source && $0.occurrence.event == .bell && now - $0.at <= timing.echoWindow }
        guard waiting.count != count else { return }
        record("drop echo bell \(source)")
        regather()
    }

    private mutating func note(_ drop: Drop, _ occurrence: SoundOccurrence) -> Drop {
        record("drop \(drop.rawValue) \(occurrence.event.rawValue) \(occurrence.source)")
        return drop
    }

    /// The same line again (a flood of bells, all repeats) is counted and said once, when another line comes.
    private mutating func record(_ line: String) {
        if line == lastLine {
            again += 1
            return
        }
        if again > 0 { append("(\(again)× more)") }
        again = 0
        lastLine = line
        append(line)
    }

    private mutating func append(_ line: String) {
        log.append(line)
        logged += 1
        if log.count > Self.logLength { log.removeFirst(log.count - Self.logLength) }
    }
    // l10n-scan: on
}
