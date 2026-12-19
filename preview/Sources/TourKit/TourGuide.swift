import Foundation

/// The tour without windows: which note to show, when, and when to step aside. Time comes from outside, so it is tested
/// without waiting. The host calls `handle` for every event and `update` when `nextWake` comes; nothing ticks between.
public struct TourGuide: Sendable {
    public struct Timing: Sendable, Equatable {
        /// After the panel has come down, before a note may arrive.
        public var settle: TimeInterval = 1.0
        /// Without a key for this long, when nothing has been typed since the panel came down.
        public var idle: TimeInterval = 3
        /// The same once something has been typed since the panel came down: the user is working.
        public var idleAfterWork: TimeInterval = 6
        /// After the note stepped aside for the user, the first wait; it doubles every time, up to `asideLimit`.
        public var aside: TimeInterval = 8
        public var asideLimit: TimeInterval = 60
        /// How long a done task is shown.
        public var celebrate: TimeInterval = 1.7
        /// Between a note leaving and the next one arriving.
        public var gap: TimeInterval = 1.2
        /// A task done while no note could be seen is celebrated only this soon after,
        public var celebrateLate: TimeInterval = 12
        /// and once no key has come for this long.
        public var praiseQuiet: TimeInterval = 1.5
        /// "Later" hides the tour this long, or until the next launch.
        public var later: TimeInterval = 3 * 3600
        /// The last note counts as read after being shown this long.
        public var farewellRead: TimeInterval = 2.5

        public init() {}
    }

    public enum Card: Equatable, Sendable {
        case task(TourTask)
        /// The last note: the tour is over.
        case farewell
    }

    public enum Mood: Equatable, Sendable { case asking, done }

    public enum Dot: Equatable, Sendable { case done, current, todo }

    /// What the note shows.
    public struct Note: Equatable, Sendable {
        public var card: Card
        public var mood: Mood
        /// One per offered task, in order.
        public var dots: [Dot]
        /// The first note of a fresh tour greets.
        public var greets: Bool

        public init(card: Card, mood: Mood, dots: [Dot], greets: Bool = false) {
            self.card = card
            self.mood = mood
            self.dots = dots
            self.greets = greets
        }

        public var task: TourTask? { if case let .task(t) = card { t } else { nil } }
        /// 0-based place of the task among the offered ones.
        public var step: Int? { dots.firstIndex(of: .current) }
        public var left: Int { dots.filter { $0 != .done }.count }
    }

    public private(set) var progress: TourProgress
    public var context: TourContext
    public var timing: Timing
    public private(set) var note: Note?
    /// The tour runs in this launch. Agent runs start it only when asked.
    public private(set) var isActive = false
    /// The progress changed since the host last saved it.
    public var needsSave = false

    private var panelShown = false
    private var shownAt: TimeInterval = 0
    private var lastKey = -TimeInterval.infinity
    private var typedSinceShown = false
    private var busy = false
    private var asides = 0
    private var snoozedUntil: TimeInterval?
    private var sawHide = false
    private var celebration: (task: TourTask, until: TimeInterval)?
    private var pending: (task: TourTask, at: TimeInterval)?
    private var leftAt = -TimeInterval.infinity
    private var noteSince: TimeInterval = 0
    /// Asked for from the menu: the next note comes without waiting for quiet.
    private var urgent = false

    public init(progress: TourProgress = TourProgress(), context: TourContext = TourContext(), timing: Timing = Timing()) {
        self.progress = progress
        self.context = context
        self.timing = timing
    }

    // MARK: what is offered

    public var offered: [TourTask] { TourTask.allCases.filter { $0.isOffered(in: context) } }
    /// The first offered task not yet done.
    public var current: TourTask? { offered.first { !progress.done.contains($0) } }
    public var isSnoozed: Bool { snoozedUntil != nil }
    /// A command runs in sight, as last told.
    public var isBusy: Bool { busy }
    public var isPanelShown: Bool { panelShown }

    // MARK: commands

