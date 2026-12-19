import Foundation
import Observation

/// The key the settings hold is not wholly ours: which key, what the system said, and the ways out.
public struct HotKeyProblem: Error, Equatable, Sendable {
    public var combo: HotKeyCombo
    /// Carbon's status: `eventHotKeyExistsErr` when another app holds the key too (Zembil registered it anyway, shared);
    /// anything else when the system refused it (Zembil has no key).
    public var status: Int32
    /// "Use F2" is offered; false once the other plain key was found in use too.
    public var offersAlternative: Bool

    public init(combo: HotKeyCombo, status: Int32, offersAlternative: Bool = true) {
        self.combo = combo
        self.status = status
        self.offersAlternative = offersAlternative
    }

    public init(combo: HotKeyCombo, failure: GlobalHotKey.Failure, offersAlternative: Bool = true) {
        self.init(combo: combo, status: failure.status, offersAlternative: offersAlternative)
    }

    /// Another app holds `combo` too (`HotKeyHold.shared`).
    public static func inUse(_ combo: HotKeyCombo, offersAlternative: Bool = true) -> HotKeyProblem {
        HotKeyProblem(combo: combo, failure: .inUse, offersAlternative: offersAlternative)
    }

    /// Another app holds the key too. Zembil registered it anyway; whether a press reaches Zembil depends on how the other
    /// app registered it.
    public var isInUse: Bool { GlobalHotKey.Failure(status: status).isInUse }

    /// The other of the two plain keys: F2, or F1 when F2 is the one in trouble; nil when that one is in use too.
    public var alternative: HotKeyCombo? { offersAlternative ? (combo == .f2 ? .f1 : .f2) : nil }

    /// One line: "F1 is in use by another app", or "F1 couldn’t be registered (error -50)".
    @MainActor public var message: String {
        isInUse ? HotKeyKitStrings.inUse(combo.label) : HotKeyKitStrings.notRegistered(combo.label, error: status)
    }
}

/// A button of the notice about the key: its id is the island pill's (`NotchAction.id`).
public enum HotKeyNoticeAction: String, Sendable, CaseIterable {
    // Ids, not words. l10n-scan: off
    /// "Use F2": the other plain key, at once.
    case useOther = "hotkey.useOther"
    /// "Change Shortcut…": the settings, recording.
    case change = "hotkey.change"
    // l10n-scan: on
}

/// What Zembil says about its global key, once a launch: on the island (a notice that goes after a while), to VoiceOver,
/// in the menu bar item's menu and, when the island cannot show it, in the panel the next time it comes down.
public enum HotKeyNotice: Equatable, Sendable {
    /// The key is not wholly ours. Ways out: "Use F2" (`HotKeyProblem.alternative`, when offered) and "Change Shortcut…".
    case problem(HotKeyProblem)
    /// The one-time move to F1 found another app on `wanted` (F1): Zembil uses `kept` (F2), which nobody else has.
    /// `wasStored`: the user had F2 stored and stays on it; otherwise nothing was stored (a fresh Zembil uses F2).
    case stayed(kept: HotKeyCombo, wanted: HotKeyCombo, wasStored: Bool)

    /// The key the notice is about.
    public var combo: HotKeyCombo {
        switch self {
        case let .problem(problem): problem.combo
        case let .stayed(kept, _, _): kept
        }
    }

    /// The card's title, at most 48 characters: "F1 is in use by another app", "Zembil stays on F2", "Zembil uses F2".
    @MainActor public var headline: String {
        switch self {
        case let .problem(problem): problem.message
        case let .stayed(kept, _, wasStored): wasStored ? HotKeyKitStrings.stayedOn(kept.label) : HotKeyKitStrings.usesKey(kept.label)
        }
    }

    /// The card's second line, at most 32 characters: "Zembil’s shortcut", "Another app uses F1".
    @MainActor public var detail: String {
        switch self {
        case .problem: HotKeyKitStrings.noticeName
        case let .stayed(_, wanted, _): HotKeyKitStrings.inAnotherApp(wanted.label)
        }
    }

    /// All of it in one clause, without a full stop: "F1 is in use by another app", "Another app uses F1, so Zembil uses F2".
    @MainActor public var sentence: String {
        switch self {
        case let .problem(problem): problem.message
        case let .stayed(kept, wanted, _): HotKeyKitStrings.usesBecause(wanted: wanted.label, kept: kept.label)
        }
    }

    /// The buttons, the primary one first: "Use F2" (when offered) and "Change Shortcut…" for a problem; "Change Shortcut…"
    /// for the move that met another app.
    public var actions: [HotKeyNoticeAction] {
        switch self {
        case let .problem(problem): problem.alternative == nil ? [.change] : [.useOther, .change]
        case .stayed: [.change]
        }
    }

