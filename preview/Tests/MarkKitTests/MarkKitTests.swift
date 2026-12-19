import AppKit
import Testing
@testable import MarkKit

private let rate = 1 / MarkPace.normal.period

private func pixels(_ image: CGImage?) -> (n: Int, alpha: (Int, Int) -> Int) {
    guard let image, let data = image.dataProvider?.data, let p = CFDataGetBytePtr(data) else { return (0, { _, _ in 0 }) }
    let bytes = Array(UnsafeBufferPointer(start: p, count: CFDataGetLength(data))), n = image.width
    return (n, { x, y in Int(bytes[(y * n + x) * 4 + 3]) })
}

/// Alpha on the ring's middle line, `turn` clockwise from 12 o'clock.
private func light(_ image: CGImage?, _ turn: Double) -> Int {
    let (n, alpha) = pixels(image), r = RingArt.radius / 18 * Double(n)
    return alpha(Int(Double(n) / 2 + sin(turn * 2 * .pi) * r), Int(Double(n) / 2 - cos(turn * 2 * .pi) * r))
}

private func draw(_ pose: RingPose, _ n: Int = 72) -> CGImage? { RingArt.image(pose, pixels: n, ink: [1, 1, 1, 1]) }

@Suite struct RingArtTests {
    @Test func percentageStartsAtTwelveAndRunsClockwise() {
        let i = draw(.progress(0.25))
        #expect(light(i, 0.02) == 255)
        #expect(light(i, 0.23) == 255)
        #expect(abs(light(i, 0.5) - Int(255 * RingPose.trackAlpha)) <= 2)
        #expect(abs(light(i, 0.9) - Int(255 * RingPose.trackAlpha)) <= 2)
    }

    @Test func fullAndEmpty() {
        for t in stride(from: 0.01, to: 1, by: 0.07) { #expect(light(draw(.progress(1)), t) == 255) }
        #expect(light(draw(.progress(0)), 0) == 255)
        #expect(light(draw(.progress(0)), 0.5) < 80)
    }

    @Test func cometFadesBehindItsHead() {
        let i = draw(RingPose(head: 0.5, length: 0.7, comet: 1, track: 0))
        let tail = [0.5, 0.4, 0.3, 0.2, 0.1, 0.0].map { light(i, $0) }
        #expect(tail[0] == 255)
        #expect(zip(tail, tail.dropFirst()).allSatisfy { $0 > $1 })
        #expect(light(i, 0.65) == 0) // nothing in front of it
    }

    @Test func emptyInTheMiddleAndOutside() {
        for n in [13, 17, 18, 26, 34, 36] {
            let (size, alpha) = pixels(draw(.working(0.3), n))
            #expect(size == n)
            #expect(alpha(n / 2, n / 2) == 0)
            #expect(alpha(0, 0) == 0)
        }
    }

    @Test func inkColoursAndDims() {
        let i = RingArt.image(.progress(1), pixels: 72, ink: [0, 0, 0, 0.5])
        #expect(abs(light(i, 0.3) - 128) <= 1)
    }
}

@Suite struct RingFlowTests {
    private let frame = 1.0 / 60

