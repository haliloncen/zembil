import CryptoKit
import Foundation

/// Where Claude Code keeps its login on this Mac, for the default profile (no `CLAUDE_CONFIG_DIR`; Zembil is started
/// by launchd and does not see a shell's variables).
public struct ClaudeHome: Sendable, Equatable {
    // l10n-scan: off (the keychain item Claude Code writes, not UI)
    public static let keychainService = "Claude Code-credentials"
    // l10n-scan: on

    public var home: URL
    public var userName: String

    public init(home: URL = URL(fileURLWithPath: NSHomeDirectory()), userName: String = NSUserName()) {
        self.home = home
        self.userName = userName
    }

    public var configDirectory: URL { home.appendingPathComponent(".claude", isDirectory: true) }

    /// `~/.claude.json`, or the older `~/.claude/.config.json` while that one still holds something.
    public var globalConfig: URL {
        let legacy = configDirectory.appendingPathComponent(".config.json")
        if let size = (try? FileManager.default.attributesOfItem(atPath: legacy.path))?[.size] as? NSNumber, size.intValue > 0 {
            return legacy
        }
        return home.appendingPathComponent(".claude.json")
    }

    /// The plain-text copy of the login. Claude Code writes it when the keychain cannot be used; when it exists,
    /// a change of its modification time makes running sessions drop the login they hold.
    public var credentialsFile: URL { configDirectory.appendingPathComponent(".credentials.json") }

    /// Claude Code's own locks (npm proper-lockfile: a directory whose mtime is touched while held), taken in this order.
    public var refreshLock: URL { configDirectory.appendingPathComponent(".oauth_refresh.lock") }
    /// Taken by Claude Code 2.1.35x while it saves its sign-in tokens.
    public var storageWriteLock: URL { configDirectory.appendingPathComponent(".storage-write.lock") }
    public var legacyLock: URL { home.appendingPathComponent(".claude.lock") }
    public var configLock: URL { URL(fileURLWithPath: globalConfig.path + ".lock") }

    /// Newer Claude Code versions can seal the login or split a large one into overflow files beside
    /// `.credentials.json`. Zembil does not know those formats, so it does not switch while they are there.
    public var hasSealedOrSplitLogin: Bool {
        let fm = FileManager.default
        if fm.fileExists(atPath: configDirectory.appendingPathComponent(".credentials.json.sealed").path) { return true }
        let names = (try? fm.contentsOfDirectory(atPath: configDirectory.path)) ?? []
        return names.contains { $0.hasPrefix(".credentials.json.overflow-") }
    }

    public var keychainAccount: String { userName }

    /// The keychain item of a profile started with `CLAUDE_CONFIG_DIR=<directory>`: the variable's text, NFC, SHA-256,
    /// first 8 hex digits.
    public static func keychainService(forConfigDirectory path: String) -> String {
        let normalized = path.precomposedStringWithCanonicalMapping
        let digest = SHA256.hash(data: Data(normalized.utf8)).map { String(format: "%02x", $0) }.joined()
        return "\(keychainService)-\(digest.prefix(8))"
    }
}
