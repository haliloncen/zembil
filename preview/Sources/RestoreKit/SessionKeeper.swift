// When the session is written and read: a moment after the tabs change (so that a crash or a force quit still brings the
// last state back), at every orderly quit with the panes' output, and once at launch. The setting decides; off, nothing
// is kept and what was kept goes.

import Foundation

// l10n-scan: off (RestoreKit has no words: file names, escape sequences, a command line, errors for the log)

@MainActor
public final class SessionKeeper {
    /// nil: this run keeps nothing (an agent run without a folder of its own).
    public let store: SessionStore?
    /// The setting "Bring back tabs when Zembil opens".
    public private(set) var isOn: Bool
    /// After the last change, before the debounced write.
    public var delay: Duration
    public var now: () -> Date = Date.init
    public var log: ((String) -> Void)?

    /// What was written last, so that the same state is not written again.
    public private(set) var written: SavedLayout?
    private var waiting: SavedLayout?
    private var task: Task<Void, Never>?
    /// The quit wrote the session: nothing after it may write over it.
    public private(set) var hasQuit = false
    /// `launch()` has read what the last run left: before it nothing is written, so that the tabs of a launch still in
    /// progress never take the place of the ones about to come back.
    public private(set) var hasLaunched = false
    /// Writes since launch, for the tests and `ctl`.
    public private(set) var writes = 0
    /// How long a quit may spend on the panes' output (the system gives a quitting app only so long at logout); the panes
    /// after it come back in their place without their text.
    public var outputTime: Duration = .seconds(3)

    public init(store: SessionStore?, isOn: Bool, delay: Duration = .seconds(2)) {
        self.store = store
        self.isOn = isOn
        self.delay = delay
    }

    public var isActive: Bool { store != nil && isOn && hasLaunched && !hasQuit }

    // MARK: - While Zembil runs

    /// The tabs as they are now. Written `delay` after the last change; the same state as the last write is not written.
    public func changed(_ layout: SavedLayout) {
        guard isActive else { return }
        guard layout != written else {
            cancel()
            return
        }
        guard layout != waiting else { return }
        waiting = layout
        task?.cancel()
        let delay = delay
        task = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.writeWaiting()
        }
    }

    /// Whether a debounced write is on its way.
    public var isWaiting: Bool { waiting != nil }

    private func writeWaiting() {
        guard let layout = waiting, isActive else { return }
        waiting = nil
        task = nil
        write(SavedSession(layout: layout, saved: now(), atQuit: false))
    }

    private func cancel() {
        task?.cancel()
        task = nil
        waiting = nil
    }

    /// The setting turned. Off: the session and every output file go at once. On: the tabs are written now.
    public func setOn(_ on: Bool, layout: SavedLayout) {
        guard on != isOn else { return }
        isOn = on
        if on {
            written = nil
            changed(layout)
        } else {
            cancel()
            written = nil
            store?.removeAll()
            log?("restore: off, session removed")
        }
    }

    // MARK: - The quit

    /// An orderly quit (⌘Q, Quit in the menus, the update's restart, logout and shutdown: every one of them ends in
    /// `applicationWillTerminate`). With the setting on: the old output files go, each shell's output is written to a file
    /// of its own (`output(tab, pane)` is asked only then, with the index of the tab and of the shell among the tab's
    /// panes), and the session after them. Nothing is written after this.
    public func quit(_ layout: SavedLayout, output: (_ tab: Int, _ pane: Int) -> Data?) {
        cancel()
        defer { hasQuit = true }
        guard let store, isActive else { return }
        store.removeOutputs()
        guard !layout.tabs.isEmpty else { return store.removeAll() }
        var budget = SavedOutput.maxTotalBytes
        let clock = ContinuousClock(), started = clock.now, quit = SessionStore.newQuit()
        var late = false
        var tabs = layout.tabs
        // The tab on screen first: when the budget runs out, the tabs looked at last keep theirs.
        let order = [layout.selected] + tabs.indices.filter { $0 != layout.selected }
        for t in order where tabs.indices.contains(t) {
            var index = 0
            tabs[t].layout = Self.mapShells(tabs[t].layout) { shell in
                defer { index += 1 }
                var shell = shell
                shell.output = nil
                guard budget > 0, !late else { return shell }
                guard clock.now - started < outputTime else {
                    late = true
                    log?("restore: no time left for the output of the other panes")
                    return shell
                }
                guard let raw = output(t, index) else { return shell }
                let kept = SavedOutput.prepare(raw, bytes: min(SavedOutput.maxBytes, budget))
                guard !kept.isEmpty else { return shell }
                let name = SessionStore.outputName(quit: quit, tab: t, pane: index)
                do {
                    try store.writeOutput(kept, name: name)
                    budget -= kept.count
                    shell.output = name
                } catch {
                    log?("restore: output \(name) not written: \(error)")
                }
                return shell
            }
        }
        write(SavedSession(layout: SavedLayout(tabs: tabs, selected: layout.selected), saved: now(), atQuit: true))
    }

    // MARK: - The launch

    /// What to bring back. With the setting off, or a damaged or newer file, everything in the folder goes without being
    /// shown and nil comes back. With a session, its output files wait for `takeOutput`, and `finishRestore` deletes
    /// whatever is left.
    public func launch() -> SavedSession? {
        hasLaunched = true
        guard let store else { return nil }
        guard isOn else {
            store.removeAll()
            return nil
        }
        switch store.load() {
        case .none:
            store.removeOutputs()
            return nil
        case .invalid:
            log?("restore: session file not usable, removed")
            store.removeAll()
            return nil
        case let .session(session):
            log?("restore: \(session.tabs.count) tabs from \(session.atQuit ? "a quit" : "a change")")
            return session
        }
    }

    /// One pane's saved output, deleted as it is read.
    public func takeOutput(_ name: String) -> Data? { store?.takeOutput(name) }

    /// After the restore, finished or not: no output file stays behind. The restored tabs count as written, and a write
    /// the restore itself set off (its tabs changed as they came) is dropped.
    public func finishRestore(_ layout: SavedLayout?) {
        store?.removeOutputs()
        cancel()
        written = layout
    }

    // MARK: -

    private func write(_ session: SavedSession) {
        guard let store else { return }
        do {
            try store.save(session)
            written = session.layout
            writes += 1
            log?("restore: session written (\(session.tabs.count) tabs\(session.atQuit ? ", at quit" : ""))")
        } catch {
            log?("restore: session not written: \(error)")
        }
    }

    /// Every shell of a tree in visual order, through `change`.
    static func mapShells(_ pane: SavedPane, _ change: (SavedShell) -> SavedShell) -> SavedPane {
        switch pane {
        case let .shell(shell): .shell(change(shell))
        case .dashboard: .dashboard
        case let .split(axis, ratio, first, second):
            .split(axis, ratio: ratio, first: mapShells(first, change), second: mapShells(second, change))
        }
    }
}
