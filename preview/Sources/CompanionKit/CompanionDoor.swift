import Foundation

/// Where a companion app reaches Zembil on this Mac: open while Zembil runs with the Claude accounts on. Who asks is
/// settled before a word of the question is read; a program that is not trusted gets no answer at all.
@MainActor
public final class CompanionDoor {
    private var port: LocalPort?
    private let desk: AccountDesk
    private let name: String
    private let trusts: ProgramSignature?
    /// One line per question for the log: what was asked and what came of it, never an account.
    public var onTrace: (@MainActor (String) -> Void)?

    /// `name` and `trusts` are for tests and `companion-demo`. Without `trusts` (a build that is not a released
    /// Zembil) the door stays closed.
    public init(accounts: any AccountSwitching, name: String = ZembilAccounts.name, trusts: ProgramSignature? = .companion()) {
        desk = AccountDesk(accounts: accounts)
        self.name = name
        self.trusts = trusts
    }

    public var isOpen: Bool { port != nil }

    /// Opens or closes; safe to call again with the same answer.
    public func setOpen(_ open: Bool) {
        waiting?.cancel()
        waiting = nil
        guard open else {
            port?.close()
            port = nil
            return
        }
        guard port == nil, !replaced, let trusts else { return }
        port = listen(trusts)
        guard port == nil else { return }
        // A Zembil that is just ending (an update restarts it) may still have the name.
        if !saidTaken { trace("the name is taken, closed for now") }
        saidTaken = true
        waiting = Task { [weak self, retry] in
            guard (try? await Task.sleep(for: retry)) != nil else { return }
            self?.setOpen(true)
        }
    }

    private var waiting: Task<Void, Never>?
    private var saidTaken = false
    private var replaced = false

    /// This Zembil was replaced on disk while it runs: a companion could no longer believe its answers, so it switches
    /// nothing either. Closed until Zembil is started again.
    private func closeForGood() {
        guard !replaced else { return }
        replaced = true
        setOpen(false)
        trace("Zembil was replaced on disk, closed until it is started again") // l10n-scan: ignore
    }

    var retry: Duration = .seconds(5)

    private func listen(_ trusts: ProgramSignature) -> LocalPort? {
        LocalPort(name: name) { [weak self] words, sender, answer in
            guard trusts.holds(for: sender) else {
                Task { @MainActor in self?.refused() }
                return
            }
            guard ProgramSignature.isWhole() else {
                // The answer goes unsaid after the name is given up, so that the companion hears "not running" next.
                Task { @MainActor in
                    self?.closeForGood()
                    withExtendedLifetime(answer) {}
                }
                return
            }
            // l10n-scan: off (for the program that asks)
            let question = try? JSONDecoder().decode(AccountQuestion.self, from: words)
            Task { @MainActor in
                guard let self else { return }
                let reply = if let question { await self.desk.answer(question) } else { AccountAnswer(.badRequest, reason: "words") }
                self.trace("\(question?.ask.rawValue ?? "?") → \(reply.result.rawValue)" + (reply.reason.map { " (\($0))" } ?? ""))
                if let words = try? JSONEncoder().encode(reply) { answer(words) }
            }
            // l10n-scan: on
        }
    }

    // l10n-scan: off (the log's words)
    private func trace(_ line: String) { onTrace?("companion: \(line)") }

    private var lastRefusal: ContinuousClock.Instant?
    /// At most once a minute, so that a program that keeps trying cannot fill the log.
    private func refused() {
        let now = ContinuousClock.now
        if let last = lastRefusal, now - last < .seconds(60) { return }
        lastRefusal = now
        trace("an unknown program was not answered")
    }
    // l10n-scan: on
}
