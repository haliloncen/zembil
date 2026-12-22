import Carbon.HIToolbox
import Foundation
@testable import HotKeyKit
import LocaleKit
import Testing

/// F1 as the default, the one-time move from F2, and what is said when the key cannot be had (docs/v2/hotkey.md).
/// Every registration goes to `ScriptedHotKeys`: no test takes a real key from the system.
@MainActor @Suite("Hot key at launch")
struct HotKeyLaunchTests {
    private let space = HotKeyCombo(keyCode: kVK_Space, modifiers: [.control, .option])

    @Test func theRecordersResetRecordsF1() {
        LanguageScope.$code.withValue("en") {
            let recorder = HotKeyRecorder()
            var recorded: [HotKeyCombo] = []
            recorder.onRecord = { recorded.append($0); return nil }
            #expect(recorder.resetTitle == "Use F1")
            recorder.useDefault()
            #expect(recorded == [.f1])
        }
    }

    // MARK: the move to F1

    @Test func nothingStoredBecomesF1() {
        let keys = ScriptedHotKeys()
        let outcome = HotKeyLaunch.start(stored: nil, migrated: false, registrar: keys)
        #expect(outcome == HotKeyLaunch.Outcome(combo: .f1, store: .keep, moved: false))
        #expect(keys.asked == [.f1] && keys.combo == .f1)
    }

    @Test func anotherStoredKeyStays() {
        for stored in [space, HotKeyCombo(keyCode: kVK_F5), HotKeyCombo(keyCode: kVK_F2, modifiers: .command), HotKeyCombo(keyCode: kVK_F2, modifiers: .shift)] {
            let keys = ScriptedHotKeys()
            let outcome = HotKeyLaunch.start(stored: stored, migrated: false, registrar: keys)
            #expect(outcome == HotKeyLaunch.Outcome(combo: stored), "\(stored)")
            #expect(keys.asked == [stored])
        }
    }

    @Test func theMoveRunsOnce() {
        // A small store as the app keeps it: the key (nil = nothing stored) and the flag.
        var stored: HotKeyCombo? = .f2
        var migrated = false
        func launch() -> HotKeyLaunch.Outcome {
            let outcome = HotKeyLaunch.start(stored: stored, migrated: migrated, registrar: ScriptedHotKeys())
            switch outcome.store {
            case .keep: break
            case let .write(combo): stored = combo
            case .remove: stored = nil
            }
            migrated = true
            return outcome
        }
        #expect(launch() == HotKeyLaunch.Outcome(combo: .f1, store: .remove, moved: true))
        #expect(stored == nil && migrated)
        // Somebody chooses a plain F2 on purpose afterwards: it stays, launch after launch.
        stored = .f2
        #expect(launch() == HotKeyLaunch.Outcome(combo: .f2))
        #expect(launch() == HotKeyLaunch.Outcome(combo: .f2))
        #expect(stored == .f2)
        // Nothing stored after the move: the default.
        stored = nil
        #expect(launch() == HotKeyLaunch.Outcome(combo: .f1))
    }

    @Test func f1InUseDuringTheMoveStaysOnF2AndSaysSoOnce() {
        for before in [HotKeyCombo?.none, .f2] {
            let keys = ScriptedHotKeys(others: [.f1])
            let outcome = HotKeyLaunch.start(stored: before, migrated: false, registrar: keys)
            #expect(outcome.combo == .f2 && outcome.problem == nil && !outcome.moved)
            #expect(outcome.notice == .stayed(kept: .f2, wanted: .f1, wasStored: before != nil))
            // Stored, so that the next launch does not try F1 again and say it again.
            #expect(outcome.store == .write(.f2))
            #expect(keys.asked == [.f1, .f2] && keys.combo == .f2 && keys.hold == .alone)
            // The way to another key is on the card; "Use F2" would be the key it already has.
            #expect(outcome.notice?.actions == [.change])
            #expect(outcome.summary == "key 120/0 registered; F1 in use, stayed on F2; store 120/0")
        }
        let stayed = HotKeyNotice.stayed(kept: .f2, wanted: .f1, wasStored: true), fresh = HotKeyNotice.stayed(kept: .f2, wanted: .f1, wasStored: false)
        LanguageScope.$code.withValue("en") {
            #expect(stayed.headline == "Zembil stays on F2" && stayed.detail == "Another app uses F1")
            // Nothing was stored: that Zembil was never on F2 by choice.
            #expect(fresh.headline == "Zembil uses F2" && fresh.detail == "Another app uses F1")
            #expect(stayed.sentence == "Another app uses F1, so Zembil uses F2")
        }
    }

