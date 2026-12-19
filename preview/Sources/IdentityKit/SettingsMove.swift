import CoreFoundation
import Foundation

/// The one-time move of the settings when Zembil's bundle identifier changes (1.0.0: `works.halil.terminal.preview` →
/// `works.halil.zembil`).
///
/// A non-sandboxed app keeps its settings in the preference domain named after its bundle identifier, so a new identifier
/// starts with none. At the first launch under the new identifier, before anything reads a setting (main.swift, before
/// `NSApplication`, so that AppKit's per-app language comes along too), every value of the newest earlier domain that has
/// any is copied into the new domain, and a marker (`markerKey`) keeps it to once. The rules:
///
/// - a value the new domain has already is never overwritten;
/// - a new domain with settings of its own (any key that is not the system's, `isZembilKey`) gets nothing: somebody used
///   Zembil under this identifier, and mixing two sets of settings would surprise them;
/// - the earlier domain is only read, never changed or deleted: an older copy still finds its settings;
/// - nothing to copy (a new user) sets the marker as well, so the earlier domains are read once at most.
///
/// Values are read and written through CFPreferences for the current user and any host, where `UserDefaults.standard`
/// keeps them. The domains are names: tests pass throwaway ones, never Zembil's.
public enum SettingsMove {
    // Defaults keys and key prefixes, not words. l10n-scan: off
    /// In the new domain once the move ran: the identifier the settings came from, empty when nothing was copied.
    public static let markerKey = "settingsMovedFrom"

    /// Keys macOS and the frameworks write into an app's domain by themselves (window and status item places, the per-app
    /// language, Sparkle's state). They are copied like the rest, but say nothing about whether somebody used Zembil.
    static let systemPrefixes = ["NS", "Apple", "com.apple.", "SU", "WebKit"]
    // l10n-scan: on

    public enum Outcome: Equatable, Sendable {
        /// `keys` values came from the earlier domain `from`.
        case moved(from: String, keys: Int)
        /// No earlier domain had anything: a new user.
        case nothingEarlier
        /// The new domain had settings of its own: nothing was copied.
        case keptOwnSettings
        /// The marker was there: the move ran before.
        case alreadyDone
        /// The domain is one of the earlier identifiers itself (an old build): nothing is read or written.
        case notMoving
    }

    /// Whether `key` is one of Zembil's own settings rather than something the system wrote.
    public static func isZembilKey(_ key: String) -> Bool {
        key != markerKey && !systemPrefixes.contains { key.hasPrefix($0) }
    }

    /// Moves the settings into `domain` from the first of `earlier` (newest first) that has any, once.
    @discardableResult
    public static func run(into domain: String, from earlier: [String]) -> Outcome {
        guard !domain.isEmpty, !earlier.contains(domain) else { return .notMoving }
        let present = values(in: domain)
        if present[markerKey] != nil { return .alreadyDone }
        if present.keys.contains(where: isZembilKey) {
            write([markerKey: ""], to: domain)
            return .keptOwnSettings
        }
        for id in earlier {
            let old = values(in: id)
            guard !old.isEmpty else { continue }
            var copied = old.filter { $0.key != markerKey && present[$0.key] == nil }
            let count = copied.count
            copied[markerKey] = id
            write(copied, to: domain)
            return .moved(from: id, keys: count)
        }
        write([markerKey: ""], to: domain)
        return .nothingEarlier
    }

    /// Every value stored in the domain itself: not the global domain's, not the registered defaults.
    static func values(in domain: String) -> [String: Any] {
        let id = domain as CFString
        guard let keys = CFPreferencesCopyKeyList(id, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else { return [:] }
        return CFPreferencesCopyMultiple(keys, id, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? [String: Any] ?? [:]
    }

    private static func write(_ values: [String: Any], to domain: String) {
        let id = domain as CFString
        CFPreferencesSetMultiple(values as CFDictionary, nil, id, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        CFPreferencesSynchronize(id, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
    }
}
