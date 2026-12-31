import AccountKit
import Foundation

/// What the desk needs of the accounts: `AccountService`, or a stand-in in tests.
@MainActor
public protocol AccountSwitching: AnyObject {
    var standing: AccountStanding { get }
    /// Reads who is signed in now; false when that cannot be read.
    func look() async -> Bool
    func switchAsked(to id: AccountID) async -> HandSwitch
}

public struct AccountStanding: Equatable, Sendable {
    public var active: AccountID?
    public var isOn = true
    public var isBusy = false
    public var swapToolRunning = false

    public init(active: AccountID? = nil, isOn: Bool = true, isBusy: Bool = false, swapToolRunning: Bool = false) {
        self.active = active
        self.isOn = isOn
        self.isBusy = isBusy
        self.swapToolRunning = swapToolRunning
    }
}

extension AccountService: AccountSwitching {
    public var standing: AccountStanding {
        AccountStanding(active: accountInUse, isOn: settings.enabled, isBusy: activity != .idle, swapToolRunning: swapToolRunning)
    }

    /// The switch by hand itself: the same locks, proof, way back, history and words.
    public func switchAsked(to id: AccountID) async -> HandSwitch { await switchByHand(to: id, looksFirst: true) }
}

/// Answers a companion app's questions. One press of the person is one switch, however often it is asked about.
@MainActor
public final class AccountDesk {
    /// A press older than this switches nothing: a Mac that slept does not act on a tap of last night when it wakes.
    public static let pressLasts: TimeInterval = 120
    /// The same request is known this long.
    public static let remembers: TimeInterval = 600
    /// Far more presses than a person makes in that time.
    static let most = 100

    private let accounts: any AccountSwitching
    private let clock: () -> Date
    private var asked: [String: Asked] = [:]
    private struct Asked {
        var account: String
        var at: Date
        var switching: Task<AccountAnswer, Never>
        var isOver = false
    }

    public init(accounts: any AccountSwitching, clock: @escaping () -> Date = { Date() }) {
        self.accounts = accounts
        self.clock = clock
    }

    // The reasons are for the program that asks, not words for a person. l10n-scan: off
    public func answer(_ question: AccountQuestion) async -> AccountAnswer {
        guard question.protocol == AccountQuestion.version else { return AccountAnswer(.badRequest, request: question.request, reason: "protocol") }
        switch question.ask {
        case .state: return await state()
        case .switch:
            guard let request = question.request, (1 ... 64).contains(request.utf8.count), let account = question.account, (1 ... 64).contains(account.utf8.count),
                  let pressedAt = question.pressedAt, pressedAt.isFinite else { return AccountAnswer(.badRequest, request: question.request, reason: "fields") }
            return await answer(request: request, account: account, pressedAt: Date(timeIntervalSince1970: pressedAt))
        }
    }

    /// A look starts the keychain tool: not more often than this, however often a companion asks.
    static let lookLasts: TimeInterval = 3
    private var lastLook: (at: Date, read: Bool)?

    private func state() async -> AccountAnswer {
        let now = clock()
        var read = true
        if let last = lastLook, abs(now.timeIntervalSince(last.at)) < Self.lookLasts { read = last.read } else {
            read = await accounts.look()
            lastLook = (now, read)
        }
        let s = accounts.standing
        let why: AccountAnswer.Why? = !s.isOn ? .off : s.swapToolRunning ? .otherTool : s.isBusy ? .busy : nil
        return AccountAnswer(.state, active: read ? s.active?.raw : nil, busy: s.isBusy, canSwitch: why == nil, why: why)
    }

    private func answer(request: String, account: String, pressedAt: Date) async -> AccountAnswer {
        let now = clock()
        asked = asked.filter { !$0.value.isOver || abs(now.timeIntervalSince($0.value.at)) < Self.remembers }
        // Before the press's age: the second question about a slow switch may come late.
        if let known = asked[request] {
            guard known.account == account else { return AccountAnswer(.badRequest, request: request, reason: "request") }
            // What became of it is the first one's; the account in use is today's: the person may have gone on since.
            var answer = await known.switching.value
            answer.active = accounts.standing.active?.raw
            return answer
        }
        guard abs(now.timeIntervalSince(pressedAt)) <= Self.pressLasts else { return AccountAnswer(.expired, request: request, active: accounts.standing.active?.raw) }
        guard asked.count < Self.most else { return AccountAnswer(.busy, request: request, active: accounts.standing.active?.raw) }
        // Kept before anything waits, so that the same request coming in meanwhile finds it. A task of its own: a companion
        // that gave up waiting does not stop a switch halfway.
        let switching = Task { [accounts] in
            Self.answer(await accounts.switchAsked(to: AccountID(account)), request: request, active: accounts.standing.active)
        }
        asked[request] = Asked(account: account, at: now, switching: switching)
        let answer = await switching.value
        asked[request]?.isOver = true
        return answer
    }

    // l10n-scan: on

    static func answer(_ end: HandSwitch, request: String, active: AccountID?) -> AccountAnswer {
        let result: AccountAnswer.Result = switch end {
        case .switched: .switched
        case .already: .already
        case .busy: .busy
        case .needsSignIn: .signIn
        case .offline: .offline
        case .noAccount: .noAccount
        case .swapTool, .off: .unavailable
        case .failed: .failed
        }
        let reason: String? = if case let .failed(why) = end { why.rawValue } else { nil }
        let why: AccountAnswer.Why? = switch end {
        case .swapTool: .otherTool
        case .off: .off
        default: nil
        }
        return AccountAnswer(result, request: request, active: active?.raw, why: why, reason: reason)
    }
}