    /// Another app on F2 as well: F1 all the same, shared, and the notice offers only another key (nit: "Use F2" would only
    /// meet the same).
    @Test func f1AndF2BothInUseKeepF1SharedAndOfferOnlyAnotherKey() {
        for keys in [ScriptedHotKeys(others: [.f1, .f2]), ScriptedHotKeys(others: [.f1], refusing: [.f2: GlobalHotKey.Failure(status: -50)])] {
            let outcome = HotKeyLaunch.start(stored: .f2, migrated: false, registrar: keys)
            let problem = HotKeyProblem.inUse(.f1, offersAlternative: false)
            #expect(outcome == HotKeyLaunch.Outcome(combo: .f1, problem: problem, notice: .problem(problem), store: .remove, moved: true))
            #expect(problem.alternative == nil && outcome.notice?.actions == [.change])
            // F1 is registered, shared: the key may still work.
            #expect(keys.asked == [.f1, .f2, .f1] && keys.combo == .f1 && keys.hold == .shared)
            #expect(outcome.summary == "key 122/0 shared (-9878); moved to F1; F2 in use too; store removed")
        }
    }

    /// The system refuses F1 for another reason than another app: no move to F2 for good. F1 is the setting with the error
    /// named, the stored F2 is forgotten, and the next launch asks for the default again.
    @Test func f1RefusedForAnotherReasonDoesNotPinF2() {
        let odd = GlobalHotKey.Failure(status: -50)
        let keys = ScriptedHotKeys(refusing: [.f1: odd])
        let outcome = HotKeyLaunch.start(stored: .f2, migrated: false, registrar: keys)
        let problem = HotKeyProblem(combo: .f1, failure: odd)
        #expect(outcome == HotKeyLaunch.Outcome(combo: .f1, problem: problem, notice: .problem(problem), store: .remove, moved: false))
        #expect(keys.asked == [.f1] && keys.combo == nil)
        #expect(outcome.notice?.actions == [.useOther, .change])
        #expect(outcome.summary == "key 122/0 refused (-50); store removed")
        LanguageScope.$code.withValue("en") { #expect(problem.message == "F1 couldn’t be registered (error -50)") }
        // The next launch: nothing stored, the move done, F1 free again.
        let next = ScriptedHotKeys()
        #expect(HotKeyLaunch.start(stored: nil, migrated: true, registrar: next) == HotKeyLaunch.Outcome(combo: .f1))
        #expect(next.combo == .f1)
    }

    // MARK: a key another app holds too

    /// The probe warns, it does not veto: the key is registered all the same (shared), so it works as it did before the probe
    /// existed, and the notice offers the two ways out.
    @Test func aKeyAnotherAppHoldsIsTakenAnywayWithANotice() {
        for stored in [HotKeyCombo?.none, space] {
            let combo = stored ?? .f1
            let keys = ScriptedHotKeys(others: [combo])
            let outcome = HotKeyLaunch.start(stored: stored, migrated: true, registrar: keys)
            let problem = HotKeyProblem.inUse(combo)
            #expect(outcome == HotKeyLaunch.Outcome(combo: combo, problem: problem, notice: .problem(problem), store: .keep))
            #expect(keys.asked == [combo] && keys.combo == combo && keys.hold == .shared)
            #expect(problem.alternative == .f2 && outcome.notice?.actions == [.useOther, .change])
        }
        let notice = HotKeyNotice.problem(.inUse(.f1))
        LanguageScope.$code.withValue("en") {
            #expect(notice.headline == "F1 is in use by another app")
            #expect(notice.actions.map(notice.title) == ["Use F2", "Change Shortcut…"])
        }
        // When F2 is the key another app holds, the way out is F1.
        let f2 = HotKeyProblem.inUse(.f2)
        #expect(f2.alternative == .f1)
        LanguageScope.$code.withValue("en") { #expect(HotKeyNotice.problem(f2).title(.useOther) == "Use F1") }
    }

    @Test func aRefusedKeyAfterTheMoveIsANoticeWithTwoWaysOut() {
        let odd = GlobalHotKey.Failure(status: -50)
        let keys = ScriptedHotKeys(refusing: [space: odd])
        let outcome = HotKeyLaunch.start(stored: space, migrated: true, registrar: keys)
        let problem = HotKeyProblem(combo: space, failure: odd)
        #expect(outcome == HotKeyLaunch.Outcome(combo: space, problem: problem, notice: .problem(problem)))
        #expect(keys.combo == nil && outcome.notice?.actions == [.useOther, .change])
    }

    // MARK: asking again

    /// The other app quits (or recording is cancelled): the key is asked for again, and the problem goes once the system
    /// gives the key to Zembil alone. A key held alone is not asked for again.
    @Test func theKeyIsAskedForAgainUntilItIsOursAlone() {
        let keys = ScriptedHotKeys(others: [.f1])
        let outcome = HotKeyLaunch.start(stored: nil, migrated: true, registrar: keys)
        let status = HotKeyStatus(problem: outcome.problem)
        #expect(status.problem == .inUse(.f1) && status.shownLabel(for: .f1) == "")
        status.askAgain(for: .f1, with: keys)
        #expect(status.problem == .inUse(.f1) && keys.asked == [.f1, .f1])
        keys.others = [] // the other app quit
        status.askAgain(for: .f1, with: keys)
        #expect(status.problem == nil && keys.combo == .f1 && keys.hold == .alone && status.shownLabel(for: .f1) == "F1")
        status.askAgain(for: .f1, with: keys)
        #expect(keys.asked == [.f1, .f1, .f1], "a key held alone is not asked for again")
        // A shared key asked for again and refused outright: the problem names the error, and the key is gone.
        let shared = ScriptedHotKeys(others: [.f1])
        let again = HotKeyStatus(problem: HotKeyLaunch.start(stored: nil, migrated: true, registrar: shared).problem)
        shared.refusals = [.f1: GlobalHotKey.Failure(status: -50)]
        again.askAgain(for: .f1, with: shared)
        #expect(again.problem == HotKeyProblem(combo: .f1, status: -50) && shared.combo == nil)
    }

    /// A key the user chooses: ours alone, ours shared (the status says so and the row shows it), or refused (the old key
    /// and what was said about it stay).
    @Test func aChosenKeyIsTakenSharedOrRefused() {
        let odd = GlobalHotKey.Failure(status: -50)
        let keys = ScriptedHotKeys(others: [.f1, .f2], refusing: [space: odd])
        let status = HotKeyStatus(problem: .inUse(.f1))
        #expect(status.take(space, with: keys) == HotKeyProblem(combo: space, failure: odd))
        #expect(status.problem == .inUse(.f1))
        // "Use F2" while another app holds F2 as well: taken, and F1 is not offered back.
        #expect(status.take(.f2, with: keys) == nil)
        #expect(status.problem == .inUse(.f2, offersAlternative: false) && keys.combo == .f2)
        // Another key, nobody else's.
        #expect(status.take(HotKeyCombo(keyCode: kVK_F5), with: keys) == nil)
        #expect(status.problem == nil)
        // A key another app holds, chosen on purpose: taken, shared, with the way out offered.
        #expect(status.take(.f1, with: keys) == nil)
        #expect(status.problem == .inUse(.f1) && keys.hold == .shared)
    }

    /// What was said stays true only as long as it is: a problem while it lasts for the key, the move that stayed while F2 is
    /// kept.
    @Test func aNoticeHoldsWhileItIsTrue() {
        let status = HotKeyStatus(problem: .inUse(.f1))
        let problem = HotKeyNotice.problem(.inUse(.f1)), stayed = HotKeyNotice.stayed(kept: .f2, wanted: .f1, wasStored: true)
        #expect(status.holds(problem, for: .f1))
        #expect(!status.holds(problem, for: .f2), "the key changed")
        status.problem = nil
        #expect(!status.holds(problem, for: .f1), "the problem is over")
        #expect(status.holds(stayed, for: .f2) && !status.holds(stayed, for: .f1))
        #expect(problem.combo == .f1 && stayed.combo == .f2)
    }

    /// In every language Zembil speaks, and in its own words: no card mixes a translated "Use F2" with English.
    @Test func theNoticesFitTheirCardInTheLanguagesOwnWords() {
        // NotchKit cuts a title at 48 characters, a name and a pill at 32 (StatusText); none of these needs it.
        let notices: [HotKeyNotice] = [.problem(.inUse(.f1)), .problem(HotKeyProblem(combo: .f1, status: -9_999)), .problem(.inUse(space, offersAlternative: false)),
                                       .stayed(kept: .f2, wanted: .f1, wasStored: true), .stayed(kept: .f2, wanted: .f1, wasStored: false)]
        func words(_ code: String) -> [String] {
            LanguageScope.$code.withValue(code) { notices.flatMap { [$0.headline, $0.detail, $0.sentence, $0.title(.change)] } }
        }
        let english = words("en")
        for code in AppLanguages.all.map(\.code) {
            if code != "en" { for (word, source) in zip(words(code), english) { #expect(word != source, "\(code): \(word)") } }
            LanguageScope.$code.withValue(code) {
                for notice in notices {
                    #expect(notice.headline.count <= 48, "\(code): \(notice.headline)")
                    #expect(notice.detail.count <= 32, "\(code): \(notice.detail)")
                    // Both keys are named, whatever the word order.
                    if case .stayed = notice { #expect(notice.sentence.contains("F1") && notice.sentence.contains("F2"), "\(code): \(notice.sentence)") }
                    for action in notice.actions { #expect(notice.title(action).count <= 32, "\(code): \(notice.title(action))") }
                }
            }
        }
    }

    @Test func whatIsShownFollowsTheKeyAndHidesOneThatIsNotOurs() {
        let status = HotKeyStatus()
        #expect(status.shownLabel(for: .f1) == "F1")
        #expect(status.shownLabel(for: space).hasPrefix("⌃⌥"))
        status.problem = .inUse(.f1)
        #expect(status.shownLabel(for: .f1) == "")
        // Another key than the one in trouble shows.
        #expect(status.shownLabel(for: .f2) == "F2")
        #expect(status.problem(for: .f2) == nil && status.problem(for: .f1) == .inUse(.f1))
    }
}