    /// Starts the tour in this launch. The first launch greets with the panel open.
    public mutating func start(now: TimeInterval) {
        isActive = true
        // A hide from before the tour ran is not half of the toggle task.
        sawHide = false
        update(now: now)
    }

    /// The first launch: the host opens the panel once, and the first note comes as soon as it has settled.
    public mutating func welcome(now: TimeInterval) {
        progress.welcomed = true
        needsSave = true
        urgent = true
        start(now: now)
    }

    /// From the menu bar item or the settings: on again, from where it was, or from the start once everything was done.
    public mutating func restart(now: TimeInterval) {
        if progress.finished || current == nil {
            progress.done = []
            progress.finished = false
        }
        progress.muted = false
        needsSave = true
        snoozedUntil = nil
        celebration = nil
        pending = nil
        asides = 0
        leftAt = -.infinity
        // The showing that brings the asked-for note is the host's, not the user's toggle.
        sawHide = false
        urgent = true
        isActive = true
        update(now: now)
    }

    /// "Later": gone for a few hours, or until the next launch.
    public mutating func later(now: TimeInterval) {
        snoozedUntil = now + timing.later
        set(nil, now: now)
    }

    /// "Do not show again".
    public mutating func never(now: TimeInterval) {
        progress.muted = true
        needsSave = true
        set(nil, now: now)
    }

    /// The last note's close button.
    public mutating func close(now: TimeInterval) {
        if note?.card == .farewell { finish() }
        set(nil, now: now)
    }

    // MARK: events

    public mutating func handle(_ event: TourEvent, now: TimeInterval) {
        switch event {
        case .panelShown:
            // The panel settles again after a resize or a move: that is not a new showing.
            guard !panelShown else { break }
            if sawHide { complete(.toggle, now: now) }
            sawHide = false
            panelShown = true
            shownAt = now
            typedSinceShown = false
            asides = 0
        case .panelHidden:
            panelShown = false
            sawHide = true
            celebration = nil
            stepAside(now: now, counts: false)
        case .typed:
            lastKey = now
            typedSinceShown = true
            stepAside(now: now, counts: true)
        case .busy:
            busy = true
            stepAside(now: now, counts: true)
        case .free:
            busy = false
        default:
            if let task = TourTask.allCases.first(where: { $0.isDone(by: event) }) { complete(task, now: now) }
        }
        update(now: now)
    }

    /// Steps aside for the user's work. A celebration ends early; a note that was asking comes back later each time.
    private mutating func stepAside(now: TimeInterval, counts: Bool) {
        guard let shown = note else { return }
        if shown.card == .farewell, now - noteSince >= timing.farewellRead { finish() }
        if counts, shown.mood == .asking { asides += 1 }
        celebration = nil
        set(nil, now: now)
    }

    private mutating func finish() {
        progress.finished = true
        needsSave = true
    }

    private mutating func complete(_ task: TourTask, now: TimeInterval) {
        guard !progress.done.contains(task) else { return }
        let wasCurrent = task == current
        progress.done.insert(task)
        needsSave = true
        // Only the task the note asks for is celebrated; others done on the way are just ticked off.
        guard wasCurrent, isActive, !progress.muted, snoozedUntil == nil else { return }
        if note != nil {
            // On screen (asking for it, or still praising the one before): praised right there.
            celebration = (task, now + timing.celebrate)
            pending = nil
            asides = 0
        } else {
            pending = (task, now)
        }
    }

    // MARK: time

    /// How long without a key before a note may come.
    private var quietNeeded: TimeInterval {
        asides > 0 ? min(timing.asideLimit, timing.aside * pow(2, Double(asides - 1))) : typedSinceShown ? timing.idleAfterWork : timing.idle
    }

    /// The moment a new note may arrive, if the panel stays as it is.
    private func calmFrom() -> TimeInterval {
        let settled = shownAt + timing.settle
        // Quiet counts from the last key, or from the moment the panel came down.
        return urgent ? settled : max(settled, max(lastKey, shownAt) + quietNeeded, leftAt + timing.gap)
    }