    /// A button's words: "Use F2", "Change Shortcut…".
    @MainActor public func title(_ action: HotKeyNoticeAction) -> String {
        switch (action, self) {
        case let (.useOther, .problem(problem)): HotKeyKitStrings.use((problem.alternative ?? .f2).label)
        case (.useOther, .stayed): HotKeyKitStrings.use(HotKeyCombo.f2.label)
        case (.change, _): HotKeyKitStrings.changeShortcut
        }
    }
}

/// The global key at launch, and the one-time move of the default from F2 to F1 (2026-12-18: Zembil replaces Tabby, which
/// the owner used with F1). Pure apart from the registrar, which tests and agent runs fake.
///
/// - Nothing stored, or a stored plain F2 (the old default; a plain F2 somebody chose on purpose cannot be told apart from
///   it), and the move has not run yet: F1. If another app holds F1, F2 instead, stored, and one notice says why; if
///   another app holds F2 as well, F1 all the same (shared) with a notice that offers only "Change Shortcut…". If the
///   system refuses F1 for another reason, F1 stays the setting and the notice names the error; the next launch tries
///   again, F1 being the default.
/// - Any other stored key, or after the move: that key (the default F1 when nothing is stored), taken even when another
///   app holds it too. Then, or when the system refuses it, a notice with "Use F2" and "Change Shortcut…".
/// - The move runs once: the caller stores `migrated` and passes it back at every launch.
@MainActor
public enum HotKeyLaunch {
    /// What to do with the stored key.
    public enum Store: Equatable, Sendable {
        /// Leave it as it is.
        case keep
        /// Write this key.
        case write(HotKeyCombo)
        /// Forget it, so that the default (F1) applies.
        case remove
    }

    public struct Outcome: Equatable, Sendable {
        /// The key the settings hold from now on.
        public var combo: HotKeyCombo
        /// Set while that key is not wholly ours.
        public var problem: HotKeyProblem?
        /// Said once, now.
        public var notice: HotKeyNotice?
        public var store: Store
        /// The move from F2 to F1 happened in this launch: F1 was taken in place of the old default.
        public var moved: Bool

        public init(combo: HotKeyCombo, problem: HotKeyProblem? = nil, notice: HotKeyNotice? = nil, store: Store = .keep, moved: Bool = false) {
            self.combo = combo
            self.problem = problem
            self.notice = notice
            self.store = store
            self.moved = moved
        }

        /// One line for the log and ctl, key codes and Carbon's numbers: "key 122/0 registered; moved to F1; store removed",
        /// "key 120/0 registered; F1 in use, stayed on F2; store 120/0", "key 122/0 shared (-9878)", "key 122/0 refused (-50)".
        @MainActor public var summary: String {
            // Words for the log, not for the user. l10n-scan: off
            func code(_ combo: HotKeyCombo) -> String { "\(combo.keyCode)/\(combo.modifiers.rawValue)" }
            var line = problem.map { "key \(code(combo)) \($0.isInUse ? "shared" : "refused") (\($0.status))" } ?? "key \(code(combo)) registered"
            if moved { line += "; moved to F1" }
            if case let .stayed(kept, wanted, _) = notice { line += "; \(wanted.label) in use, stayed on \(kept.label)" }
            if problem?.offersAlternative == false { line += "; \(problem?.combo == .f2 ? "F1" : "F2") in use too" }
            switch store {
            case .keep: break
            case let .write(combo): line += "; store \(code(combo))"
            case .remove: line += "; store removed"
            }
            return line
            // l10n-scan: on
        }
    }

    /// Asks `registrar` for `combo`: how Zembil holds it, or what the system said instead.
    public static func take(_ combo: HotKeyCombo, with registrar: some HotKeyRegistering) -> Result<HotKeyHold, HotKeyProblem> {
        do throws(GlobalHotKey.Failure) {
            return try .success(registrar.register(combo))
        } catch {
            return .failure(HotKeyProblem(combo: combo, failure: error))
        }
    }

