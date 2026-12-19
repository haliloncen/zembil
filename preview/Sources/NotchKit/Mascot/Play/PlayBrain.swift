import CoreGraphics
import Foundation

/// One thing a creature can do to the pointer.
struct PlayMove: Equatable, Sendable {
    var name: String
    /// How far the pointer may be from the creature's middle.
    var range: ClosedRange<CGFloat>
    /// It leaves its place for this.
    var leaves = false
}

enum PlayEnding: String, Equatable, Sendable {
    /// It has caught it often enough.
    case content
    /// It has played long enough.
    case worn
    /// It only ever got away from it: turns its back.
    case sulk
}

/// Decides what teasing leads to, one stage after the other: a look, bothered, away, play, enough. Pure: it knows no window and no
/// clock. The path reader tells it how much it is teased; it answers with orders, and whoever carries them out reports back.
struct PlayBrain: Sendable {
    enum Stage: String, Sendable { case calm, bothered, away, play, ending }

    /// How far it goes.
    enum Level: Int, Comparable, Sendable {
        /// It only looks (Reduce Motion).
        case glances
        /// Bothered and away (Low Power Mode, and characters that know no moves).
        case dodges
        /// Sakin: a longer tease, then a brief game in its place, never away from it, and not often.
        case reserved
        /// Plays, a little shorter and less often than Oyuncu (Normal).
        case short
        /// Everything (Oyuncu).
        case full
        static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    enum Order: Equatable, Sendable {
        case bother, dodge
        case move(PlayMove)
        case end(PlayEnding)
        /// Nobody teases it any more: back to its own life.
        case relax
    }

    /// The numbers that tell passing, teasing and play apart. A level is what `TeaseReader.level` says.
    enum Limits {
        static let bother = 2.7
        static let goesOn = 1.9
        static let over = 0.7
        /// It shows each stage for at least this long, so that every one is seen (2026-12-18 morning: 1.2 and 2.0 s before,
        /// with 2 and 3 touches; the owner found the answer too slow to come. 2026-12-18 evening: 0.7 and 1.2 s with 1 and 2
        /// touches still took too much work; now a deliberate tease of about a second gets it playing. What tells a passing
        /// pointer from a teasing one, `bother` and the path reader, stays as it was).
        static let botheredFor = 0.25, awayFor = 0.3
        /// Touches it takes to get from one stage to the next.
        static let touchesToDodge = 1, touchesToPlay = 1
        /// Without a new touch for this long nobody means it any more.
        static let patience = 1.6
        /// The pointer is out of its reach from here, or has rested for too long to be fun.
        static let reach: CGFloat = 160
        static let dull = 3.0
        /// Seconds between two moves.
        static let pause = 0.45...1.3
        /// Play ends after this long, or after this many catches; before that only a pointer that rests or leaves ends it
        /// (2026-12-18 evening, the owner: longer games; 15 to 24 s and 3 catches, 6 to 9 s and 1 catch before).
        static let playful = (seconds: 40.0...60.0, catches: 12), normal = (seconds: 25.0...35.0, catches: 8)
        /// Sakin: a longer tease (`awayFor`, `touches`), a brief game at home, and not more often than `again`.
        static let calm = (awayFor: 1.0, touches: 2, seconds: 8.0...12.0, catches: 3, again: 60.0)
        /// After that it leaves the pointer alone, however long one pokes: a breather, not a goodbye (60 to 120, 90 to 150 and
        /// 45 to 75 s before; the owner wants to play again soon).
        static let rest: (playful: ClosedRange<Double>, normal: ClosedRange<Double>, sulk: ClosedRange<Double>) = (15...25, 25...40, 20...35)
        /// Normal: not more often than this does teasing lead to play; until then it only gets away (300 s before). With the
        /// rest after a game it only matters for a game the pointer left early.
        static let normalAgain = 20.0
        /// How long it keeps hiding when it knows no game.
        static let hiding = 9.0
        /// A game the pointer left or stopped teasing ends with an ending (content or tired) once it has made this many moves;
        /// sooner it only relaxes, for `left` seconds.
        static let played = 2, left = 6.0
    }

    var moves: [PlayMove]
    private(set) var stage = Stage.calm
    private(set) var catches = 0
    /// It does something right now; the next order waits for `finished`.
    private(set) var isActing = false
    /// Until then it does not care.
    private(set) var restsUntil = -Double.infinity

    private var since = 0.0
    private var touchesThen = 0
    private var playUntil = 0.0
    private var nextMoveAt = 0.0
    private var lastMove = ""
    private var moved = 0
    private var playedAt = -Double.infinity
    /// Sakin's game: only moves that keep it in its place.
    private var homeOnly = false
    /// Asked to play from its menu: this game is at least a short one, whatever the energy says.
    private(set) var invited = false
    private var dice: MascotDice

    init(moves: [PlayMove], seed: UInt64) {
        self.moves = moves
        dice = MascotDice(seed: seed)
    }

    static func level(_ energy: MascotEnergy, lowPower: Bool, reduceMotion: Bool) -> Level {
        if reduceMotion { return .glances }
        if lowPower { return .dodges }
        switch energy {
        case .calm: return .reserved
        case .normal: return .short
        case .playful: return .full
        }
    }

    func isResting(_ now: Double) -> Bool { now < restsUntil }

