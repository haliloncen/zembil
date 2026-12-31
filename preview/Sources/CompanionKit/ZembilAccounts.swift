import Bootstrap
import Darwin
import Foundation

/// The companion app's side: asks the Zembil that runs on this Mac. Works in an app that carries the mark
/// (`ProgramSignature.mark`) and is signed as Zembil is.
///
/// A companion app takes this file with LocalMessage, ProgramSignature and AccountQuestion; they need nothing else.
public struct ZembilAccounts: Sendable {
    public enum Problem: Error, Equatable, Sendable {
        /// Zembil is closed, older than this, or its Claude accounts are off.
        case notRunning
        /// Zembil runs but does not answer this program: its signature or the mark is missing.
        case refused
        /// This program was replaced on disk since it started, so nobody can check it: it has to be started again.
        case replaced
        /// Somebody else answered under Zembil's name; the answer was thrown away.
        case notZembil
        /// No answer in time. The switch may still happen: ask again with the same request.
        case noAnswer
        case badAnswer
    }

    /// The name in the user's login session.
    // l10n-scan: off (a service name, not words)
    public static let name = "works.halil.zembil.companion"
    // l10n-scan: on

    var name: String
    var trusts: ProgramSignature?

    /// `name` and `trusts` are for tests and the made-up Zembil of `companion-demo`.
    public init(name: String = ZembilAccounts.name, trusts: ProgramSignature? = .zembil()) {
        self.name = name
        self.trusts = trusts
    }

    public func state(wait: TimeInterval = 10) async throws(Problem) -> AccountAnswer {
        try await ask(AccountQuestion(ask: .state), wait: wait)
    }

    /// `request`: a new one for each press; the same one to ask again after `noAnswer`.
    public func switchTo(_ account: String, request: UUID, pressedAt: Date, wait: TimeInterval = 90) async throws(Problem) -> AccountAnswer {
        try await ask(AccountQuestion(ask: .switch, request: request.uuidString, account: account, pressedAt: pressedAt.timeIntervalSince1970), wait: wait)
    }

    public func ask(_ question: AccountQuestion, wait: TimeInterval) async throws(Problem) -> AccountAnswer {
        guard let words = try? JSONEncoder().encode(question) else { throw .badAnswer }
        let result = await withCheckedContinuation { (done: CheckedContinuation<Result<Data, Problem>, Never>) in
            // Waiting blocks a thread: not one of the cooperative pool's.
            Thread.detachNewThread { done.resume(returning: exchange(words, wait: wait)) }
        }
        let said = try result.get()
        guard let answer = try? JSONDecoder().decode(AccountAnswer.self, from: said) else { throw .badAnswer }
        return answer
    }

    /// For tests: asks and does not wait. The answer finds nobody.
    public func sendOnly(_ question: AccountQuestion) -> Bool {
        var service = mach_port_t(0)
        guard let words = try? JSONEncoder().encode(question), bootstrap_look_up(LocalMessage.session, name, &service) == KERN_SUCCESS else { return false }
        defer { LocalMessage.drop(service) }
        return LocalMessage.send(words, to: service, remote: MACH_MSG_TYPE_COPY_SEND, timeout: 5000) == KERN_SUCCESS
    }

    /// Sends `words` and waits for the answer; blocks.
    func exchange(_ words: Data, wait: TimeInterval) -> Result<Data, Problem> {
        guard let trusts else { return .failure(.refused) }
        guard ProgramSignature.isWhole() else { return .failure(.replaced) }
        var service = mach_port_t(0), mine = mach_port_t(0)
        guard bootstrap_look_up(LocalMessage.session, name, &service) == KERN_SUCCESS else { return .failure(.notRunning) }
        defer { LocalMessage.drop(service) }
        guard mach_port_allocate(mach_task_self_, MACH_PORT_RIGHT_RECEIVE, &mine) == KERN_SUCCESS else { return .failure(.noAnswer) }
        defer { mach_port_mod_refs(mach_task_self_, mine, MACH_PORT_RIGHT_RECEIVE, -1) }
        switch LocalMessage.send(words, to: service, remote: MACH_MSG_TYPE_COPY_SEND, answerTo: mine, timeout: 5000) {
        case KERN_SUCCESS: break
        case MACH_SEND_INVALID_DEST: return .failure(.notRunning)
        default: return .failure(.noAnswer)
        }
        switch LocalMessage.receive(from: mine, timeout: mach_msg_timeout_t(max(1, min(wait, 600)) * 1000)) {
        case let .message(m):
            LocalMessage.drop(m.answer)
            return trusts.holds(for: m.sender) ? .success(m.words) : .failure(.notZembil)
        // The kernel's own note that the right to answer was thrown away: Zembil refused, or ended before it could answer.
        case .notOurs:
            var still = mach_port_t(0)
            guard bootstrap_look_up(LocalMessage.session, name, &still) == KERN_SUCCESS else { return .failure(.noAnswer) }
            LocalMessage.drop(still)
            return .failure(.refused)
        case .none: return .failure(.noAnswer)
        }
    }
}
