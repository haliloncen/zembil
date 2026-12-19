import CoreGraphics
import Foundation

/// Every creature's outings, put together from parts with places and lengths drawn anew each time. Pure.
enum StrollBook {
    /// The ordinary outings, and the rare one (once in a day or so).
    static func names(_ kind: MascotKind) -> [String] {
        switch kind {
        case .cat: return ["tunnel", "patrol", "tail", "balance", "stretch"]
        case .bat: return ["climb", "loop", "glide", "flight"]
        case .flame: return ["hops", "peek", "dance"]
        case .zembil: return ["swing", "ball", "twirl"]
        default: return []
        }
    }

    static func rare(_ kind: MascotKind) -> String? {
        switch kind {
        case .cat: return "wheel"
        case .bat: return "giant"
        case .flame: return "firework"
        case .zembil: return "market"
        default: return nil
        }
    }

    static func all(_ kind: MascotKind) -> [String] { names(kind) + (rare(kind).map { [$0] } ?? []) }

    /// Units per second on the ground; inside the housing it goes faster, nobody sees it there.
    static func speed(_ kind: MascotKind, _ gait: StrollGait) -> CGFloat {
        switch gait {
        case .walk: return 24
        case .trot: return 46
        case .run: return 150
        case .sneak: return 13
        case .roll: return 95
        case .hop: return 34
        case .climb: return 22
        case .fly: return 95
        case .glide: return 70
        case .swing: return 42
        case .twirl: return 30
        }
    }

