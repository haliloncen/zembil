import Foundation

/// What the character is in between gestures.
enum MascotMood: String, CaseIterable, Sendable {
    case idle, drowsy, asleep
    case busy, waiting
    /// Short: both fall back to idle after a few seconds.
    case done, failed
}

/// Everything a character can do. The scheduler names them, each character acts them in its own way.
enum MascotGesture: Equatable, Sendable {
    // Idle life
    case blink, doubleBlink
    /// Looks somewhere and stays; the next gesture (usually a blink) brings the eyes back. -1...1.
    case glance(x: Double, y: Double)
    case lookAround
    case fidget
    case stretch, yawn
    /// The character's own tricks, 0...3.
    case trick(Int)
    // Sleep
    case dozeOff, breathe, dream, wake
    // Pointer
    case pet, petMore
    // Status
    case work, alert, nudge, joy, dismay
    /// The panel opened; it came out from behind the notch.
    case hello, arrive

    var isReaction: Bool {
        switch self {
        case .pet, .petMore, .alert, .joy, .dismay, .wake, .hello, .arrive: return true
        default: return false
        }
    }

    /// The other way round, for the demo: every gesture that needs no argument, `trick0`…`trick3`, `left`, `right`.
    static func named(_ s: String) -> MascotGesture? {
        let plain: [MascotGesture] = [.blink, .doubleBlink, .lookAround, .fidget, .stretch, .yawn, .dozeOff, .breathe, .dream, .wake, .pet, .petMore,
                                      .work, .alert, .nudge, .joy, .dismay, .hello, .arrive] + (0..<MascotMoves.trickCount).map { .trick($0) }
        if s == "left" { return .glance(x: -1, y: 0) }
        if s == "right" { return .glance(x: 1, y: 0) }
        return plain.first { $0.name == s }
    }

    /// For the log and the contact sheet.
    var name: String {
        switch self {
        // l10n-scan: off (a debug description, not UI)
        case .glance(let x, let y): return String(format: "glance(%.1f,%.1f)", x, y)
        // l10n-scan: on
        case .trick(let i): return "trick\(i)"
        default: return "\(self)"
        }
    }
}

/// Poses and movements of every character: pure data, so the scheduler's budget and the tests need no window.
enum MascotMoves {
    static let trickCount = 4

    // MARK: moods

    static func pose(_ mood: MascotMood, _ kind: MascotKind) -> MascotPose {
        if kind == .zembil { return ZembilMoves.pose(mood) }
        if kind == .flame { return FlameMoves.pose(mood) }
        if kind == .bat { return BatMoves.pose(mood) }
        let idle = MascotPose([.smile: 0.8])
        switch mood {
        case .idle:
            return kind == .cat ? idle.with([.tail: 10, .curl: -24]) : idle
        case .drowsy:
            var p = idle.with([.open: 0.5, .squash: -0.05, .smile: 0.3, .lookY: 0.35])
            if kind == .cat { p = p.with([.y: 1, .sad: 0.85, .open: 0.62, .earL: -9, .earR: -9]) } // lids that hang at the outer corners: sleepy, not cross
            return p
        case .asleep:
            var p = idle.with([.open: 0, .sleep: 1, .smile: 0.3])
            switch kind {
            case .cat: p = p.with([.rot: -5, .tail: 2, .curl: -8])
            default: break
            }
            return p
        case .busy:
            // A ball of wool to play with, a paw on it, ears up.
            if kind == .cat { return idle.with([.goods: 1, .armL: -4.0, .x: 1.8, .y: -0.8, .rot: -4, .wide: 0.8, .open: 1.06, .lookX: -0.85, .lookY: 0.75, .earL: -5, .earR: -9, .tail: -30, .curl: 46]) }
            // It watches the ring on the other side of the camera.
            return idle.with([.lookX: 0.85, .lookY: 0.05, .smile: 0.5])
        case .waiting:
            var p = idle.with([.wide: 1, .open: 1.12, .lookY: 0.25, .smile: 0.2, .tint: 1, .squash: 0.06])
            switch kind {
            case .cat: p = p.with([.wing: 1, .y: -1.6, .rot: 3, .earL: -6, .earR: -6, .tail: -34, .curl: 60])
            case .drop: p = p.with([.reach: 2.2])
            case .cursor, .bat, .zembil, .flame: break
            }
            return p
        case .done:
            if kind == .cat { return idle.with([.wing: 1, .kick: 1, .open: 0, .joy: 1, .mouth: 0.5, .smile: 1, .y: -1.2, .tail: -20, .curl: 60]) }
            return idle.with([.smile: 1, .tint: 0.85])
        case .failed:
            var p = idle.with([.sad: 1, .smile: -1, .lookY: 0.5, .squash: -0.10, .tint: 0.9])
            if kind == .cat { p = p.with([.y: 1.6, .rot: -3, .earL: 10, .earR: 10, .tail: 4, .curl: -6]) }
            if kind == .drop { p = p.with([.reach: 1.5]) }
            return p
        }
    }

