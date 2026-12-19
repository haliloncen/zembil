import CoreGraphics
import Foundation

/// When the creature takes a stroll and which one. Pure and seeded; every call passes the time.
///
/// It is asked only when the mascot's brain wakes up anyway, so between outings nothing of its own runs: no timer, no watch.
/// "Oyuncu" every few minutes, "Normal" now and then, "Sakin" never; never under Low Power Mode or Reduce Motion, never
/// asleep (a sleeper is woken first when somebody works at the Mac). Asked from its menu, it goes at once (`pick`).
struct StrollPlanner: Sendable {
    enum Limits {
        /// Between two outings, drawn anew each time: Oyuncu.
        static let gap = 240.0...600.0
        /// After the app starts or the energy becomes playful.
        static let first = 90.0...240.0
        /// Normal: a stroll now and then, so that one sees that it can (2026-12-18 morning; before, Normal never strolled and
        /// the owner never saw one).
        static let normalGap = 1200.0...2400.0
        static let normalFirst = 180.0...360.0
        /// The conditions were not right: it asks again after this much at the earliest.
        static let retry = 20.0...45.0
        /// The pointer is at least this far below the menu bar (points)…
        static let far: CGFloat = 200
        /// …and has not been near it for this long.
        static let quiet = 8.0
        /// Nobody there: from this many seconds without input the gap grows, up to four times, and after `away` it stays home.
        static let idle = 90.0
        static let away = 1800.0
        /// The rare outing: at most once in this many seconds, and then only by chance.
        static let rareEvery = 12 * 3600.0
        static let rareChance = 1.0 / 30
    }

    /// Why it does not go now.
    enum Refusal: String, Error, Sendable {
        case off, notDue, asleep, nobody, pointer, pressed, menu, busy, panel, hidden, presenting, tired
        /// Asleep or drowsy while somebody works at the Mac: it is woken and goes at the next look.
        case sleepy
    }

    /// What the world looks like at the moment it might go.
    struct Conditions: Equatable, Sendable {
        /// Points from the bar's lower edge down to the pointer (negative: in the bar).
        var pointerBelowBar: CGFloat = 1000
        /// Seconds since the pointer was last seen near the bar (infinity: never).
        var sinceNear = Double.infinity
        var pressed = false
        var menu = false
        /// A question, an error or a card is showing.
        var busy = false
        var panel = false
        /// Full screen, paused, behind the edge, already out.
        var hidden = false
        /// Somebody presents or shares the screen (`StrollPresence`): mirrored displays, a full-screen app in front that keeps
        /// the display awake, an app that shares or records the screen.
        var presenting = false
        /// The mascot is asleep or falling asleep. With somebody at the Mac (`idle` under `Limits.idle`) it is woken for the
        /// next look (`Refusal.sleepy`); its sleep clock counts only the terminal and the pointer near it.
        var asleep = false
        /// It has spent too much on drawing lately.
        var tired = false
        /// Seconds since the last keyboard or pointer input.
        var idle = 0.0
    }

    private(set) var enabled = false
    private(set) var energy = MascotEnergy.calm
    /// The earliest moment of the next outing when somebody is there.
    private(set) var due: Double
    private(set) var last: String?
    private(set) var lastRare: Double
    private(set) var count = 0
    private var gap: Double
    private var since: Double
    private var dice: MascotDice

    init(now: Double, seed: UInt64) {
        dice = MascotDice(seed: seed)
        gap = 0
        since = now
        due = now
        // The first rare one comes after an hour or a few at the earliest.
        lastRare = now - Limits.rareEvery + 3600 * Double.random(in: 1...4, using: &dice)
        gap = Double.random(in: Limits.first, using: &dice)
        due = now + gap
    }

    /// "Oyuncu" and "Normal" stroll, each at its own pace; Low Power Mode and Reduce Motion keep it home.
    mutating func configure(energy e: MascotEnergy, lowPower: Bool, reduceMotion: Bool, now: Double) {
        let on = e != .calm && !lowPower && !reduceMotion
        guard on != enabled || (on && e != energy) else { return }
        enabled = on
        energy = e
        if on { since = now; gap = Double.random(in: e == .playful ? Limits.first : Limits.normalFirst, using: &dice); due = now + gap }
    }

    /// Between two outings at this energy.
    var gaps: ClosedRange<Double> { energy == .playful ? Limits.gap : Limits.normalGap }

    /// Asked from its menu: an outing now, chosen the way the planner chooses (the rare one included); the next one on its own
    /// comes a whole gap after it is home again.
    mutating func pick(_ kind: MascotKind, now: Double) -> String? {
        guard !StrollBook.names(kind).isEmpty else { return nil }
        let name = choose(kind, now: now)
        last = name
        count += 1
        since = now + 3600
        return name
    }

    /// The gap grows while nobody is there.
    static func stretch(idle: Double) -> Double { 1 + min(3, max(0, idle - Limits.idle) / 400) }

    /// The brain is awake: is it time, and may it go? Returns the outing's name, or why not.
    mutating func consider(_ kind: MascotKind, now: Double, _ c: Conditions) -> Result<String, Refusal> {
        guard enabled, !StrollBook.names(kind).isEmpty else { return .failure(.off) }
        guard now >= since + gap * Self.stretch(idle: c.idle) else { return .failure(.notDue) }
        let refusal: Refusal? = c.asleep ? (c.idle < Limits.idle ? .sleepy : .asleep) : c.idle > Limits.away ? .nobody : c.presenting ? .presenting : c.hidden ? .hidden : c.panel ? .panel
            : c.busy ? .busy : c.pressed ? .pressed : c.menu ? .menu : c.pointerBelowBar < Limits.far || c.sinceNear < Limits.quiet ? .pointer : c.tired ? .tired : nil
        if let refusal {
            // Not now; a little later, at the brain's next appointment after that.
            since = now - gap * Self.stretch(idle: c.idle) + Double.random(in: Limits.retry, using: &dice)
            due = since + gap
            return .failure(refusal)
        }
        let name = choose(kind, now: now)
        last = name
        count += 1
        // Not again before it is back and the next gap has passed; `finished` sets the real start.
        since = now + 3600
        return .success(name)
    }

    /// It is home again (or never left).
    mutating func finished(now: Double) {
        since = now
        gap = Double.random(in: gaps, using: &dice)
        due = now + gap
    }

    private mutating func choose(_ kind: MascotKind, now: Double) -> String {
        if let rare = StrollBook.rare(kind), now - lastRare >= Limits.rareEvery, Double.random(in: 0..<1, using: &dice) < Limits.rareChance {
            lastRare = now
            return rare
        }
        let options = StrollBook.names(kind).filter { $0 != last }
        return options.randomElement(using: &dice) ?? StrollBook.names(kind)[0]
    }
}
