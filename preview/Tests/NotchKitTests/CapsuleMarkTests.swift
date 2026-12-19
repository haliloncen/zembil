import AppKit
@testable import MarkKit
import Testing
@testable import NotchKit

/// The capsule's mark is a `MarkLayer` (feat/v2-busy) inside the capsule (feat/v2-capsule): one pop, every state.
@MainActor @Suite struct CapsuleMarkTests {
    private let shape = CapsuleShape(head: 160, body: 160, top: 0, bottom: 24, shoulder: 33)

    private func content(_ state: NotchState, progress: Double? = nil) -> CapsuleContent {
        var c = CapsuleContent()
        c.state = state
        c.progress = progress
        c.leads = state == .idle ? [] : ["pnpm test"]
        c.value = progress.map { .percent(Int(($0 * 100).rounded())) } ?? .none
        return c
    }

    @Test func theMarkPopsOnlyByItselfAndShowsEveryState() {
        let spinner = GlyphView.spinner, motion = CapsuleView.options.motion
        GlyphView.spinner = .normal
        CapsuleView.options.motion = false
        defer { GlyphView.spinner = spinner; CapsuleView.options.motion = motion }

        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 400, height: 120), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let capsule = CapsuleView(shape: shape)
        window.contentView?.addSubview(capsule)
        capsule.setLive(true)
        defer { capsule.stop() }
        let mark = capsule.mark

        func show(_ c: CapsuleContent) {
            let fit = CapsuleFit.make(c, height: 24, room: 260, mascot: true, measure: { s, _ in CGFloat(s.count) * 7 })
            capsule.show(c, fit, goal: shape, now: 0, animate: true)
        }
        /// The capsule's own spring sat on the view's layer, which is the `MarkLayer` itself.
        func ownPop() -> Bool { mark.layer?.animation(forKey: "pop") != nil }

        show(content(.busy))
        #expect(mark.window != nil && mark.shape == .working)
        show(content(.busy, progress: 0.66))
        #expect(mark.shape == .progress(0.66))
        #expect(!mark.isPopping && !ownPop()) // a ring that becomes a percentage does not pop

        for (state, sign) in [(NotchState.waiting, MarkShape.waiting), (.done, .done), (.failed, .failed)] {
            show(content(state))
            #expect(mark.shape == sign, "\(state)")
            #expect(mark.isPopping, "\(state): the new sign pops")
            #expect(!ownPop(), "\(state): only the mark's own pop")
        }

        // Back from idle the mark leaves and comes back with the state as it is now, without a change from the old one.
        show(content(.idle))
        #expect(mark.superview == nil)
        mark.layer?.sublayers?.forEach { $0.removeAllAnimations() }
        show(content(.waiting))
        #expect(mark.superview != nil && mark.shape == .waiting)
        #expect(!mark.isPopping && !ownPop())