    // MARK: movements

    /// Where a character is before it appears: behind the camera, or pulled up above the edge.
    static func entrance(_ mood: MascotMood, _ kind: MascotKind) -> MascotPose {
        kind == .zembil ? pose(mood, kind).with([.reach: ZembilMoves.away]) : pose(mood, kind).with([.x: 32])
    }

    static func script(_ g: MascotGesture, _ kind: MascotKind, mood: MascotMood = .idle) -> MascotScript {
        if kind == .zembil { return ZembilMoves.script(g, mood: mood) }
        if kind == .flame { return FlameMoves.script(g, mood: mood) }
        if kind == .bat { return BatMoves.script(g, mood: mood) }
        var s = MascotScript()
        switch g {
        case .blink:
            blink(&s, 0)
        case .doubleBlink:
            blink(&s, 0)
            blink(&s, 0.22)
        case .glance(let x, let y):
            // A lid dips while the eyes jump; the head follows a little.
            s.at(0, [.open: 0.25], r: 0.06)
            s.at(0.05, [.lookX: x, .lookY: y])
            s.at(0.09, [.open: 1.04])
            turn(&s, 0.06, x, kind)
        case .lookAround:
            s.at(0, [.open: 0.3], r: 0.06)
            s.at(0.05, [.lookX: -0.95, .lookY: -0.1])
            s.at(0.10, [.open: nil])
            turn(&s, 0.08, -1, kind)
            s.at(1.05, [.open: 0.3], r: 0.06)
            s.at(1.10, [.lookX: 0.95, .lookY: 0.1])
            s.at(1.15, [.open: nil])
            turn(&s, 1.12, 1, kind)
            s.at(2.1, [.open: 0], r: 0.06)
            s.at(2.15, [.lookX: nil, .lookY: nil])
            s.at(2.20, [.open: nil])
            turn(&s, 2.15, 0, kind)
        case .fidget: fidget(&s, kind)
        case .stretch: stretch(&s, kind)
        case .yawn: yawn(&s, kind, 0)
        case .trick(let i): trick(&s, i, kind)
        case .dozeOff:
            yawn(&s, kind, 0)
            s.at(1.5, [.open: 0.45], r: 0.4)
            s.at(2.5, [.open: 0.7], r: 0.2)
            s.at(2.9, [.open: 0.2], r: 0.5)
        case .breathe:
            s.rate = 12
            s.at(0, [.squash: kind == .drop || kind == .cursor ? 0.13 : 0.055], r: 0.95, d: 1)
            s.at(1.0, [.squash: nil], r: 1.2, d: 1)
        case .dream:
            s.rate = 15
            s.effect(0.1, .zz, seconds: 2.4)
            s.at(0, [.squash: kind == .drop || kind == .cursor ? 0.13 : 0.055], r: 0.95, d: 1)
            s.at(1.0, [.squash: nil], r: 1.2, d: 1)
            if kind == .cat { s.at(1.5, [.earR: -16]); s.at(1.62, [.earR: nil]) }
        case .wake: wake(&s, kind)
        case .pet: pet(&s, kind, first: true)
        case .petMore: pet(&s, kind, first: false)
        case .work: work(&s, kind)
        case .alert: alert(&s, kind, big: true)
        case .nudge: alert(&s, kind, big: false)
        case .joy: joy(&s, kind)
        case .dismay: dismay(&s, kind)
        case .hello:
            s.rate = 60
            s.at(0, [.lookY: 0.9, .squash: -0.10])
            s.at(0.10, [.squash: 0.12, .y: kind == .cursor ? -2.5 : 0.5])
            s.at(0.22, [.y: nil, .squash: -0.04])
            s.at(0.34, [.squash: nil])
            if kind == .cat { s.at(0.1, [.earL: -10, .earR: -10]); s.at(0.5, [.earL: nil, .earR: nil]) }
            s.at(1.1, [.open: 0], r: 0.06)
            s.at(1.18, [.open: nil, .lookY: nil])
        case .arrive:
            // From behind the camera housing, running, with a skid at the end.
            s.rate = 60
            s.at(0, [.lookX: -1, .x: nil], r: 0.34, d: 0.62)
            s.at(0, [.rot: -12, .lean: 8])
            s.at(0.20, [.rot: 7, .lean: -4, .squash: -0.10])
            s.at(0.36, [.rot: nil, .lean: nil, .squash: nil])
            s.at(0.75, [.open: 0], r: 0.06)
            s.at(0.83, [.open: nil, .lookX: nil])
        }
        return s
    }

