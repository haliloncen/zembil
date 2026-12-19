import Foundation

/// Zembil's keychain items: one per saved account, holding its login together with its `oauthAccount`, so that the
/// two are always written as one and cannot drift apart.
public struct AccountVault: Sendable {
    public static let standardService = "works.halil.zembil.accounts"

    public var keychain: any KeychainStore
    public var service: String

    public init(keychain: any KeychainStore, service: String = AccountVault.standardService) {
        self.keychain = keychain
        self.service = service
    }

    public struct Entry: Codable, Sendable, Equatable {
        public var version = 1
        /// Claude Code's login JSON, as text.
        public var credential: String
        /// The `oauthAccount` object, as JSON text.
        public var oauthAccount: String

        public init(credential: ClaudeCredential, oauthAccount: Data) {
            self.credential = credential.text
            self.oauthAccount = String(decoding: oauthAccount, as: UTF8.self)
        }

        public var login: ClaudeCredential { ClaudeCredential(text: credential) }
        public var oauthAccountData: Data { Data(oauthAccount.utf8) }
    }

    public func read(_ id: AccountID) throws -> Entry? {
        try read(name: id.raw)
    }

    public func write(_ entry: Entry, for id: AccountID) throws {
        try write(entry, name: id.raw)
    }

    public func delete(_ id: AccountID) throws {
        try keychain.delete(service: service, account: id.raw)
    }

    /// Keeps a login that belonged to no saved account under a name of its own, so a switch never loses one.
    public func rescue(_ entry: Entry, at date: Date) throws -> String {
        let stamp = ISO8601DateFormatter().string(from: date)
        let name = "rescued.\(stamp).\(UUID().uuidString.prefix(6).lowercased())"
        try write(entry, name: name)
        return name
    }

    public func readRescued(_ name: String) throws -> Entry? { try read(name: name) }
    public func deleteRescued(_ name: String) throws { try keychain.delete(service: service, account: name) }

    private func read(name: String) throws -> Entry? {
        guard let data = try keychain.read(service: service, account: name) else { return nil }
        return try JSONDecoder().decode(Entry.self, from: data)
    }

    private func write(_ entry: Entry, name: String) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        try keychain.write(try encoder.encode(entry), service: service, account: name)
    }
}