    /// A task done while the note was away is praised soon after, once the hands rest for a moment.
    private func praiseFrom() -> TimeInterval {
        max(shownAt + timing.settle, lastKey + timing.praiseQuiet, leftAt + timing.gap)
    }

    /// A running command keeps notes away, unless the user asked for the tour.
    private var blocked: Bool { busy && !urgent }

    private var running: Bool { isActive && !progress.muted && snoozedUntil == nil }

    /// Recomputes the note for this moment.
    public mutating func update(now: TimeInterval) {
        if let until = snoozedUntil, now >= until { snoozedUntil = nil }
        if let p = pending, now - p.at > timing.celebrateLate { pending = nil }
        guard running, panelShown else { return set(nil, now: now) }

        if let c = celebration {
            if now < c.until { return set(make(.task(c.task), mood: .done), now: now) }
            celebration = nil
            // Straight on to the next note while the user is still at rest; otherwise the note leaves.
            if !busy, now - lastKey >= quietNeeded, let next = nextCard { return set(make(next, mood: .asking), now: now) }
            return set(nil, now: now)
        }

        if let p = pending, !busy, now >= praiseFrom() {
            pending = nil
            celebration = (p.task, now + timing.celebrate)
            return set(make(.task(p.task), mood: .done), now: now)
        }

        guard let next = nextCard else { return set(nil, now: now) }
        if let shown = note, shown.card == next, shown.mood == .asking {
            // Already there; only the dots may have changed. A greeting stays a greeting.
            var fresh = make(next, mood: .asking)
            fresh.greets = shown.greets
            note = fresh
            return
        }
        if !blocked, now >= calmFrom() {
            urgent = false
            pending = nil // a praise that did not come in time is not given after the next question
            set(make(next, mood: .asking), now: now)
        } else {
            set(nil, now: now)
        }
    }

    /// The next note to ask with, or nil when the tour is over.
    private var nextCard: Card? {
        if let task = current { return .task(task) }
        return progress.finished ? nil : .farewell
    }

    /// When `update` should be called next; nil when nothing will change by itself.
    public func nextWake(now: TimeInterval) -> TimeInterval? {
        var times: [TimeInterval] = []
        if let c = celebration { times.append(c.until) }
        if panelShown, running, note == nil {
            if let p = pending {
                if !busy { times.append(praiseFrom()) }
                times.append(p.at + timing.celebrateLate)
            } else if nextCard != nil, !blocked {
                times.append(calmFrom())
            }
        }
        // A snooze ends while the panel is on screen; hidden, the next showing asks again.
        if panelShown, isActive, let until = snoozedUntil { times.append(until) }
        return times.filter { $0 > now }.min()
    }

    // MARK: the note

    private func make(_ card: Card, mood: Mood) -> Note {
        let tasks = offered
        let dots: [Dot] = tasks.map { task in
            if case .task(task) = card { return mood == .done ? .done : .current }
            return progress.done.contains(task) ? .done : .todo
        }
        let greets = card == .task(tasks.first ?? .toggle) && mood == .asking && progress.done.isEmpty
        return Note(card: card, mood: mood, dots: dots, greets: greets)
    }

    private mutating func set(_ new: Note?, now: TimeInterval) {
        if note != nil, new == nil { leftAt = now }
        if new?.card != note?.card || new?.mood != note?.mood { noteSince = now }
        note = new
    }

    /// One line for logs and `ctl tour state`.
    public func describe(now: TimeInterval) -> String {
        let shown = note.map { n in "\(n.task?.rawValue ?? "farewell")/\(n.mood)\(n.greets ? "/greets" : "")" } ?? "-"
        let wake = nextWake(now: now).map { String(format: "%.1f", $0 - now) } ?? "-"
        return "active=\(isActive) note=\(shown) current=\(current?.rawValue ?? "-") done=\(offered.filter(progress.done.contains).count)/\(offered.count)"
            + " muted=\(progress.muted) snoozed=\(isSnoozed) finished=\(progress.finished) panel=\(panelShown) busy=\(busy)"
            + " asides=\(asides) wake=\(wake)"
    }
}
