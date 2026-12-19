import AppKit
import QuartzCore

/// Independent witness of one opening or closing. It uses only public API of the panel, so the same file measures
/// the code before and after a change: a display link of the screen (not of our view), the panel's progress at every
/// callback, and what the main run loop was busy with.
@MainActor
final class FrameWatch: NSObject {
    struct Busy {
        var start: CFTimeInterval
        var commitStart: CFTimeInterval
        var end: CFTimeInterval
    }

    private var link: CADisplayLink?
    private var command: CFTimeInterval = 0
    /// When Core Animation had committed a new position of the sheet, ms since the command.
    private var commits: [Double] = []
    private var committed = -1.0
    private var label = ""
    private var stamps: [(stamp: CFTimeInterval, target: CFTimeInterval, called: CFTimeInterval, progress: Double)] = []
    private var settledFrames = 0
    private var progress: () -> Double = { 0 }
    private var isDone: () -> Bool = { true }
    private var extra: () -> String = { "" }
    var log: (String) -> Void = { print($0) }

    // Main run loop: awake → commit → asleep.
    private var observers: [CFRunLoopObserver] = []
    private var awake: CFTimeInterval = 0
    private var commitStart: CFTimeInterval = 0
    private var busy: [Busy] = []

    /// Call right before the command. `expected` is the frame time of the display the panel opens on.
    func arm(_ label: String, screen: NSScreen, progress: @escaping () -> Double, isDone: @escaping () -> Bool, extra: @escaping () -> String) {
        link?.invalidate()
        self.label = label
        self.progress = progress
        self.isDone = isDone
        self.extra = extra
        stamps = []
        busy = []
        settledFrames = 0
        command = CACurrentMediaTime()
        commits = []
        committed = progress()
        awake = command
        installObservers()
        let l = screen.displayLink(target: self, selector: #selector(tick(_:)))
        let fps = Float(screen.maximumFramesPerSecond)
        l.preferredFrameRateRange = CAFrameRateRange(minimum: min(80, fps), maximum: fps, preferred: fps)
        l.add(to: .main, forMode: .common)
        link = l
        expected = 1 / Double(max(1, screen.maximumFramesPerSecond))
    }

    private var expected = 1.0 / 120

    @objc private func tick(_ l: CADisplayLink) {
        stamps.append((l.timestamp, l.targetTimestamp, CACurrentMediaTime(), progress()))
        settledFrames = isDone() ? settledFrames + 1 : 0
        if settledFrames > 6 || stamps.count > 400 {
            l.invalidate()
            link = nil
            DispatchQueue.main.async { self.report() }
        }
    }

    private func installObservers() {
        guard observers.isEmpty else { return }
        let wake = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.afterWaiting.rawValue, true, -3_000_000) { [unowned self] _, _ in
            MainActor.assumeIsolated { awake = CACurrentMediaTime() }
        }
        // Core Animation commits in a before-waiting observer of order 2,000,000.
        let before = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, 1_999_000) { [unowned self] _, _ in
            MainActor.assumeIsolated { commitStart = CACurrentMediaTime() }
        }
        let after = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, 3_000_000) { [unowned self] _, _ in
            MainActor.assumeIsolated {
                let now = CACurrentMediaTime()
                if link != nil, progress() != committed {
                    committed = progress()
                    commits.append(((now - command) * 10000).rounded() / 10)
                }
                if link != nil { busy.append(Busy(start: awake, commitStart: commitStart, end: now)) }
            }
        }
        for observer in [wake, before, after].compactMap({ $0 }) {
            CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
            observers.append(observer)
        }
    }

    private func report() {
        guard let first = stamps.first else { return }
        func ms(_ t: CFTimeInterval) -> Double { ((t - command) * 10000).rounded() / 10 }
        // The frame that shows a progress value is the one the callback computed it for, at the latest.
        let moving = stamps.firstIndex { $0.progress > 0.0001 && $0.progress < 0.9999 }
        var late: [[Double]] = [] // [ms since the command, interval ms, progress]
        var longest = 0.0
        for i in stamps.indices.dropFirst() {
            let gap = stamps[i].stamp - stamps[i - 1].stamp
            longest = max(longest, gap)
            if gap > expected * 1.5 { late.append([ms(stamps[i].stamp), (gap * 10000).rounded() / 10, (stamps[i].progress * 1000).rounded() / 1000]) }
        }
        let lateMoving = moving.map { m in late.filter { $0[0] >= ms(stamps[m].stamp) - 0.1 } } ?? []
        // Callbacks that started after their own frame's deadline, whether or not the link skipped.
        let slow = busy.filter { $0.end - $0.start > 0.004 }.map { b in
            "\(ms(b.start))+\(((b.end - b.start) * 10000).rounded() / 10)(commit \(((b.end - b.commitStart) * 10000).rounded() / 10))"
        }
        let json: [String: Any] = [
            "label": label, "machSeconds": command, "commits": commits, "stamps": stamps.map { ms($0.stamp) }, "frames": stamps.count, "firstCallMs": ms(first.called),
            "firstMoveMs": moving.map { ms(stamps[$0].target) } ?? -1,
            "late": late, "lateMoving": lateMoving.count, "longestMs": (longest * 10000).rounded() / 10,
            "busy": slow, "extra": extra(),
        ]
        let data = (try? JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])) ?? Data()
        log("watch " + String(decoding: data, as: UTF8.self))
    }
}
