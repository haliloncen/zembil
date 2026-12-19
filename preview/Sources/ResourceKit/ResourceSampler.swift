import Foundation

/// Looks on its own queue, as often as somebody can see the result.
public final class ResourceSampler: @unchecked Sendable {
    public enum Pace: Sendable, Equatable {
        /// Nothing runs.
        case off
        /// The gauges on the tabs.
        case icons
        /// An open card.
        case card

        var seconds: Double? {
            switch self {
            case .off: nil
            case .icons: 5
            case .card: 1
            }
        }
    }

    /// Called on the main thread after every look.
    @MainActor public var onSample: (([String: TabUse]) -> Void)?

    // l10n-scan: off (a queue's id, not UI)
    private let queue = DispatchQueue(label: "works.halil.terminal.resources", qos: .utility)
    // l10n-scan: on
    private let tracker: ResourceTracker
    // Below: only on `queue`.
    private var timer: (any DispatchSourceTimer)?
    private var tabs: [TabRoots] = []
    private var pace = Pace.off
    private var looked: DispatchTime?
    /// The first look only notes the totals; the second one, soon after, has the first numbers.
    private var isSecond = false

    public init(source: any ResourceSource = SystemSource()) { tracker = ResourceTracker(source: source) }

    public func watch(_ tabs: [TabRoots]) {
        queue.async { [self] in
            guard tabs != self.tabs else { return }
            let isNew = !Set(tabs.map(\.id)).isSubset(of: Set(self.tabs.map(\.id)))
            self.tabs = tabs
            if isNew, pace != .off { arm(after: 0.5) }
        }
    }

    public func setPace(_ new: Pace) {
        queue.async { [self] in
            guard new != pace else { return }
            let wasOff = pace == .off
            pace = new
            guard let seconds = new.seconds else {
                timer?.cancel()
                timer = nil
                return
            }
            if wasOff { isSecond = true; arm(after: 0); return }
            let since = looked.map { Double(DispatchTime.now().uptimeNanoseconds - $0.uptimeNanoseconds) / 1e9 } ?? seconds
            arm(after: max(0, seconds - since))
        }
    }

    private func arm(after seconds: Double) {
        timer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: queue)
        // The system may bundle the five-second looks with other work; the first numbers are wanted on time.
        t.schedule(deadline: .now() + seconds, leeway: .milliseconds(seconds >= 2 ? 500 : 50))
        t.setEventHandler { [weak self] in self?.look() }
        timer = t
        t.resume()
    }

    private func look() {
        guard let seconds = pace.seconds else { return }
        let uses = tracker.sample(tabs)
        looked = .now()
        arm(after: isSecond ? 0.8 : seconds)
        isSecond = false
        DispatchQueue.main.async { MainActor.assumeIsolated { self.onSample?(uses) } }
    }
}

/// Why a panel that is shown is seen by nobody. Each reason ends on its own: screens that wake behind the lock are still unseen.
public struct Unseen: Sendable, Equatable {
    public enum Reason: Sendable, Hashable {
        case screensAsleep, locked, otherUser
    }

    public private(set) var reasons: Set<Reason> = []
    public var isEmpty: Bool { reasons.isEmpty }

    public init() {}

    public mutating func set(_ reason: Reason, _ on: Bool) {
        if on { reasons.insert(reason) } else { reasons.remove(reason) }
    }
}