    /// No picture may be further from the one before than the fastest movement allows.
    private func check(_ changes: [(at: Double, goal: RingGoal)], from: RingGoal, phase: Double, forward: Bool = true) {
        var flow = RingFlow(from), last: RingPose?
        for k in 0..<240 {
            let t = Double(k) * frame, p = phase + t * rate
            for c in changes where abs(c.at - t) < frame / 2 {
                let before = flow.pose(at: t, phase: p)
                flow.go(to: c.goal, at: t, phase: p, rate: rate)
                let after = flow.pose(at: t, phase: p)
                // The very same picture at the moment of the change.
                #expect(abs(sin(.pi * (after.head - before.head))) < 1e-9)
                for i in 1...3 { #expect(abs(after.v[i] - before.v[i]) < 1e-9) }
                last = after
            }
            let now = flow.pose(at: t, phase: p)
            if let last {
                #expect(abs(now.head - last.head) < 0.085)
                if forward { #expect(now.head - last.head > -0.004) }
                #expect(abs(now.v.y - last.v.y) < 0.085)
                #expect(abs(now.comet - last.comet) < 0.12)
            }
            last = now
        }
        #expect(flow.isSettled(at: 240 * frame))
    }

    @Test(arguments: Array(stride(from: 0.0, to: 1, by: 0.09))) func everyChangeIsSmooth(_ phase: Double) {
        check([(1, .progress(0.12))], from: .working, phase: phase)
        check([(1, .progress(0.95))], from: .working, phase: phase)
        check([(1, .working)], from: .progress(0.66), phase: phase)
        check([(1, .working)], from: .progress(0), phase: phase)
    }

    @Test(arguments: Array(stride(from: 0.0, to: 1, by: 0.13))) func canBeInterrupted(_ phase: Double) {
        check([(1, .progress(0.12)), (1.15, .progress(0.5)), (1.3, .working), (1.4, .progress(0.9))], from: .working, phase: phase, forward: false)
    }

    @Test func percentageKeepsItsStartWhileItGlides() {
        var f = RingFlow(.progress(0.1))
        f.go(to: .progress(0.7), at: 0, phase: 0, rate: rate)
        for k in 0..<40 {
            let p = f.pose(at: Double(k) * frame, phase: 0)
            #expect(abs(p.head - p.length) < 1e-9)
            #expect(p.comet == 0)
        }
        #expect(f.pose(at: 0.65, phase: 0) == .progress(0.7))
    }

    @Test func aStepDoesNotProlongAMovement() {
        var f = RingFlow(.progress(0.1))
        f.go(to: .progress(0.3), at: 0, phase: 0, rate: rate)
        for k in 1...30 { f.step(to: 0.3 + Double(k) / 100); #expect(f.began == 0) }
        #expect(f.isSettled(at: 0.5))
        #expect(f.pose(at: 0.5, phase: 0) == .progress(0.6))
    }

    @Test func theCometBreathesButNeverStops() {
        let speeds = stride(from: 0.0, to: 1, by: 0.01).map { p in (RingPose.working(p + 0.001).head - RingPose.working(p).head) / 0.001 }
        #expect(speeds.min()! > 0.5)
        #expect(speeds.max()! < 1.5)
        #expect(abs(RingPose.working(1).head - RingPose.working(0).head - 1) < 1e-9)
        let lengths = stride(from: 0.0, to: 1, by: 0.01).map { RingPose.working($0).length }
        #expect(lengths.max()! < 0.87 && lengths.min()! > 0.5) // head and tail never touch
    }
}

@Suite struct LinkHandoverTests {
    @Test func aSlowerRateStartsALinkOfItsOwn() {
        var h = LinkHandover(), t = 0.0
        h.want(60, atPicture: true)
        #expect(h.rate == 60 && h.next == nil)
        for _ in 0..<3 {
            let draws = h.tick(at: t, ofNext: false)
            #expect(draws)
            t += 1.0 / 60
        }
        h.want(12, atPicture: true)
        #expect(h.rate == 60 && h.next == 12 && h.drawRate == 12)
        // The old link goes on, but draws only at the new rate…
        let old = h.tick(at: t, ofNext: false)
        #expect(!old)
        // …until the new one ticks: it draws and takes over.
        let new = h.tick(at: t + 1.0 / 120, ofNext: true)
        #expect(new)
        #expect(h.rate == 12 && h.next == nil)
    }

    @Test func fasterRatesAndSmallStepsGoToTheRunningLink() {
        var h = LinkHandover()
        h.want(12, atPicture: true)
        h.want(60, atPicture: true)
        #expect(h.rate == 60 && h.next == nil)
        h.want(15, atPicture: true)
        h.want(20, atPicture: true)
        #expect(h.rate == 60 && h.next == 20)
        h.want(60, atPicture: true)
        #expect(h.rate == 60 && h.next == nil)
        // The breathing comet: 24, 20, 15, 12, 10 and back.
        var b = LinkHandover()
        for r: Float in [24, 20, 15, 12, 10, 12, 15, 20, 24] {
            b.want(r, atPicture: true)
            #expect(b.rate == r && b.next == nil)
        }
        // Between two pictures a small step waits for the next one; a change that begins does not.
        b.want(20, atPicture: false)
        #expect(b.rate == 24 && b.next == nil)
        b.want(60, atPicture: false)
        #expect(b.rate == 60 && b.next == nil)
        b.want(15, atPicture: false)
        #expect(b.rate == 60 && b.next == 15)
    }

    @Test func neverTwoPicturesOfOneMoment() {
        var h = LinkHandover()
        h.want(60, atPicture: true)
        let first = h.tick(at: 1, ofNext: false)
        h.want(15, atPicture: true)
        let second = h.tick(at: 1, ofNext: true)
        #expect(first && !second)
        #expect(h.rate == 15 && h.next == nil)
    }

    /// Display links on a 120 Hz display as measured (busy.md): a link started while another one runs ticks after one to
    /// five refreshes (`startDelay`), then every period; a running link that gets a new rate ticks at the next slot of
    /// it. The rate is asked for after every picture and, as by scrolling, at every refresh between.
    @Test(arguments: [1, 2, 5]) func noPauseWhenTheRateChanges(startDelay: Int) {
        struct Link { var rate: Int, next: Int }
        func slot(after k: Int, rate: Int) -> Int { let p = 120 / rate; return (k / p + 1) * p }
        // Changes at 60 pictures a second, the comet breathing between 10 and 24 in between.
        let script: [(from: Int, rate: Int)] = [(0, 60), (60, 12), (108, 15), (132, 20), (156, 24), (180, 60), (228, 20), (240, 15),
                                                (264, 12), (300, 10), (348, 60), (396, 15), (432, 24), (456, 12), (520, 60), (521, 12)]
        func wanted(at k: Int) -> Int { script.last { k >= $0.from }!.rate }
        var h = LinkHandover(), running: Link?, starting: Link?, pictures: [Int] = []
        for k in 0..<600 {
            var drew = false
            if let r = running, r.next == k {
                if h.tick(at: Double(k) / 120, ofNext: false) { pictures.append(k); drew = true }
                running?.next += 120 / r.rate
            }
            if var s = starting, s.next == k {
                if h.tick(at: Double(k) / 120, ofNext: true) { pictures.append(k); drew = true }
                s.next += 120 / s.rate
                running = s
                starting = nil
            }
            h.want(Float(wanted(at: k)), atPicture: drew)
            let rate = Int(h.rate)
            if running == nil || running!.rate != rate { running = Link(rate: rate, next: slot(after: k, rate: rate)) }
            if let n = h.next.map(Int.init) {
                if starting?.rate != n { starting = Link(rate: n, next: k + startDelay) }
            } else {
                starting = nil
            }
        }
        #expect(pictures.count > 60)
        for (a, b) in zip(pictures, pictures.dropFirst()) {
            // No longer than a period of the slowest rate wanted since shortly before the last picture, and two refreshes
            // (a faster rate asked for between two pictures).
            let slowest = (max(0, a - 12)...b).map(wanted(at:)).min()!
            #expect(b > a)
            #expect(b - a <= 120 / slowest + 2, "pictures at \(a) and \(b)")
        }
    }
}

@MainActor @Suite(.serialized) struct MarkLayerTests {
    private let colors = MarkColors(ink: .white, waiting: .orange, done: .green, failed: .red, onWaiting: .black, onDone: .black, onFailed: .white)

    @Test func unseenMarksDoNotTick() {
        let m = MarkLayer(side: 18), view = NSView(frame: CGRect(x: 0, y: 0, width: 18, height: 18))
        m.view = view
        m.show(.working, colors: colors)
        #expect(MarkClock.shared.ticking.isEmpty)
        #expect(m.visibleScreen == nil)
        let r = m.wantedRate(at: CACurrentMediaTime(), pace: .normal)
        #expect(r > 0 && r <= MarkPace.normal.turning)
    }

    @Test func picturesFollowTheSpeed() {
        let pace = MarkPace.normal
        for (scale, hz) in [(1.0, 60), (2.0, 120), (2.0, 60)] {
            let m = MarkLayer(side: 17)
            m.setScaleForTesting(scale)
            var rates: [Float] = []
            for p in stride(from: 0.0, to: 1, by: 0.02) {
                let speed = m.headSpeed(phase: p, pace: pace), rate = pace.rate(forPixelsPerSecond: speed, hz: hz)
                rates.append(rate)
                #expect(MarkPace.rates(upTo: hz).contains(rate))
                #expect(hz % Int(rate) == 0)
                #expect(speed / Double(rate) <= pace.step + 1e-9 || rate == pace.turning)
            }
            #expect(rates.min()! < rates.max()!) // it breathes
            if scale == 1 { #expect(rates.max()! <= 20) }
        }
    }

    @Test func standingMarksWantNothing() {
        let m = MarkLayer(side: 18)
        for s in [MarkShape.prompt, .progress(0.4), .waiting, .done, .failed] {
            m.show(s, colors: colors)
            #expect(m.wantedRate(at: CACurrentMediaTime() + 2, pace: .normal) == 0)
        }
    }

    @Test func aPauseKeepsTheAngle() {
        let clock = MarkClock.shared
        clock.setPhaseForTesting(0.3)
        #expect(clock.phase(at: CACurrentMediaTime() + 100) == 0.3)
    }

    @Test func stillPaceDrawsTheSamePlaceAtAnyTime() {
        let clock = MarkClock.shared
        clock.paceForTesting = .reducedMotionLowPower
        defer { clock.paceForTesting = nil }
        let m = MarkLayer(side: 18)
        m.show(.working, colors: colors)
        #expect(m.wantedRate(at: CACurrentMediaTime(), pace: clock.pace) == 0)
        clock.setPhaseForTesting(0.1)
        m.redraw(at: 0)
        let a = m.ringImageForTesting
        clock.setPhaseForTesting(0.6)
        m.redraw(at: 0)
        #expect(a != nil && a?.dataProvider?.data == m.ringImageForTesting?.dataProvider?.data)
    }

    @Test func aRoundLaterTheSamePictureComesFromTheCache() {
        let clock = MarkClock.shared
        clock.paceForTesting = .normal
        defer { clock.paceForTesting = nil }
        let m = MarkLayer(side: 17)
        m.show(.working, colors: colors)
        clock.setPhaseForTesting(0.3)
        m.redraw(at: 0)
        let a = m.ringImageForTesting
        for p in [1.3, 7.3] {
            clock.setPhaseForTesting(p)
            m.redraw(at: 0)
            #expect(a != nil && a === m.ringImageForTesting)
        }
        clock.setPhaseForTesting(0.4)
        m.redraw(at: 0)
        #expect(a !== m.ringImageForTesting)
    }

    private func window(_ view: NSView) -> NSWindow {
        let w = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 240, height: 60), styleMask: .borderless, backing: .buffered, defer: true)
        w.isReleasedWhenClosed = false
        w.contentView?.addSubview(view)
        return w
    }

    @Test func aStandingRingStaysOnWholePixelsWhenItsViewMoves() {
        let cell = NSView(frame: CGRect(x: 40, y: 10, width: 120, height: 36))
        cell.wantsLayer = true
        let w = window(cell)
        let m = MarkLayer(side: 18)
        cell.layer?.addSublayer(m)
        m.position = CGPoint(x: 18, y: 18)
        m.view = cell
        m.show(.progress(0.66), colors: colors)
        func onPixels() -> Bool {
            guard let p = m.ringPixelForTesting else { return false }
            return abs(p.x - p.x.rounded()) < 0.01 && abs(p.y - p.y.rounded()) < 0.01
        }
        #expect(onPixels())
        // A tab scrolled by a trackpad moves by fractions of a point.
        for dx in [0.3, 0.25, 0.4, -0.15] {
            cell.setFrameOrigin(CGPoint(x: cell.frame.minX + dx, y: cell.frame.minY + dx / 2))
            #expect(onPixels(), "after \(dx)")
        }
        _ = w
    }

    @Test func reduceMotionCrossFadesAlsoRightAfterTakingOver() {
        let clock = MarkClock.shared
        clock.paceForTesting = .reducedMotion
        defer { clock.paceForTesting = nil }
        let view = NSView(frame: CGRect(x: 0, y: 0, width: 17, height: 17))
        let w = window(view)
        // The island puts a new mark where the old one was and lets it take over (`GlyphView`).
        let old = MarkLayer(side: 17), new = MarkLayer(side: 17)
        old.view = view
        old.show(.working, colors: colors)
        new.view = view
        new.adopt(old)
        let adopted = new.ringImageForTesting
        new.show(.progress(0.66), colors: colors)
        let fade = new.ringAnimationForTesting("cross") as? CABasicAnimation
        #expect(adopted != nil)
        #expect(fade?.keyPath == "contents")
        #expect((fade?.fromValue as AnyObject?) === adopted)
        #expect(new.ringImageForTesting !== adopted)
        _ = w
    }

    @Test func takesOverWhatItReplaces() {
        let old = MarkLayer(side: 14), new = MarkLayer(side: 27)
        old.show(.progress(0.4), colors: colors)
        new.show(.done, colors: colors)
        new.adopt(old)
        #expect(new.shape == .progress(0.4))
        new.show(.done, colors: colors)
        #expect(new.shape == .done)
    }

    @Test func menuPictureIsTheStillComet() {
        let n = 36
        let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: 0, y: CGFloat(n))
        c.scaleBy(x: 2, y: -2) // as in a flipped NSImage
        MarkLayer.draw(.working, colors: colors, in: c, rect: CGRect(x: 0, y: 0, width: 18, height: 18))
        let drawn = c.makeImage(), want = RingArt.image(.still, pixels: n, ink: [1, 1, 1, 1])
        for t in stride(from: 0.0, to: 1, by: 0.05) { #expect(abs(light(drawn, t) - light(want, t)) <= 3) }
    }
}
