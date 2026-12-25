import Foundation

/// Signing in another account without touching the login Claude Code uses: `claude auth login` runs in a Zembil tab
/// with `CLAUDE_CONFIG_DIR` pointing at a scratch folder, the user finishes the sign-in in Claude Code's own prompt,
/// and Zembil reads the new login from that folder's keychain item (or file) and config, then removes both.
///
/// Never `logout`: that would revoke the login just read. One sign-in at a time: the folder's path is fixed, so its
/// keychain item has a fixed name, and a run that died half-way is cleaned up by the next.
public struct ScratchSignIn: Sendable {
    public var directory: URL
    public var keychain: any KeychainStore
    public var userName: String
    /// The address the sign-in page is filled in with; nil: the person types it.
    public var email: String?

    public init(directory: URL, keychain: any KeychainStore, userName: String = NSUserName(), email: String? = nil) {
        self.directory = directory
        self.keychain = keychain
        self.userName = userName
        self.email = email
    }

    public static func standardDirectory() -> URL {
        AccountStateFile.standardURL.deletingLastPathComponent().appendingPathComponent("sign-in", isDirectory: true)
    }

    /// The keychain item Claude Code uses for this folder.
    public var keychainService: String { ClaudeHome.keychainService(forConfigDirectory: directory.path) }

    /// What to run in the tab.
    public var command: [String] {
        let login = ["claude", "auth", "login"]
        guard let email, Self.isPlainAddress(email) else { return login }
        return login + ["--email", email]
    }

    /// One word that is an address and no option of the command.
    private static func isPlainAddress(_ text: String) -> Bool {
        text.contains("@") && !text.hasPrefix("-") && text.unicodeScalars.allSatisfy { !CharacterSet.whitespacesAndNewlines.union(.controlCharacters).contains($0) }
    }

    /// Variables to set; `removing` lists the ones to drop from the tab's environment, because they would send the
    /// new login elsewhere or skip the sign-in. `BROWSER=true` keeps Claude Code from opening a browser that is already
    /// signed in to another account: the user opens the link where the right account can sign in.
    public var environment: (set: [String: String], removing: [String]) {
        // l10n-scan: off (environment variable names, not UI)
        (["CLAUDE_CONFIG_DIR": directory.path, "ANTHROPIC_CONFIG_DIR": directory.appendingPathComponent("anthropic").path, "BROWSER": "true"],
         ["CLAUDE_SECURESTORAGE_CONFIG_DIR", "CLAUDE_CODE_OAUTH_TOKEN", "CLAUDE_CODE_OAUTH_REFRESH_TOKEN", "ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN"])
        // l10n-scan: on
    }

    /// An empty folder with no item left from an earlier run.
    public func prepare() throws {
        try cleanUp()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    public enum Failure: Error, Equatable, Sendable { case noLogin, noIdentity }

    /// The login the sign-in left behind and its `oauthAccount`.
    public func collect() throws -> (login: ClaudeCredential, oauthAccount: Data, identity: AccountIdentity) {
        let item = try keychain.read(service: keychainService, account: userName)
        let file = directory.appendingPathComponent(".credentials.json")
        guard let data = item ?? FileManager.default.contents(atPath: file.path) else { throw Failure.noLogin }
        let login = ClaudeCredential(data)
        guard login.hasLogin, !login.isAPIKey else { throw Failure.noLogin }
        let config = directory.appendingPathComponent(".claude.json")
        guard let configData = FileManager.default.contents(atPath: config.path), let id = try LiveLogin.identity(in: configData) else {
            throw Failure.noIdentity
        }
        return (login, id.raw, id.identity)
    }

    public func cleanUp() throws {
        try keychain.delete(service: keychainService, account: userName)
        if FileManager.default.fileExists(atPath: directory.path) { try FileManager.default.removeItem(at: directory) }
    }
}