    private static func blink(_ s: inout MascotScript, _ t: Double) {
        s.at(t, [.open: 0], r: 0.055)
        s.at(t + 0.075, [.open: nil])
    }

    /// The body goes a little where the eyes went.
    private static func turn(_ s: inout MascotScript, _ t: Double, _ x: Double, _ kind: MascotKind) {
        if x == 0 { s.at(t, [.lean: nil, .x: nil, .rot: nil, .earL: nil, .earR: nil]); return }
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor: s.at(t, [.lean: -x * 2.6, .x: x * 0.7])
        case .cat: s.at(t, [.rot: x * 3.5, (x > 0 ? MascotChannel.earL : .earR): -8])
        case .drop: s.at(t, [.rot: -x * 5])
        case .flame: break // FlameMoves
        case .bat: break // BatMoves
        }
    }

    private static func fidget(_ s: inout MascotScript, _ kind: MascotKind) {
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            s.at(0, [.squash: -0.12])
            s.at(0.10, [.squash: 0.08])
            s.at(0.20, [.squash: nil])
        case .cat:
            s.at(0, [.earR: -20]); s.at(0.09, [.earR: 6]); s.at(0.18, [.earR: -14]); s.at(0.27, [.earR: nil])
            s.at(0.1, [.tail: 34], r: 0.34); s.at(0.45, [.tail: nil])
        case .bat: break
        case .drop:
            s.at(0, [.squash: -0.10], r: 0.22, d: 0.22)
            s.at(0.10, [.squash: nil], r: 0.24, d: 0.22)
        case .flame: break // FlameMoves
        }
    }

    private static func stretch(_ s: inout MascotScript, _ kind: MascotKind) {
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            // Block -> beam -> block.
            s.at(0, [.squash: -0.20, .open: 0.5])
            s.at(0.20, [.squash: 0.34, .open: 0, .joy: 0.6, .y: -0.5], r: 0.30, d: 0.7)
            s.at(0.70, [.lean: 3]); s.at(0.82, [.lean: -2])
            s.at(0.95, [.squash: -0.14, .lean: nil, .y: nil], r: 0.16)
            s.at(1.08, [.squash: nil, .open: nil, .joy: nil])
        case .cat:
            s.at(0, [.y: -1.6, .open: 0.6])
            s.at(0.18, [.y: 2.2, .armL: 6.2, .armR: 6.2, .open: 0, .joy: 0.4, .earL: 12, .earR: 12, .squash: -0.10], r: 0.36, d: 0.75)
            s.at(0.30, [.tail: -40, .curl: 40])
            s.at(0.85, [.armL: 7.2]); s.at(1.0, [.armR: 7.2, .armL: 5.5])
            s.at(1.25, [.y: nil, .armL: nil, .armR: nil, .earL: nil, .earR: nil, .squash: nil, .tail: nil, .curl: nil])
            s.at(1.40, [.open: nil, .joy: nil])
        case .bat: break
        case .drop:
            s.at(0, [.reach: -2.2, .squash: -0.08])
            s.at(0.18, [.reach: 5.2, .squash: 0.10, .open: 0.0, .joy: 0.5], r: 0.55, d: 0.8)
            s.at(0.95, [.reach: -2.8, .squash: -0.20], r: 0.16, d: 0.6)
            s.at(1.07, [.reach: nil, .squash: nil], r: 0.26, d: 0.28)
            s.at(1.10, [.open: 1.1, .joy: nil]); s.at(1.5, [.open: nil])
        case .flame: break // FlameMoves
        }
    }

    private static func yawn(_ s: inout MascotScript, _ kind: MascotKind, _ t: Double) {
        s.at(t, [.open: 0.7, .squash: -0.04])
        s.at(t + 0.18, [.mouth: 1, .open: 0, .joy: 0.35, .squash: 0.09, .y: kind == .cursor ? -0.4 : nil], r: 0.34, d: 0.85)
        if kind == .cat { s.at(t + 0.18, [.earL: 16, .earR: 16, .rot: -4]) }
        s.at(t + 0.95, [.mouth: nil, .squash: nil, .y: nil, .rot: nil, .earL: nil, .earR: nil, .wing: nil], r: 0.22)
        s.at(t + 1.10, [.open: 0.8, .joy: nil])
        s.at(t + 1.30, [.open: nil])
    }

    private static func trick(_ s: inout MascotScript, _ i: Int, _ kind: MascotKind) {
        switch (kind, i % trickCount) {
        case (.zembil, _): break // ZembilMoves
        // Types three marks, looks at them, runs back over them.
        case (.cursor, 0): type(&s, 0)
        // A hop for no reason.
        case (.cursor, 1):
            hop(&s, 0, 4.4, kind)
        // Tips over to read the screen below.
        case (.cursor, 2):
            s.at(0, [.rot: -4])
            s.at(0.12, [.rot: 13, .lookX: 0.5, .lookY: 0.9, .wide: 0.6], r: 0.34, d: 0.5)
            s.at(1.2, [.rot: nil, .lookX: nil, .lookY: nil, .wide: nil])
            blink(&s, 1.18)
        // Bounces to a beat.
        case (.cursor, _):
            for k in 0..<4 {
                let t = Double(k) * 0.30
                s.at(t, [.squash: -0.14, .lean: k % 2 == 0 ? 4 : -4, .joy: 1, .open: 0])
                s.at(t + 0.14, [.squash: 0.10])
            }
            s.at(1.2, [.squash: nil, .lean: nil, .joy: nil, .open: nil])

        // Tail up, slow wave.
        case (.cat, 0):
            s.at(0, [.tail: 62, .curl: 10], r: 0.5); s.at(0.35, [.lookX: 0.7, .lookY: 0.8, .rot: 3])
            s.at(0.50, [.tail: -38, .curl: -50], r: 0.5); s.at(1.0, [.tail: 50, .curl: 20], r: 0.5)
            s.at(1.45, [.tail: nil, .curl: nil, .lookX: nil, .lookY: nil, .rot: nil])
        // Washes a paw.
        case (.cat, 1):
            s.at(0, [.armL: -8.5, .rot: -9, .open: 0, .joy: 0.3, .lookX: -0.5], r: 0.24)
            for k in 0..<3 {
                let t = 0.28 + Double(k) * 0.26
                s.at(t, [.mouth: 0.35, .y: 1.0, .armL: -7.2]); s.at(t + 0.13, [.mouth: 0, .y: 0, .armL: -9])
            }
            s.at(1.15, [.armL: nil, .rot: nil, .open: nil, .joy: nil, .lookX: nil, .mouth: nil, .y: nil])
        // Something moved down there: peers over the edge and pats at it.
        case (.cat, 2):
            s.at(0, [.y: 1.8, .lookY: 1, .wide: 1, .earL: -8, .earR: -8])
            s.at(0.45, [.armR: -5]); s.at(0.58, [.armR: 6.5], r: 0.10); s.at(0.70, [.armR: -4]); s.at(0.84, [.armR: 6.5], r: 0.10)
            s.at(1.05, [.armR: nil, .y: nil, .earL: nil, .earR: nil]); s.at(1.3, [.lookY: nil, .wide: nil])
            blink(&s, 1.3)
        // Slow blink, the cat's way to say it likes you.
        case (.cat, _):
            s.at(0, [.open: 0.45, .rot: 4], r: 0.35); s.at(0.4, [.open: 0, .joy: 0.8], r: 0.2)
            s.at(1.1, [.open: nil, .joy: nil, .rot: nil], r: 0.3)
            s.at(0.6, [.tail: 30]); s.at(0.9, [.tail: nil])


        // Lets a small drop fall and watches it.
        case (.drop, 0):
            s.effect(0, .trail, seconds: 1.15)
            s.at(0, [.reach: 1.6, .lookY: 0.9], r: 0.4); s.at(0.46, [.reach: -1.8, .squash: -0.10], r: 0.14)
            s.at(0.58, [.reach: nil, .squash: nil], r: 0.26, d: 0.3); s.at(1.2, [.lookY: nil])
        // Sways like a lantern.
        case (.drop, 1):
            s.at(0, [.rot: -15], r: 0.5); s.at(0.34, [.rot: 15], r: 0.6, d: 0.5); s.at(0.8, [.rot: -9], r: 0.6, d: 0.5)
            s.at(1.15, [.rot: nil], r: 0.55, d: 0.35)
            s.at(0.1, [.joy: 1, .open: 0]); s.at(1.2, [.joy: nil, .open: nil])
        // Bubbles rise inside; it hiccups.
        case (.drop, 2):
            s.effect(0, .bubble, seconds: 1.5)
            s.at(0.1, [.lookY: -0.8]); s.at(0.75, [.squash: 0.14, .open: 1.25], r: 0.10); s.at(0.86, [.squash: nil, .open: nil], r: 0.22, d: 0.3)
            s.at(1.2, [.lookY: nil])
        // Yo-yo.
        case (.drop, _):
            s.at(0, [.reach: -2.5, .squash: -0.12]); s.at(0.14, [.reach: 6, .squash: 0.16, .wide: 1], r: 0.22, d: 0.5)
            s.at(0.42, [.reach: -2.5, .squash: -0.16], r: 0.20, d: 0.5); s.at(0.60, [.reach: 3.5, .squash: 0.08], r: 0.22, d: 0.5)
            s.at(0.82, [.reach: nil, .squash: nil, .wide: nil], r: 0.26, d: 0.35)
        case (.flame, _): break // FlameMoves
        case (.bat, _): break // BatMoves
        }
    }

    private static func type(_ s: inout MascotScript, _ t: Double) {
        s.effect(t + 0.05, .trail, seconds: 1.9)
        s.at(t, [.x: -5.5, .lookX: -0.8, .lookY: 0.7, .lean: 4], r: 0.16)
        for k in 0..<3 {
            let u = t + 0.24 + Double(k) * 0.40
            s.at(u, [.squash: -0.13, .lean: -3], r: 0.09)
            s.at(u + 0.09, [.squash: 0.06, .x: -2.0 + Double(k) * 3.4, .lean: 0], r: 0.13, d: 0.7)
        }
        s.at(t + 1.45, [.lookX: -1, .lookY: 0.5])
        s.at(t + 1.70, [.lean: 7, .x: 0, .squash: nil], r: 0.22, d: 0.6)
        s.at(t + 1.90, [.lean: nil, .lookX: nil, .lookY: nil])
        blink(&s, t + 1.86)
    }

    private static func hop(_ s: inout MascotScript, _ t: Double, _ height: Double, _ kind: MascotKind) {
        s.at(t, [.squash: -0.24], r: 0.13, d: 0.7)
        s.at(t + 0.12, [.squash: 0.15, .y: -height], r: 0.19, d: 0.8)
        s.at(t + 0.27, [.y: 0], r: 0.17, d: 1)
        s.at(t + 0.36, [.squash: -0.22], r: 0.10, d: 0.6)
        s.at(t + 0.45, [.squash: nil, .y: nil])
    }

    private static func wake(_ s: inout MascotScript, _ kind: MascotKind) {
        s.rate = 60
        s.at(0, [.open: 1.2, .wide: 1, .squash: 0.18], r: 0.14)
        s.at(0.20, [.open: 0], r: 0.05); s.at(0.28, [.open: 1.1])
        // Shakes the sleep off.
        for (k, a) in [7.0, -7, 5, -3].enumerated() { s.at(0.40 + Double(k) * 0.085, [.rot: a], r: 0.12, d: 0.7) }
        s.at(0.46, [.squash: -0.05])
        s.at(0.76, [.rot: nil, .squash: nil, .wide: nil, .open: nil])
    }

    private static func pet(_ s: inout MascotScript, _ kind: MascotKind, first: Bool) {
        s.rate = first ? 60 : 30
        s.at(0, [.open: 0, .joy: 1, .smile: 1, .lookY: -0.4])
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            for k in 0..<3 { s.at(Double(k) * 0.24, [.squash: 0.09, .lean: k % 2 == 0 ? -3.5 : 3.5]); s.at(Double(k) * 0.24 + 0.12, [.squash: -0.06]) }
            s.at(0.75, [.squash: nil, .lean: nil])
        case .cat:
            s.at(0, [.y: -2.2, .rot: 7, .earL: 10, .earR: 14, .tail: 46], r: 0.26)
            s.at(0.35, [.rot: -6, .tail: -20], r: 0.3); s.at(0.70, [.rot: 6, .tail: 40], r: 0.3)
            s.effect(0.1, .bubble, seconds: 1.3)
        case .bat: break
        case .drop:
            s.at(0, [.squash: -0.12, .reach: -1.5]); s.at(0.14, [.squash: 0.12], r: 0.2, d: 0.25)
            s.at(0.45, [.squash: -0.08]); s.at(0.58, [.squash: nil, .reach: nil], r: 0.22, d: 0.25)
            s.effect(0.1, .bubble, seconds: 1.3)
        case .flame: break // FlameMoves
        }
        s.at(1.15, [.open: nil, .joy: nil, .smile: nil, .lookY: nil, .rot: nil, .y: nil, .earL: nil, .earR: nil, .tail: nil, .wing: nil])
    }

    private static func work(_ s: inout MascotScript, _ kind: MascotKind) {
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            type(&s, 0)
        case .cat:
            // Crouches, pats the ball; it flies up, turns over, bounces and is caught.
            s.at(0, [.wide: 1, .y: 1.2, .squash: -0.07, .tail: 26])
            s.at(0.26, [.armL: -7, .tail: -34], r: 0.11); s.at(0.38, [.armL: 2], r: 0.09)
            s.effect(0.36, .turn, seconds: 0.95)
            s.at(0.42, [.lookY: -0.55, .rot: 3, .y: -2.2, .squash: 0.06], r: 0.18)
            s.at(0.84, [.lookY: nil, .rot: nil, .y: 0.4, .squash: nil], r: 0.20)
            s.at(1.02, [.armL: -6.5], r: 0.12); s.at(1.20, [.armL: nil, .y: nil, .wide: nil, .tail: nil])
        case .bat: break
        case .drop:
            s.effect(0, .bubble, seconds: 1.4)
            for k in 0..<3 { s.at(Double(k) * 0.4, [.reach: 2.2, .squash: 0.08], r: 0.26); s.at(Double(k) * 0.4 + 0.2, [.reach: -0.8, .squash: -0.08], r: 0.24) }
            s.at(1.2, [.reach: nil, .squash: nil])
        case .flame: break // FlameMoves
        }
    }

    private static func alert(_ s: inout MascotScript, _ kind: MascotKind, big: Bool) {
        s.rate = big ? 60 : 30
        s.at(0, [.open: 1.2, .wide: 1])
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            hop(&s, 0, big ? 4.8 : 3.4, kind)
            if big { hop(&s, 0.50, 3.6, kind) }
            s.at(big ? 0.95 : 0.5, [.rot: 8]); s.at(big ? 1.35 : 0.9, [.rot: nil])
        case .cat:
            // Up comes the paw and waves.
            s.at(0, [.y: 0.6, .wing: big ? 0 : 0.7, .squash: -0.06], r: 0.14)
            s.at(0.12, [.y: -3.0, .wing: 1.06, .squash: 0.08, .rot: 5], r: 0.22, d: 0.6)
            for k in 0..<(big ? 3 : 2) { let t = 0.30 + Double(k) * 0.24; s.at(t, [.flap: 17], r: 0.20, d: 0.7); s.at(t + 0.12, [.flap: -15], r: 0.20, d: 0.7) }
            s.at(big ? 1.04 : 0.80, [.flap: nil], r: 0.24, d: 0.5)
            s.at(big ? 1.04 : 0.80, [.wing: nil, .rot: nil, .y: nil, .squash: nil])
        case .bat: break
        case .drop:
            s.at(0, [.reach: -2.2, .squash: -0.14]); s.at(0.13, [.reach: big ? 6.5 : 4.5, .squash: 0.14], r: 0.2, d: 0.42)
            if big { s.at(0.50, [.reach: -2, .squash: -0.14], r: 0.16); s.at(0.64, [.reach: 5, .squash: 0.1], r: 0.2, d: 0.42) }
            s.at(big ? 1.0 : 0.55, [.reach: nil, .squash: nil], r: 0.26, d: 0.35)
        case .flame: break // FlameMoves
        }
        s.at(big ? 1.35 : 0.9, [.open: nil, .wide: nil])
    }

    private static func joy(_ s: inout MascotScript, _ kind: MascotKind) {
        s.rate = 60
        s.effect(0.16, .spark, seconds: 0.85)
        s.at(0.10, [.open: 0, .joy: 1, .smile: 1])
        switch kind {
        case .zembil: break // ZembilMoves
        case .cursor:
            hop(&s, 0, 4.8, kind); s.at(0.14, [.rot: -9]); s.at(0.34, [.rot: 0])
            hop(&s, 0.50, 3.8, kind); s.at(0.64, [.rot: 9]); s.at(0.84, [.rot: nil])
        case .cat:
            // Throws both paws up, twice.
            for t in [0.0, 0.46] {
                s.at(t, [.y: 1.4, .squash: -0.12, .wing: t == 0 ? 0 : 0.6, .kick: t == 0 ? 0 : 0.6, .mouth: 0.2], r: 0.13)
                s.at(t + 0.13, [.y: -4.2, .squash: 0.10, .wing: 1.08, .kick: 1.08, .mouth: 0.8, .tail: 50], r: 0.19, d: 0.7)
                s.at(t + 0.31, [.y: 0, .squash: -0.05, .tail: -20], r: 0.17)
            }
            s.at(0.94, [.y: nil, .squash: nil, .wing: nil, .kick: nil, .mouth: nil, .tail: nil])
        case .bat: break
        case .drop:
            s.at(0, [.reach: -3, .squash: -0.2]); s.at(0.14, [.reach: 4, .squash: 0.16, .rot: -10], r: 0.19, d: 0.5)
            s.at(0.36, [.reach: -3, .squash: -0.18, .rot: 10], r: 0.18, d: 0.5); s.at(0.56, [.reach: 3, .squash: 0.1, .rot: -6], r: 0.2, d: 0.5)
            s.at(0.8, [.reach: nil, .squash: nil, .rot: nil], r: 0.26, d: 0.35)
            s.effect(0.1, .bubble, seconds: 1.2)
        case .flame: break // FlameMoves
        }
        s.at(1.5, [.open: nil, .joy: nil, .smile: nil])
    }

    private static func dismay(_ s: inout MascotScript, _ kind: MascotKind) {
        s.rate = 60
        // A jolt, then everything sinks.
        s.at(0, [.squash: 0.20, .wide: 1, .open: 1.25, .sad: 0], r: 0.10)
        for (k, x) in [1.8, -1.8, 1.2, -0.8].enumerated() { s.at(0.12 + Double(k) * 0.07, [.x: x], r: 0.09, d: 0.8) }
        s.at(0.42, [.x: nil, .wide: 0, .open: 0.8, .sad: 1, .squash: -0.20], r: 0.28, d: 0.7)
        s.at(0.95, [.squash: nil])
        s.at(0.5, [.rot: -7], r: 0.4)
        s.at(1.1, [.open: 0], r: 0.08); s.at(1.22, [.open: 0.8])
        s.at(1.7, [.rot: nil, .open: nil, .sad: nil, .wide: nil])
        switch kind {
        case .zembil: break // ZembilMoves
        case .cat: s.at(0.42, [.earL: 14, .earR: 14, .tail: 0, .curl: 0]); s.at(1.7, [.earL: nil, .earR: nil, .tail: nil, .curl: nil])
        case .drop: s.effect(0.5, .trail, seconds: 1.2)
        default: break
        }
    }
}
