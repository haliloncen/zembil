import AccountKit
import Foundation
import Testing
import TestWaits
@testable import CompanionKit

/// Accounts that do as the test says and count how often they were asked.
@MainActor
final class MadeUpAccounts: AccountSwitching {
    var standing = AccountStanding(active: AccountID("work"))
    var ends: HandSwitch = .switched
    var asked: [String] = []
    var looks = 0, canRead = true
    /// While set, a switch waits for `letGo()`.
    var holds = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func switchAsked(to id: AccountID) async -> HandSwitch {
        asked.append(id.raw)
        if holds { await withCheckedContinuation { waiting.append($0) } }
        if ends == .switched { standing.active = id }
        return ends
    }

    func look() async -> Bool {
        looks += 1
        return canRead
    }

    func letGo() {
        holds = false
        waiting.forEach { $0.resume() }
        waiting = []
    }
}

@MainActor
@Suite("Asked by another app: the answers")
struct AccountDeskTests {
    final class Clock { var now = Date(timeIntervalSince1970: 1_800_000_000) }
    let accounts = MadeUpAccounts(), clock = Clock()
    var desk: AccountDesk { AccountDesk(accounts: accounts, clock: { [clock] in clock.now }) }

    func press(_ account: String = "home", request: String? = "r1", ago: TimeInterval = 0) -> AccountQuestion {
        AccountQuestion(ask: .switch, request: request, account: account, pressedAt: clock.now.timeIntervalSince1970 - ago)
    }

    @Test func everyEndHasItsOwnAnswer() async {
        let ends: [(HandSwitch, AccountAnswer.Result, AccountAnswer.Why?, String?)] = [
            (.switched, .switched, nil, nil), (.already, .already, nil, nil), (.busy, .busy, nil, nil), (.needsSignIn, .signIn, nil, nil),
            (.offline, .offline, nil, nil), (.noAccount, .noAccount, nil, nil), (.swapTool, .unavailable, .otherTool, nil), (.off, .unavailable, .off, nil),
            (.failed(.keychain), .failed, nil, "keychain"), (.failed(.rollbackFailed), .failed, nil, "rollbackFailed"),
        ]
        for (end, result, why, reason) in ends {
            let accounts = MadeUpAccounts()
            accounts.ends = end
            let answer = await AccountDesk(accounts: accounts, clock: { [clock] in clock.now }).answer(press())
            #expect(answer == AccountAnswer(result, request: "r1", active: result == .switched ? "home" : "work", why: why, reason: reason))
        }
    }

    @Test func theSamePressSwitchesOnce() async {
        let desk = desk
        #expect(await desk.answer(press()).result == .switched)
        // The person went back by hand; the old press asked about again does not undo that.
        accounts.standing.active = AccountID("work")
        clock.now += 300
        // The account in the answer is the one in use now.
        #expect(await desk.answer(press(ago: 300)) == AccountAnswer(.switched, request: "r1", active: "work"))
        #expect(accounts.asked == ["home"])
        // A new press is a new switch.
        #expect(await desk.answer(press(request: "r2")).result == .switched)
        #expect(accounts.asked == ["home", "home"])
    }

    @Test func theSamePressWaitsForTheSwitchThatRuns() async {
        let desk = desk, press = press()
        accounts.holds = true
        let first = Task { await desk.answer(press) }, second = Task { await desk.answer(press) }
        await until { accounts.asked.count == 1 }
        accounts.letGo()
        #expect(await first.value == second.value)
        #expect(accounts.asked == ["home"])
    }

    @Test func aCompanionThatGivesUpDoesNotStopTheSwitch() async {
        let desk = desk, press = press()
        accounts.holds = true
        let first = Task { await desk.answer(press) }
        await until { accounts.asked.count == 1 }
        first.cancel()
        accounts.letGo()
        #expect(await desk.answer(press).result == .switched)
        #expect(accounts.asked == ["home"])
    }

    @Test func anOldPressAndABrokenQuestionSwitchNothing() async {
        let desk = desk
        #expect(await desk.answer(press(ago: 121)).result == .expired)
        #expect(await desk.answer(press(ago: -121)).result == .expired)
        #expect(await desk.answer(press(request: nil)).result == .badRequest)
        #expect(await desk.answer(press("", request: "r3")).result == .badRequest)
        #expect(await desk.answer(press(String(repeating: "x", count: 65), request: "r3")).result == .badRequest)
        #expect(await desk.answer(AccountQuestion(ask: .switch, request: "r3", account: "home")).result == .badRequest)
        #expect(await desk.answer(AccountQuestion(ask: .switch, request: "r3", account: "home", pressedAt: .infinity)).result == .badRequest)
        var later = press()
        later.protocol = 2
        #expect(await desk.answer(later).result == .badRequest)
        #expect(accounts.asked.isEmpty)
        // The same request for another account is a mistake of the asker, not a second switch.
        #expect(await desk.answer(press(ago: 119)).result == .switched)
        #expect(await desk.answer(press("work")).result == .badRequest)
        #expect(accounts.asked == ["home"])
    }

    @Test func pressesAreForgottenLaterAndNeverPileUp() async {
        let desk = desk
        for i in 0 ..< AccountDesk.most { _ = await desk.answer(press(request: "p\(i)")) }
        #expect(await desk.answer(press(request: "one more")).result == .busy)
        #expect(accounts.asked.count == AccountDesk.most)
        clock.now += AccountDesk.remembers
        #expect(await desk.answer(press(request: "one more")).result == .switched)
    }

    @Test func theStateSaysWhetherASwitchCanBeAskedFor() async {
        let desk = desk
        func state() async -> AccountAnswer { await desk.answer(AccountQuestion(ask: .state)) }
        #expect(await state() == AccountAnswer(.state, active: "work", busy: false, canSwitch: true))
        accounts.standing.isBusy = true
        #expect(await state() == AccountAnswer(.state, active: "work", busy: true, canSwitch: false, why: .busy))
        accounts.standing = AccountStanding(active: nil, swapToolRunning: true)
        #expect(await state() == AccountAnswer(.state, busy: false, canSwitch: false, why: .otherTool))
    }

    @Test func theStateLooksFirstButNotAllTheTime() async {
        let desk = desk
        func state() async -> AccountAnswer { await desk.answer(AccountQuestion(ask: .state)) }
        for _ in 0 ..< 20 { #expect(await state().active == "work") }
        #expect(accounts.looks == 1)
        clock.now += AccountDesk.lookLasts
        accounts.canRead = false
        #expect(await state() == AccountAnswer(.state, busy: false, canSwitch: true))
        #expect(await state().active == nil)
        #expect(accounts.looks == 2)
        clock.now += AccountDesk.lookLasts
        accounts.canRead = true
        #expect(await state().active == "work")
    }
}
