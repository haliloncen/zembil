import Foundation

/// The login Claude Code uses now: its keychain item (or, without one, its plain-text file) and the `oauthAccount`
/// entry of its global config.
public struct LiveLogin: Sendable {
    public var home: ClaudeHome
    public var keychain: any KeychainStore

    public init(home: ClaudeHome, keychain: any KeychainStore) {
        self.home = home
        self.keychain = keychain
    }

    public enum Failure: Error, Equatable, Sendable {
        case keychain(KeychainError)
        case file(Int32)
        case config(JSONSplice.Failure)
    }

    /// Where the login was found.
    public enum Store: Equatable, Sendable { case keychain, file, none }

    /// Keychain first, as Claude Code reads it; the file when there is no item.
    public func readCredential() throws(Failure) -> (credential: ClaudeCredential?, store: Store) {
        let item: Data?
        do { item = try keychain.read(service: ClaudeHome.keychainService, account: home.keychainAccount) } catch let e as KeychainError {
            throw .keychain(e)
        } catch { throw .keychain(.failed(-1)) }
        if let item { return (ClaudeCredential(item), .keychain) }
        let file = home.credentialsFile
        guard FileManager.default.fileExists(atPath: file.path) else { return (nil, .none) }
        guard let data = try? Data(contentsOf: file) else { throw .file(errno) }
        return (ClaudeCredential(data), .file)
    }

    /// Writes where Claude Code will read it. With a keychain item, the item is replaced in place, and a plain-text
    /// file that already exists is rewritten too: its new modification time makes running sessions take the new
    /// login. A file is never created when there was none.
    public func writeCredential(_ credential: ClaudeCredential, store: Store) throws(Failure) {
        let file = home.credentialsFile
        let fileExists = FileManager.default.fileExists(atPath: file.path)
        if store == .file && fileExists {
            do { try AtomicFile.write(credential.data, to: file, mode: 0o600) } catch { throw .file(errno) }
            return
        }
        do { try keychain.write(credential.data, service: ClaudeHome.keychainService, account: home.keychainAccount) } catch let e as KeychainError {
            throw .keychain(e)
        } catch { throw .keychain(.failed(-1)) }
        if fileExists {
            do { try AtomicFile.write(credential.data, to: file, mode: 0o600) } catch { throw .file(errno) }
        }
    }

    /// Removes the keychain item (rolling back a switch that created it).
    func deleteCredentialItem() throws(Failure) {
        do { try keychain.delete(service: ClaudeHome.keychainService, account: home.keychainAccount) } catch let e as KeychainError {
            throw .keychain(e)
        } catch { throw .keychain(.failed(-1)) }
    }

    /// The global config's bytes; an empty object when Claude Code has not written one yet.
    public func readConfig() throws(Failure) -> Data {
        let url = home.globalConfig
        guard FileManager.default.fileExists(atPath: url.path) else { return Data("{}".utf8) }
        do { return try Data(contentsOf: url) } catch { throw .file(errno) }
    }

    public func writeConfig(_ data: Data) throws(Failure) {
        do { try AtomicFile.write(data, to: home.globalConfig, mode: 0o600) } catch { throw .file(errno) }
    }

    /// The `oauthAccount` value's bytes and what it says, or nil when the config names no login.
    public static func identity(in config: Data) throws(Failure) -> (identity: AccountIdentity, raw: Data)? {
        let raw: Data?
        do { raw = try JSONSplice.value(of: "oauthAccount", in: config) } catch let e as JSONSplice.Failure { throw .config(e) } catch {
            throw .config(.notAnObject)
        }
        guard let raw, let object = (try? JSONSerialization.jsonObject(with: raw)) as? [String: Any],
              let identity = AccountIdentity(oauthAccount: object) else { return nil }
        return (identity, raw)
    }

    /// The config with another account's `oauthAccount`; every other byte stays.
    public static func config(_ config: Data, with oauthAccount: Data) throws(Failure) -> Data {
        let out: Data
        do { out = try JSONSplice.replacing("oauthAccount", with: oauthAccount, in: config) } catch let e as JSONSplice.Failure { throw .config(e) } catch {
            throw .config(.notAnObject)
        }
        // The result must still be JSON that Claude Code can read.
        guard (try? JSONSerialization.jsonObject(with: out)) is [String: Any] else { throw .config(.malformed(at: 0)) }
        return out
    }
}
