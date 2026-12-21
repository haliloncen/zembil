import Foundation

/// What the service runs against. `live(…)` is the real Mac; tests and demos build one from fakes.
public struct AccountEnvironment: Sendable {
    public var home: ClaudeHome
    /// Claude Code's item. On a real Mac `SecurityToolKeychain`: its access list trusts that tool.
    public var claudeKeychain: any KeychainStore
    /// Zembil's own items. On a real Mac `SystemKeychain`.
    public var vaultKeychain: any KeychainStore
    public var vaultService: String
    public var transport: any HTTPTransport
    public var stateFile: AccountStateFile
    /// What happened to the accounts (`AccountHistory`): beside the state file unless given, in memory when the state is.
    public var historyFile: AccountHistoryFile
    public var swapTool: any SwapToolDetecting
    public var signInDirectory: URL
    public var userAgent: String
    public var clock: @Sendable () -> Date
    public var lockTimeout: TimeInterval
    /// The short pause before the second try of a switch; tests take none.
    public var sleep: @Sendable (TimeInterval) async throws -> Void

    public init(home: ClaudeHome, claudeKeychain: any KeychainStore, vaultKeychain: any KeychainStore, vaultService: String = AccountVault.standardService,
                transport: any HTTPTransport, stateFile: AccountStateFile, historyFile: AccountHistoryFile? = nil, swapTool: any SwapToolDetecting,
                // l10n-scan: off (the HTTP user agent, not UI)
                signInDirectory: URL, userAgent: String = "Zembil", clock: @escaping @Sendable () -> Date = { Date() }, lockTimeout: TimeInterval = 9,
                sleep: @escaping @Sendable (TimeInterval) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }) {
                // l10n-scan: on
        self.home = home
        self.claudeKeychain = claudeKeychain
        self.vaultKeychain = vaultKeychain
        self.vaultService = vaultService
        self.transport = transport
        self.stateFile = stateFile
        self.historyFile = historyFile ?? .beside(stateFile)
        self.swapTool = swapTool
        self.signInDirectory = signInDirectory
        self.userAgent = userAgent
        self.clock = clock
        self.lockTimeout = lockTimeout
        self.sleep = sleep
    }

    /// This Mac: the user's home, the login keychain, the network. `persist: false` keeps the state in memory (agent
    /// runs of the app).
    public static func live(persist: Bool, version: String?) -> AccountEnvironment {
        let home = ClaudeHome()
        return AccountEnvironment(home: home, claudeKeychain: SecurityToolKeychain(), vaultKeychain: SystemKeychain(),
                                  transport: URLSessionTransport(), stateFile: AccountStateFile(url: persist ? AccountStateFile.standardURL : nil),
                                  swapTool: SwapToolDetector(),
                                  // l10n-scan: off (the HTTP user agent, not UI)
                                  signInDirectory: ScratchSignIn.standardDirectory(), userAgent: "Zembil/\(version ?? "dev")")
                                  // l10n-scan: on
    }

    func makeEngine() -> AccountEngine {
        AccountEngine(live: LiveLogin(home: home, keychain: claudeKeychain), vault: AccountVault(keychain: vaultKeychain, service: vaultService),
                      api: AnthropicAPI(transport: transport, userAgent: userAgent), locks: ClaudeLocks(home: home, timeout: lockTimeout))
    }
}
