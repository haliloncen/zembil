import Foundation

/// The router with a player and a clock: the app hands it moments, it plays at most one sound for them when their time
/// has come. The clock and the waiting are outside, so that tests run it on made-up time.
@MainActor
public final class SoundConductor {
    public private(set) var router: SoundRouter
    public let player: any SoundPlayer
    private let clock: () -> TimeInterval
    private let wait: (TimeInterval, @escaping @MainActor () -> Void) -> Void
    /// The deadline a wait is armed for; a later arm for the same deadline adds nothing.
    private var armed: TimeInterval?
    /// How many of the router's log lines were passed on (`SoundRouter.logged`).
    private var told = 0
    /// One line per decision, for the app's log (`Log.life`) and ctl.
    public var onLog: ((String) -> Void)?
    /// After a cue was handed to the player, with whether the player found the sound.
    public var onPlay: ((SoundCue, Bool) -> Void)?

    /// `clock`: seconds on any steady scale; `launchedAt` on the same scale. `wait`: call back after so many seconds
    /// (the default sleeps in a task on the main actor).
    public init(player: any SoundPlayer, settings: SoundSettings, launchedAt: TimeInterval, timing: SoundRouter.Timing = .init(),
                clock: @escaping () -> TimeInterval,
                wait: ((TimeInterval, @escaping @MainActor () -> Void) -> Void)? = nil) {
        self.player = player
        self.clock = clock
        router = SoundRouter(settings: settings, timing: timing, launchedAt: launchedAt)
        self.wait = wait ?? { delay, action in
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(max(0, delay)))
                action()
            }
        }
    }

    public var settings: SoundSettings {
        get { router.settings }
        set {
            router.settings = newValue
            if !newValue.enabled { player.stop() }
        }
    }

    public func receive(_ occurrence: SoundOccurrence) {
        router.receive(occurrence, at: clock())
        tell()
        arm()
    }

    public func hush(_ source: String, for seconds: TimeInterval) { router.hush(source, until: clock() + seconds) }
    public func forget(_ source: String) { router.forget(source) }

    /// The settings' preview: once, now, at the chosen volume, whatever the rules say (it is the user's own click).
    @discardableResult
    public func preview(_ name: String) -> Bool {
        guard !name.isEmpty else { return false }
        let found = player.play(name, volume: router.settings.volume)
        onLog?("preview \(name) found=\(found)")
        return found
    }

    /// Asks the router whether a sound is due; the wait calls this by itself.
    public func tick() {
        armed = nil
        let cue = router.due(at: clock())
        tell()
        if var cue {
            var found = player.play(cue.name, volume: cue.volume)
            if !found, cue.name != cue.event.defaultSound {
                // The chosen sound is gone (taken out of ~/Library/Sounds, or chosen on another Mac): the event's own instead.
                onLog?("missing \(cue.name), \(cue.event.defaultSound) instead")
                cue.name = cue.event.defaultSound
                found = player.play(cue.name, volume: cue.volume)
            }
            onPlay?(cue, found)
        }
        arm()
    }

    private func arm() {
        guard let deadline = router.nextDeadline, armed != deadline else { return }
        armed = deadline
        wait(deadline - clock()) { [weak self] in
            guard let self, armed == deadline else { return }
            tick()
        }
    }

    /// Every line the router wrote since the last time, also once its log is full and keeps only the latest.
    private func tell() {
        let fresh = router.logged - told
        told = router.logged
        guard let onLog, fresh > 0 else { return }
        for line in router.log.suffix(fresh) { onLog(line) }
    }
}

/// What a pane shows, as the island's card would say it, kept per pane: a state the pane comes into is an event, a state
/// that stays (an agent still waiting, a result still shown) is told once. The app works the states out with the
/// island's own rules (`TabActivity`, `ToolSense`), but counts every result, also one that arrives while the user looks
/// (the router decides about looking).
public struct SoundSignals: Sendable {
    public enum Shown: Equatable, Sendable {
        case quiet, busy, waiting
        /// `agent`: an agent ended its turn; else a command ended (one that ran at least the notch's minimum).
        case done(agent: Bool)
        case failed

        /// The event a pane coming into this state is, if any.
        var event: SoundEvent? {
            switch self {
            case .quiet, .busy: nil
            case .waiting: .needsYou
            case let .done(agent): agent ? .agentFinished : .commandFinished
            case .failed: .commandFailed
            }
        }

        /// Done stays done when the pane learns it was an agent's: one card, one sound.
        func isSameKind(as other: Shown) -> Bool {
            switch (self, other) {
            case (.done, .done): true
            default: self == other
            }
        }
    }

    private var last: [String: Shown] = [:]

    public init() {}

    /// The pane's state now; the event it came into, if any.
    public mutating func update(_ source: String, _ shown: Shown) -> SoundEvent? {
        let before = last[source] ?? .quiet
        last[source] = shown
        return shown.isSameKind(as: before) ? nil : shown.event
    }

    public func shown(_ source: String) -> Shown { last[source] ?? .quiet }

    public mutating func forget(_ source: String) { last[source] = nil }
}
