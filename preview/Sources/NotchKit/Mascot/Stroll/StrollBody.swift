import CoreGraphics
import Foundation

/// A creature out for a stroll along the menu bar. Pure: the stage gives it time and draws what it has become. Units are its
/// own, the origin is the middle of the edge it lives on (its home), y down.
protocol StrollBody: Sendable {
    /// Takes over from the figure at home, in the pose it has there.
    init(pose: MascotPose, track: StrollTrack, seed: UInt64)
    mutating func begin(_ outing: StrollOuting)
    /// Whatever it does, it goes home now. `hurry`: the pointer comes, a menu opens, news: by the quickest way, out of sight
    /// as soon as it can.
    mutating func comeHome(hurry: Bool)
    mutating func step(_ dt: Double)
    /// In its place, nothing under way.
    var isHome: Bool { get }
    /// The face and everything the figure at home knows, for going back.
    var pose: MascotPose { get }
    /// For the log.
    var doing: String { get }
    /// The middle of the body, for the tests.
    var position: CGPoint { get }
    /// Drawn steps a second it needs right now: 30 walking, 60 for jumps and flight, 0 while nobody can see it.
    var rate: Int { get }
    var hurrying: Bool { get }
}

enum StrollCast {
    static func body(_ kind: MascotKind, pose: MascotPose, track: StrollTrack, seed: UInt64) -> (any StrollBody)? {
        switch kind {
        case .cat: return CatWalker(pose: pose, track: track, seed: seed)
        case .bat: return BatStroller(pose: pose, track: track, seed: seed)
        case .flame: return FlameHopper(pose: pose, track: track, seed: seed)
        case .zembil: return BasketSwinger(pose: pose, track: track, seed: seed)
        default: return nil
        }
    }

    static func canStroll(_ kind: MascotKind) -> Bool { !StrollBook.names(kind).isEmpty }
}

/// One step of a body that goes from part to part. Shared by every creature.
struct StrollQueue: Equatable, Sendable {
    var parts: [StrollPart] = []
    var hurry = false

    mutating func next() -> StrollPart? { parts.isEmpty ? nil : parts.removeFirst() }
}

func smooth(_ u: CGFloat) -> CGFloat { let t = clamp(u); return t * t * (3 - 2 * t) }
