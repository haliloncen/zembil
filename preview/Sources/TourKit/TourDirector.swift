import AppKit
import NotchKit

/// The tour in the app: the guide's decisions, the note on screen, the progress on disk, and one one-shot timer that is
/// armed only when the guide says something will change by itself. The host forwards events and places the note.
@MainActor
public final class TourDirector {
    public private(set) var guide: TourGuide
    public let note: TourNoteView
    private let store: TourStore
    private let clock: () -> TimeInterval
    private var timer: Timer?
    private var lastLine = ""
    private var quickExit = false
    /// Why nobody can see the panel now, whatever its state says.
    public enum Absence: Hashable, Sendable {
        case screensAsleep
        /// Another user has the Mac (fast user switching), or the session is locked away.
        case sessionAway
    }

    private var absences: Set<Absence> = []
    /// The screens sleep or another user has the Mac: no timer, the mascot rests.
    public var isAsleep: Bool { !absences.isEmpty }

    /// What only the app knows; read before every decision.
    public var context: () -> TourContext = { TourContext() }
    /// Puts the note where it belongs; called before it comes and whenever its content changes.
    public var place: ((TourNoteView) -> Void)?
    public var onLog: ((String) -> Void)?
    /// Whatever the host keeps alive with the tour (its key monitor, observers).
    public var hostTokens: [Any] = []
    private var layout = TourLayoutWatch()

    public init(store: TourStore, clock: @escaping () -> TimeInterval, look: TourLook, mascot: MascotKind?, timing: TourGuide.Timing = .init()) {
        self.store = store
        self.clock = clock
        guide = TourGuide(progress: store.load(), timing: timing)
        note = TourNoteView(look: look, mascot: mascot)
        note.onLater = { [weak self] in self?.later() }
        note.onNever = { [weak self] in self?.never() }
        note.onClose = { [weak self] in self?.close() }
    }

    public var now: TimeInterval { clock() }
    /// Nothing has greeted the user yet: the first launch.
    public var needsWelcome: Bool { !guide.progress.welcomed && !guide.progress.muted }
    /// Whether keys typed into a shell still matter: not before the tour started, not once it is muted or over.
    public var wantsKeys: Bool { guide.isActive && !guide.progress.muted && !guide.progress.finished }

    // MARK: commands

    public func handle(_ event: TourEvent) {
        guide.context = context()
        quickExit = event == .typed || event == .busy
        guide.handle(event, now: now)
        apply()
        quickExit = false
    }

    /// The tiles of a tab after its arrangement changed: a split or a resize, if it was one. `aside`: panes that are no
    /// shells (the agents dashboard).
    public func see(tab: String, tiles: [String: CGRect], aside: [String: CGRect] = [:]) {
        if let event = layout.see(tab: tab, tiles: tiles, aside: aside) { handle(event) }
    }

    public func forget(tab: String) { layout.forget(tab: tab) }

    /// Whether a command runs in the panes on screen; tells the guide only when that changes.
    public func setBusy(_ busy: Bool) {
        if busy != guide.isBusy { handle(busy ? .busy : .free) }
    }

    /// Something the note's words depend on changed (the key, the island): read the context again.
    public func refresh() { change { $0.update(now: $1) } }

    /// The app's launch (not an agent run's): starts the tour and says whether the host should bring the panel down now.
    /// Only the first ordinary launch does, for the welcome. A launch at login (feat/v2-open-at-login) stays quiet: the
    /// welcome is given the first time the user opens the panel. Every later launch is quiet too: the tour's notes come
    /// only while the panel is shown.
    public func launch(atLogin: Bool) -> Bool {
        guard needsWelcome else {
            start()
            return false
        }
        welcome()
        return !atLogin
    }

    public func start() { change { $0.start(now: $1) } }
    public func welcome() { change { $0.welcome(now: $1) } }
    public func restart() { change { $0.restart(now: $1) } }
    public func later() { change { $0.later(now: $1) } }
    public func never() { change { $0.never(now: $1) } }
    public func close() { change { $0.close(now: $1) } }

    /// The screens went to sleep or the session moved away (true), or came back (false). While any absence lasts,
    /// nothing waits for a moment nobody would see and the mascot rests; when the last one ends, the guide catches up.
    public func set(_ absence: Absence, _ on: Bool) {
        let wasAsleep = isAsleep
        if on { absences.insert(absence) } else { absences.remove(absence) }
        guard isAsleep != wasAsleep else { return }
        note.canBeSeen = !isAsleep
        if isAsleep {
            timer?.invalidate()
            timer = nil
        } else {
            wake()
        }
    }

    /// The theme or an accessibility setting changed.
    public func setLook(_ look: TourLook) {
        note.look = look
        if note.isPresent { place?(note) }
    }

    public func setMascot(_ kind: MascotKind?) {
        note.mascot = kind
        if note.isPresent { place?(note) }
    }

    private func change(_ body: (inout TourGuide, TimeInterval) -> Void) {
        guide.context = context()
        body(&guide, now)
        apply()
    }

    // MARK: applying

    private func apply() {
        if guide.needsSave {
            store.save(guide.progress)
            guide.needsSave = false
        }
        if let new = guide.note {
            note.show(new, context: guide.context, animated: note.isPresent)
            place?(note)
            if !note.isPresent { note.appear(animated: true) }
        } else if note.isPresent {
            note.leave(animated: true, quickly: quickExit)
        }
        arm()
        let line = guide.describe(now: now)
        // Without the wake time, which changes with every call.
        let key = line.components(separatedBy: " wake=").first ?? line
        if key != lastLine {
            lastLine = key
            onLog?("tour: \(line)")
        }
    }

    private func arm() {
        timer?.invalidate()
        timer = nil
        guard !isAsleep, let at = guide.nextWake(now: now) else { return }
        let timer = Timer(timeInterval: max(0.05, at - now + 0.02), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.wake() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func wake() {
        timer = nil
        guide.context = context()
        guide.update(now: now)
        apply()
    }

    /// For `ctl tour state`: the guide, the note and whether a timer waits.
    public var describe: String {
        guide.describe(now: now) + " timer=\(timer != nil) asleep=\(isAsleep) keys=\(wantsKeys) view={\(note.describeForTesting)}"
    }
}
