import CoreGraphics
import Foundation

/// Everything between the pointer's path and what the creature does about it, without a window or a clock: the path reader,
/// the stages, and what stops them. Coordinates are points around the creature's home (the middle of where it rests on its
/// edge), y down; the tests feed it whole paths.
struct PlayDirector: Sendable {
    /// What keeps it from playing right now. Any of them ends what goes on and makes it forget what it has seen.
    struct Blocks: OptionSet, Sendable {
        let rawValue: Int
        init(rawValue: Int) { self.rawValue = rawValue }
        /// A mouse button is down: somebody drags, selects or clicks.
        static let pressed = Blocks(rawValue: 1)
        /// A question waits, or anything else the island has to say.
        static let busy = Blocks(rawValue: 2)
        /// The panel is open or opening.
        static let panel = Blocks(rawValue: 4)
        /// It is not to be seen: a full-screen app, locked, asleep, tucked away for another reason.
        static let hidden = Blocks(rawValue: 8)
        /// The pointer is over an open menu.
        static let menu = Blocks(rawValue: 16)
        /// The island shows running work in its ears (`.mini`), nothing more. Teasing does not turn into a game then; a game
        /// asked for from the menu goes on (2026-12-18: the owner works with a busy tab most of the day).
        static let working = Blocks(rawValue: 32)

        /// For the log: "panel, working".
        var names: String {
            // l10n-scan: off (log words, not UI)
            let all: [(Blocks, String)] = [(.pressed, "pressed"), (.busy, "busy"), (.panel, "panel"), (.hidden, "hidden"), (.menu, "menu"), (.working, "working")]
            return all.filter { contains($0.0) }.map(\.1).joined(separator: ", ")
            // l10n-scan: on
        }
    }

    enum Act: Equatable, Sendable {
        /// Leans or slides away from the pointer's side (-1 left, 1 right).
        case bother(side: CGFloat)
        /// Gets away: behind the edge, to the other side.
        case dodge(side: CGFloat)
        case move(PlayMove)
        case end(PlayEnding)
        /// Back to its own life, the way it likes.
        case relax
        /// Whatever it does, home now, fast: something more important came.
        case callBack
        /// A slow pointer rests on it (true) or has gone (false).
        case stroke(Bool)
    }

    private(set) var reader: TeaseReader
    private(set) var brain: PlayBrain
    var level: PlayBrain.Level
    /// For the log and the demo.
    private(set) var stage: PlayBrain.Stage = .calm
    /// What a game asked for from the menu does not mind while it lasts (its ending included): the island's running work,
    /// and for a creature in an ear the open panel. Empty at any other time.
    private(set) var forgiving: Blocks = []

    /// - Parameters:
    ///   - zone: what the creature covers at home, around its home
    init(zone: CGRect, moves: [PlayMove], level: PlayBrain.Level, seed: UInt64) {
        reader = TeaseReader(zones: [zone])
        brain = PlayBrain(moves: moves, seed: seed)
        self.level = level
    }

    var zone: CGRect { reader.zones[0] }
    var isActing: Bool { brain.isActing }

    /// Where it is now besides home (dodged, out playing): pokes there count as well.
    mutating func also(_ r: CGRect?) {
        let home = reader.zones[0]
        reader.zones = r.map { [home, $0] } ?? [home]
    }

    /// A new place: the island grew or the creature moved. What was seen around the old one does not count.
    mutating func move(zone: CGRect) {
        guard zone != reader.zones[0] else { return }
        reader.zones = [zone]
        reader.forget()
    }

    /// The pointer is at `p`. `mayLeave`: nothing lies between home and the pointer that must not be covered.
    mutating func see(_ p: CGPoint, at t: Double, blocks: Blocks = [], mayLeave: Bool = true) -> [Act] {
        if !blocks.subtracting(forgiving).isEmpty { return block(at: t) }
        let was = reader.isStroking
        reader.see(p, at: t)
        return acts(was, p, t, mayLeave)
    }

    /// Time passed without a movement.
    mutating func tick(at t: Double, blocks: Blocks = [], mayLeave: Bool = true) -> [Act] {
        if !blocks.subtracting(forgiving).isEmpty { return block(at: t) }
        guard let p = reader.last?.p else { return [] }
        let was = reader.isStroking
        reader.rest(at: t)
        return acts(was, p, t, mayLeave)
    }

    /// Asked to play from its menu, with the pointer at `p`: the game starts now. `forgiving`: what it does not mind until the
    /// game is over (`Blocks.working`, and `.panel` for a creature in an ear).
    mutating func invite(at t: Double, pointer p: CGPoint, forgiving: Blocks = []) {
        reader.invited(at: t, pointer: p)
        brain.invite(reader, level: level, now: t)
        stage = brain.stage
        self.forgiving = forgiving
    }

    /// When `tick` wants to be called without a movement. Nil: not before the pointer moves.
    func nextLook(_ now: Double) -> Double? {
        [reader.strokeDue, brain.nextLook(reader, now: now)].compactMap { $0 }.min()
    }

    /// The move (or the ending) is over, it is home.
    mutating func finished(caught: Bool, now: Double) {
        brain.finished(caught: caught, now: now)
        stage = brain.stage
        if stage == .calm { forgiving = [] }
    }

    /// Something more important happened (a state, the panel, settings). Returns what the creature must do about it.
    mutating func interrupt(now: Double) -> [Act] {
        let busy = brain.stage != .calm
        brain.interrupt(now: now)
        reader.forget()
        stage = .calm
        forgiving = []
        return busy ? [.callBack] : []
    }

    private mutating func block(at t: Double) -> [Act] {
        let stroked = reader.isStroking
        var out = interrupt(now: t)
        if stroked { out.insert(.stroke(false), at: 0) }
        return out
    }

    private mutating func acts(_ wasStroking: Bool, _ p: CGPoint, _ t: Double, _ mayLeave: Bool) -> [Act] {
        var out: [Act] = []
        if reader.isStroking != wasStroking { out.append(.stroke(reader.isStroking)) }
        let side: CGFloat = p.x < zone.midX ? -1 : 1
        let d = hypot(p.x - zone.midX, p.y - zone.midY)
        switch brain.think(reader, distance: d, level: level, mayLeave: mayLeave, now: t) {
        case .bother?: out.append(.bother(side: side))
        case .dodge?: out.append(.dodge(side: side))
        case .move(let m)?: out.append(.move(m))
        case .end(let e)?: out.append(.end(e))
        case .relax?: out.append(.relax)
        case nil: break
        }
        stage = brain.stage
        if stage == .calm { forgiving = [] }
        return out
    }
}