        // Out of sight and back: the same.
        capsule.setLive(false)
        #expect(mark.superview == nil)
        show(content(.done))
        capsule.setLive(true)
        #expect(mark.shape == .done && !mark.isPopping && !ownPop())
    }

    /// A capsule in a window nobody sees, its mark live.
    private func live(_ start: CapsuleShape) -> (CapsuleView, NSWindow) {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 400, height: 120), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let capsule = CapsuleView(shape: start)
        window.contentView?.addSubview(capsule)
        capsule.setLive(true)
        return (capsule, window)
    }

    private func fit(_ c: CapsuleContent, mascot: Bool = true) -> CapsuleFit {
        CapsuleFit.make(c, height: 24, room: 260, mascot: mascot, measure: { s, _ in CGFloat(s.count) * 7 })
    }

    /// The capsule moves its clip and keeps the mark's own frame where it is (without a mascot the mark opens the line), a
    /// move the mark's view does not report: a standing ring is put back on whole pixels all the same, on the way and at rest.
    @Test func aStandingRingStaysOnWholePixelsWhileTheCapsuleSprings() {
        let motion = CapsuleView.options.motion
        CapsuleView.options.motion = false
        defer { CapsuleView.options.motion = motion }
        let narrow = CapsuleShape(head: 120, body: 120, top: 3, bottom: 27, shoulder: 33)
        let (capsule, window) = live(narrow)
        defer { capsule.stop(); window.close() }
        let c = content(.busy, progress: 0.66), f = fit(c, mascot: false)
        capsule.show(c, f, goal: narrow, now: 0, animate: false)
        guard let mark = capsule.mark.layer as? MarkLayer else { Issue.record("no mark"); return }
        // A display at 1x, where half a point is half a pixel: the capsule's usual home.
        mark.setScaleForTesting(1)
        let before = capsule.mark.frame
        func onPixels() -> Bool {
            guard let p = mark.ringPixelForTesting else { return false }
            return abs(p.x - p.x.rounded()) < 0.01 && abs(p.y - p.y.rounded()) < 0.01
        }
        #expect(onPixels())
        // The time or the count grew: the capsule widens on its spring, centred, so its left edge goes through fractions.
        var wide = narrow
        wide.head = 160
        wide.body = 160
        capsule.show(c, f, goal: wide, now: 1, animate: true)
        var steps = 0, off = 0
        while capsule.isMoving, steps < 400 {
            capsule.advance(1.0 / 120)
            steps += 1
            if !onPixels() { off += 1 }
        }
        #expect(capsule.mark.frame == before, "the mark's view did not move")
        #expect(steps > 5 && capsule.shape.width == 160)
        #expect(off == 0, "\(off) of \(steps) frames off the pixels")
        #expect(onPixels())
    }

    /// Reduce Motion: either the capsule fades as a whole and the mark changes unseen inside it, or the capsule changes in
    /// place and the mark cross-fades by itself (`MarkLayer`). Never both, never neither.
    @Test func withReduceMotionTheCapsuleOrTheMarkFadesNeverBoth() {
        let spinner = GlyphView.spinner, motion = CapsuleView.options.motion
        GlyphView.spinner = .still
        CapsuleView.options.motion = true
        defer { GlyphView.spinner = spinner; CapsuleView.options.motion = motion }
        let (capsule, window) = live(shape)
        defer { capsule.stop(); window.close() }
        let view = capsule.mark
        guard let mark = view.layer as? MarkLayer else { Issue.record("no mark"); return }

        var running = content(.busy)
        running.value = .running(since: 0)
        capsule.show(running, fit(running), goal: shape, now: 42, animate: false)
        #expect(view.shape == .working && view.window != nil)

        // The same words on the same shape, the comet becomes a percentage: the capsule stays, the ring cross-fades.
        let part = content(.busy, progress: 0.66)
        capsule.show(part, fit(part), goal: shape, now: 43, animate: true)
        #expect(!capsule.isMoving && capsule.alphaValue == 1)
        #expect(view.shape == .progress(0.66))
        #expect((mark.ringAnimationForTesting("cross") as? CABasicAnimation)?.keyPath == "contents")

        // A new state: the capsule fades out as it is, and the mark changes only once nobody can see it, with no fade of its own.
        mark.sublayers?.forEach { $0.removeAllAnimations() }
        let done = content(.done)
        capsule.show(done, fit(done), goal: shape, now: 44, animate: true)
        #expect(view.shape == .progress(0.66))
        var steps = 0, seenAt: CGFloat?
        while capsule.isMoving, steps < 200 {
            capsule.advance(1.0 / 120)
            steps += 1
            guard seenAt == nil, view.shape == .done else { continue }
            seenAt = capsule.alphaValue
            let moving = (mark.sublayers ?? []).flatMap { $0.animationKeys() ?? [] }
            #expect(moving.isEmpty, "the mark fades as well: \(moving)")
        }
        #expect((seenAt ?? 1) < 0.01)
        #expect(view.shape == .done && capsule.alphaValue == 1 && !capsule.isMoving)
    }
}