    static func make(_ name: String, _ kind: MascotKind, _ track: StrollTrack, _ dice: inout MascotDice) -> StrollOuting? {
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &dice) }
        func x(_ range: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: range, using: &dice) }
        func coin() -> Bool { Bool.random(using: &dice) }
        // Where it stays a while: the far end under the housing (the bat), else at home.
        let far = track.far.map { x($0.lowerBound...(($0.lowerBound + $0.upperBound) / 2)) }
        let rest = far ?? 0
        // Where it turns round after the housing, over the first status items; it does not stay there.
        let turn = track.turn.map { x($0.lowerBound...(($0.lowerBound + $0.upperBound) / 2)) }
        // A short way out and back where it cannot rest anywhere but home.
        let out = coin() ? track.right * 0.7 : track.left * 0.7
        /// To where it may stay: the far rest, or through the housing and round, or out and back, home again.
        func there(_ g: StrollGait, _ k: CGFloat = 1) -> [StrollPart] {
            if rest != 0 { return [.go(rest, g)] }
            if let turn { return [.go(turn, g), .go(0, g)] }
            return [.go(out * k, g), .go(0, g)]
        }
        var p: [StrollPart]
        var rare = false
        switch (kind, name) {
        case (.cat, "tunnel"):
            p = there(.walk) + [.act(.look, r(0.9, 1.5)), .act(.wash, r(2.0, 3.0))]
            if coin() { p.append(.act(.look, r(0.5, 0.9))) }
            p.append(.go(0, coin() ? .walk : .trot))
        case (.cat, "patrol"):
            p = [.go(track.left + x(4...10), .walk), .go((far ?? turn).map { min(track.right - 4, $0 + x(50...80)) } ?? track.right - 6, .trot),
                 .go(rest, far == nil ? .trot : .walk), .act(.sit, r(1.4, 2.4)), .go(0, .trot)]
        case (.cat, "tail"):
            p = there(.trot, 0.5) + [.go(rest, .walk), .act(.look, r(0.5, 0.8)), .act(.chase, r(2.0, 2.8)), .act(.dizzy, r(0.9, 1.3)), .go(0, .walk)]
        case (.cat, "balance"):
            // Slowly along the very edge, but only where it may stay: a far rest, else its own ear after a way through the housing.
            if let edge = track.far {
                p = [.go(edge.lowerBound, .walk), .go(edge.upperBound, .sneak)]
            } else if track.housing != nil {
                p = there(.walk) + [.go(StrollTrack.ear.lowerBound + 3, .trot), .go(StrollTrack.ear.upperBound - 3, .sneak)]
            } else {
                p = [.go(0, .walk), .go(out * 0.5, .sneak)]
            }
            p += [.go(rest, .trot), .act(.stretch, r(1.6, 2.1)), .go(0, .walk)]
        case (.cat, "stretch"):
            p = there(.walk) + [.act(.stretch, r(1.6, 2.2)), .act(.sit, r(1.0, 1.6)), .act(coin() ? .wash : .look, r(1.2, 1.8)), .go(0, .walk)]
        case (.cat, "wheel"):
            rare = true
            p = there(.trot, 0.4) + [.act(.chase, r(1.2, 1.6)), .go(track.right - 6, .roll), .go(0, .roll), .act(.dizzy, r(1.4, 1.8))]

        case (.bat, "climb"):
            p = there(.climb, 0.5) + [.act(.look, r(1.0, 1.6)), .act(.wrap, r(1.6, 2.4)), .act(.look, r(0.6, 1.0)), .go(0, .climb)]
        case (.bat, "loop"):
            let v = coin() ? x(-26...(-14)) : x(14...26), to = track.mayRest(v) ? v : 0
            p = [.go(to, .climb), .act(.look, r(0.6, 1.0)), .act(.loop, r(1.6, 1.9)), .act(.look, r(0.6, 1.0)), .act(.loop, r(1.5, 1.8)),
                 .act(.wrap, r(1.0, 1.4)), .go(0, .climb)]
        case (.bat, "glide"):
            // From one end of its branch to the other on spread wings, and home hand over hand.
            let other = track.mayRest(-rest) ? -rest : 0
            p = there(.glide) + [.act(.look, r(0.8, 1.4)), .go(other, .glide), .act(.look, r(0.6, 1.0)), .act(.wrap, r(1.0, 1.4)), .go(0, .climb)]
        case (.bat, "flight"):
            // Across to the other end of the housing, a rest there, and back.
            let side: CGFloat = coin() ? 1 : -1, span = max(0, min(-track.left, track.right) - 46)
            let to = track.mayRest(-side * span) ? -side * span : 0
            p = [.go(side * span * 0.5, .climb), .go(to == 0 ? -side * span : to, .fly)] + (to == 0 ? [.go(0, .fly)] : [])
            p += [.act(.look, r(0.6, 1.0)), .act(.wrap, r(1.0, 1.5)), .go(0, .climb)]
        case (.bat, "giant"):
            // Under the far end of the housing, where the bar has nothing: round and round the branch (over the top it is
            // behind the edge), and off home through the air.
            rare = true
            let spot = far ?? 0
            p = [.go(spot, .climb), .act(.look, r(0.5, 0.8)), .act(.giant, r(4.6, 5.2)), .go(0, .fly), .act(.wrap, r(1.2, 1.6)), .act(.look, r(0.6, 0.9))]

        case (.flame, "hops"):
            p = there(.hop) + [.act(.dance, r(1.6, 2.4)), .go(0, .hop)]
        case (.flame, "peek"):
            // A peek over the menus, a spark at home, a peek into the housing, a little dance.
            let edge = track.housing.map { $0.lowerBound - 4 } ?? out * 0.3
            p = [.go(track.left + x(4...10), .hop), .act(.look, r(0.5, 0.7)), .go(0, .hop), .act(.spark, r(1.0, 1.4)),
                 .go(edge, .hop), .act(.look, r(0.6, 0.9)), .go(0, .hop), .act(.dance, r(1.0, 1.4))]
        case (.flame, "dance"):
            p = there(.hop, 0.6) + [.act(.spark, r(1.0, 1.4)), .act(.dance, r(2.0, 2.8)), .go(0, .hop)]
        case (.flame, "firework"):
            rare = true
            p = there(.hop, 0.6) + [.act(.burst, r(3.0, 3.4)), .go(0, .hop)]

        case (.zembil, "swing"):
            p = there(.swing) + [.act(.look, r(1.0, 1.6)), .go(0, .swing)]
        case (.zembil, "ball"):
            p = there(.swing, 0.5) + [.act(.ball, r(3.2, 4.2)), .go(0, .swing)]
        case (.zembil, "twirl"):
            p = [.go((far ?? turn).map { min(track.right - 6, $0 + x(20...40)) } ?? out, .twirl), .act(.look, r(0.6, 1.0)), .go(rest, .swing), .go(0, .swing)]
        case (.zembil, "market"):
            // Let down below the bar like a basket from a balcony, and up again with bread and a leek.
            rare = true
            p = [.act(.look, r(1.0, 1.4)), .act(.lower, r(5.8, 6.4)), .act(.look, r(1.2, 1.6))]
        default:
            return nil
        }
        // Never beyond the ends of its stretch.
        p = p.map { if case .go(let to, let g) = $0 { return .go(min(track.right, max(track.left, to)), g) }; return $0 }
        return StrollOuting(name: name, parts: p, rare: rare)
    }
}