    /// Looks at what the pointer did. `mayLeave`: nothing under way there that must not be covered.
    mutating func think(_ reader: TeaseReader, distance: CGFloat, level: Level, mayLeave: Bool = true, now: Double) -> Order? {
        let heat = reader.level(at: now), new = reader.touches - touchesThen
        let left = now - reader.lastTouch > Limits.patience && (heat < Limits.over || distance > 90)
        switch stage {
        case .calm:
            guard level > .glances, !isResting(now), heat >= Limits.bother else { return nil }
            enter(.bothered, reader, now)
            return .bother
        case .bothered:
            if left { return relax(now, rest: 2) }
            guard heat >= Limits.goesOn, now - since >= Limits.botheredFor, new >= Limits.touchesToDodge else { return nil }
            enter(.away, reader, now)
            return .dodge
        case .away:
            if left { return relax(now, rest: 4) }
            let plays = !moves.isEmpty && (level == .full || level == .short && now - playedAt > Limits.normalAgain
                || level == .reserved && now - playedAt > Limits.calm.again)
            if !plays {
                guard now - since >= Limits.hiding else { return nil }
                return end(.sulk, now)
            }
            let calm = level == .reserved
            guard heat >= Limits.goesOn, now - since >= (calm ? Limits.calm.awayFor : Limits.awayFor),
                  new >= (calm ? Limits.calm.touches : Limits.touchesToPlay) else { return nil }
            homeOnly = calm
            lastMove = ""
            moved = 0
            guard let m = pick(distance, mayLeave) else { return nil }
            enter(.play, reader, now)
            catches = 0
            playedAt = now
            playUntil = now + Double.random(in: Self.game(level).seconds, using: &dice)
            return begin(m)
        case .play:
            guard !isActing else { return nil }
            let level = invited ? max(level, .short) : level
            if level < .reserved { return relax(now, rest: 10) }
            if catches >= Self.game(level).catches { return end(.content, now) }
            if now >= playUntil { return end(.worn, now) }
            if distance > Limits.reach || now - reader.lastMove > Limits.dull {
                // The pointer has gone or rests: after a real game it says so the way it ends a game, else it just relaxes.
                guard now - since > 2, now > nextMoveAt + 1.5 else { return nil }
                return moved >= Limits.played ? end(catches > 0 ? .content : .worn, now) : relax(now, rest: Limits.left)
            }
            guard now >= nextMoveAt, let m = pick(distance, mayLeave) else { return nil }
            return begin(m)
        case .ending:
            return nil
        }
    }

    /// Asked to play (its menu): a game starts now, at least a short one, and the rest it was taking is over. The first move
    /// comes in a moment, when the pointer is within reach of one.
    mutating func invite(_ reader: TeaseReader, level: Level, now: Double) {
        enter(.play, reader, now)
        invited = true
        isActing = false
        catches = 0
        moved = 0
        playedAt = now
        restsUntil = -Double.infinity
        homeOnly = false
        lastMove = ""
        playUntil = now + Double.random(in: Self.game(max(level, .short)).seconds, using: &dice)
        nextMoveAt = now + 0.25
    }

    /// How long a game lasts at `level` and how many catches make it content.
    static func game(_ level: Level) -> (seconds: ClosedRange<Double>, catches: Int) {
        switch level {
        case .full: return Limits.playful
        case .short: return Limits.normal
        default: return (Limits.calm.seconds, Limits.calm.catches)
        }
    }

    /// When `think` wants to be asked again without a movement of the pointer. Nil while there is nothing to wait for.
    func nextLook(_ reader: TeaseReader, now: Double) -> Double? {
        switch stage {
        case .calm, .ending: return nil
        case .bothered, .away: return now + 0.15
        case .play: return isActing ? nil : max(now + 0.1, min(nextMoveAt, now + 0.5))
        }
    }

    /// The move is over and it is at home again.
    mutating func finished(caught: Bool, now: Double) {
        isActing = false
        if caught { catches += 1 }
        if stage == .ending {
            stage = .calm
            since = now
        } else {
            nextMoveAt = now + Double.random(in: Limits.pause, using: &dice)
        }
    }

    /// Something more important happened. It forgets the game; a short rest keeps it from starting over at once.
    mutating func interrupt(now: Double) {
        guard stage != .calm else { return }
        let played = stage == .play
        stage = .calm
        invited = false
        isActing = false
        restsUntil = max(restsUntil, now + (played ? 12 : 5))
    }

    // MARK: inside

    private mutating func enter(_ s: Stage, _ reader: TeaseReader, _ now: Double) {
        stage = s
        since = now
        touchesThen = reader.touches
    }

    private mutating func relax(_ now: Double, rest: Double) -> Order {
        stage = .calm
        invited = false
        isActing = false
        homeOnly = false
        restsUntil = now + rest
        return .relax
    }

    private mutating func end(_ e: PlayEnding, _ now: Double) -> Order {
        stage = .ending
        invited = false
        isActing = true
        let r = e == .sulk ? Limits.rest.sulk : playUntil - playedAt > Limits.normal.seconds.upperBound ? Limits.rest.playful : Limits.rest.normal
        restsUntil = now + Double.random(in: r, using: &dice)
        return .end(e)
    }

    private mutating func begin(_ m: PlayMove) -> Order {
        isActing = true
        lastMove = m.name
        moved += 1
        return .move(m)
    }

    /// Starts at home and gets bolder; never the same twice in a row: when only the last one fits, it waits a moment for
    /// the pointer to move.
    private mutating func pick(_ d: CGFloat, _ mayLeave: Bool) -> PlayMove? {
        let open = moves.filter { $0.range.contains(d) && (mayLeave && !homeOnly || !$0.leaves) && $0.name != lastMove }
        if moved == 0, let m = open.first(where: { !$0.leaves }) { return m }
        return open.randomElement(using: &dice)
    }
}