    /// - Parameters:
    ///   - stored: the key in the settings, nil when nothing (or nothing readable) is stored
    ///   - migrated: the move to F1 has run before
    public static func start(stored: HotKeyCombo?, migrated: Bool, registrar: some HotKeyRegistering) -> Outcome {
        // The old default moves once.
        if !migrated, stored == nil || stored == .f2 {
            let forget: Store = stored == nil ? .keep : .remove
            switch take(.f1, with: registrar) {
            case .success(.alone):
                return Outcome(combo: .f1, store: forget, moved: stored != nil)
            case let .failure(refused):
                // Not another app: F1 stays the setting, and the next launch asks for it again.
                return Outcome(combo: .f1, problem: refused, notice: .problem(refused), store: forget)
            case .success(.shared):
                // Another app has F1 (Tabby): F2, as before, if nobody else has that.
                if case .success(.alone) = take(.f2, with: registrar) {
                    return Outcome(combo: .f2, notice: .stayed(kept: .f2, wanted: .f1, wasStored: stored != nil), store: .write(.f2))
                }
                // F2 is held elsewhere too (or refused): back to F1, shared. Only another key helps.
                let problem = HotKeyProblem.inUse(.f1, offersAlternative: false)
                switch take(.f1, with: registrar) {
                case .success: return Outcome(combo: .f1, problem: problem, notice: .problem(problem), store: forget, moved: stored != nil)
                case var .failure(refused):
                    refused.offersAlternative = false
                    return Outcome(combo: .f1, problem: refused, notice: .problem(refused), store: forget)
                }
            }
        }
        let combo = stored ?? .standard
        switch take(combo, with: registrar) {
        case .success(.alone): return Outcome(combo: combo)
        case .success(.shared):
            let problem = HotKeyProblem.inUse(combo)
            return Outcome(combo: combo, problem: problem, notice: .problem(problem))
        case let .failure(refused): return Outcome(combo: combo, problem: refused, notice: .problem(refused))
        }
    }
}

/// Whether the global key is ours, for everything that shows it: the settings' shortcut row reads it live. The app owns one
/// and passes it in `SettingsContext.hotKeyStatus`.
@MainActor
@Observable
public final class HotKeyStatus {
    /// Set while the key the settings hold is not wholly ours.
    public var problem: HotKeyProblem?
    /// "Change Shortcut…" was chosen outside the settings: their key starts recording as soon as it is shown, then this goes
    /// back to false.
    public var wantsRecording = false
    /// What this launch said about the key (`HotKeyLaunch.Outcome.notice`), while it is still true (`holds`): the menu's line
    /// for the move that met another app comes from it.
    public var told: HotKeyNotice?
    /// The island could not show the notice (its status is off, or no notch and no capsule): the panel says it the next
    /// time it comes down, once.
    public var waitsForPanel = false

    public init(problem: HotKeyProblem? = nil) {
        self.problem = problem
    }

    /// The key as menus, cards and hints name it: empty while it is not wholly ours, so nothing offers a key that may do
    /// nothing, or two things at once.
    public func shownLabel(for combo: HotKeyCombo) -> String {
        problem?.combo == combo ? "" : combo.label
    }

    /// The problem with the key the settings hold, if there is one.
    public func problem(for combo: HotKeyCombo) -> HotKeyProblem? {
        problem?.combo == combo ? problem : nil
    }

    /// Whether `notice` still says something true while the settings hold `combo`: a problem while it lasts, the move that
    /// met another app while the settings keep its key.
    public func holds(_ notice: HotKeyNotice, for combo: HotKeyCombo) -> Bool {
        switch notice {
        case let .problem(said): problem(for: combo) != nil && said.combo == combo
        case let .stayed(kept, _, _): kept == combo
        }
    }

    /// Asks for the key the settings hold again: another app quit, or recording was cancelled. The problem becomes what the
    /// system says now; nil when the key is ours alone.
    public func askAgain(for combo: HotKeyCombo, with registrar: some HotKeyRegistering) {
        switch HotKeyLaunch.take(combo, with: registrar) {
        case .success(.alone): problem = nil
        case .success(.shared): problem = .inUse(combo, offersAlternative: problem(for: combo)?.offersAlternative ?? true)
        case var .failure(refused):
            refused.offersAlternative = problem(for: combo)?.offersAlternative ?? true
            problem = refused
        }
    }

    /// A key the user chose (recorded, "Use F2", a settings file): nil when it is ours, alone or shared (then the problem
    /// says so); the reason when the system refused it, and then the old key and what was said about it stay.
    public func take(_ combo: HotKeyCombo, with registrar: some HotKeyRegistering) -> HotKeyProblem? {
        switch HotKeyLaunch.take(combo, with: registrar) {
        case .success(.alone):
            problem = nil
            return nil
        case .success(.shared):
            // The other plain key, chosen as the way out of this one's problem, in use as well: no way back is offered.
            let cameFrom = problem.map { $0.isInUse && $0.alternative == combo } ?? false
            problem = .inUse(combo, offersAlternative: !cameFrom)
            return nil
        case let .failure(refused):
            return refused
        }
    }
}
