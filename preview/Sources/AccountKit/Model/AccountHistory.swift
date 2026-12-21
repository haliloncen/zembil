import Foundation

// What happened to the accounts, kept so the owner can look back ("which switches ran overnight, at what percentage, to
// which account"): switches by hand and automatic ones, failed switches, Claude Code's login changed outside Zembil,
// accounts added and removed, a login refused, every account at its limit. Names only: no token, no e-mail but an
// account's own shown name.

/// An account as the history names it: its id and the name it had when the entry was written (the nickname if set, else
/// the e-mail's part before "@", as the cards show it), so a removed or renamed account still reads right. Views prefer
/// the account's name now when it still exists.
public struct AccountRef: Equatable, Codable, Sendable {
    public var id: AccountID
    public var label: String

    public init(id: AccountID, label: String) {
        self.id = id
        self.label = label
    }

    public init(_ account: Account) { self.init(id: account.id, label: account.name) }
}

/// An account's usage when a decision was taken, before the switch changed anything: each window as it stood then (one
/// whose reset time had passed counts as 0, as auto-switch saw it), nil for a limit the account does not have. `readAt`
/// is when the reading itself was taken.
public struct UsageSnapshot: Equatable, Codable, Sendable {
    public var fiveHour: Double?
    public var weekly: Double?
    public var readAt: Date

    public init(fiveHour: Double?, weekly: Double?, readAt: Date) {
        self.fiveHour = fiveHour
        self.weekly = weekly
        self.readAt = readAt
    }

    /// The reading as it stands at `now`; nil without a reading.
    public init?(_ usage: UsageReading?, at now: Date) {
        guard let usage else { return nil }
        self.init(fiveHour: usage.fiveHour?.percent(at: now), weekly: usage.weekly?.percent(at: now), readAt: usage.fetchedAt)
    }
}

/// One thing that happened to the accounts.
public struct AccountHistoryEntry: Identifiable, Equatable, Codable, Sendable {
    /// Why a switch did not happen, in the words the history uses.
    public enum FailureReason: String, Codable, Sendable, CaseIterable {
        /// The account's login was refused: it has to sign in again.
        case needsSignIn
        /// Claude Code held its lock (it was renewing its login).
        case busy
        case keychain
        /// Claude Code keeps the login sealed or split.
        case unsupportedStorage
        /// The target's token could not be renewed: no connection.
        case network
        /// The target's token could not be renewed: the server failed, asked to wait or gave an unknown answer.
        case server
        /// The switch failed and putting things back failed too.
        case rollbackFailed
        case other

        public init(_ failure: AccountEngine.Failure) {
            self = switch failure {
            case .needsSignIn: .needsSignIn
            case .switchFailed(.busy): .busy
            case .keychain, .switchFailed(.vault), .switchFailed(.liveUnreadable), .live: .keychain
            case .switchFailed(.unsupportedStorage), .unsupportedStorage: .unsupportedStorage
            case .api(.network): .network
            case .api(.server), .api(.rateLimited), .api(.http), .api(.badResponse), .api(.unauthorized): .server
            case .switchFailed(.rollbackFailed): .rollbackFailed
            default: .other
            }
        }
    }

    /// Who Claude Code was signed in as, before or after: a saved account, a login that is not saved, or none at all.
    public enum Login: Equatable, Sendable {
        case account(AccountRef)
        case unsaved
        case signedOut

        /// The saved account, when it is one.
        public var account: AccountRef? { if case let .account(a) = self { a } else { nil } }
    }

    public enum Event: Equatable, Sendable {
        /// `from` is who Claude Code was signed in as; the usages are both accounts' readings as auto-switch (or the person)
        /// saw them when it decided. `trigger` nil: a reason a newer build wrote that this one does not know.
        case switched(from: Login, to: AccountRef, trigger: SwitchRecord.Trigger?, fromUsage: UsageSnapshot?, toUsage: UsageSnapshot?)
        case switchFailed(from: Login, to: AccountRef, trigger: SwitchRecord.Trigger?, reason: FailureReason)
        /// Claude Code's login changed outside Zembil: a `/login`, a sign-out, another tool such as claude-swap.
        case loginChanged(from: Login, to: Login)
        /// Auto-switch found every account at its limit (once per episode); the first is usable again `until`.
        case allExhausted(until: Date?)
        case added(AccountRef)
        case removed(AccountRef)
        /// The account's login was refused while its usage was read: it has to sign in again (once each time it turns so).
        case signInNeeded(AccountRef)
        /// A switch replaced a login that belonged to no saved account; Zembil kept a copy in the keychain.
        case rescuedLogin
    }

    public var id: String
    public var at: Date
    public var event: Event

    public init(id: String = UUID().uuidString.lowercased(), at: Date, event: Event) {
        self.id = id
        self.at = at
        self.event = event
    }

    /// The accounts the entry names.
    public var accounts: [AccountRef] {
        switch event {
        case let .switched(from, to, _, _, _), let .switchFailed(from, to, _, _): [from.account, to].compactMap { $0 }
        case let .loginChanged(from, to): [from.account, to.account].compactMap { $0 }
        case let .added(a), let .removed(a), let .signInNeeded(a): [a]
        case .allExhausted, .rescuedLogin: []
        }
    }

    // The file holds one flat object per entry with its `kind`. A kind this build does not know (a newer build wrote it)
    // fails to decode here and is kept as it is by `AccountHistory` (shown nowhere, never lost). A known kind with a
    // trigger or a reason this build does not know is shown as far as it goes and written back as it was read.
    // A login side is `from` / `to` when it is a saved account; else `fromLogin` / `toLogin` says "signedOut" (no login at
    // all) or "unsaved" (absent: a login that is not saved, as files before `fromLogin` meant).
    // l10n-scan: off (JSON keys and kinds, not UI)
    private enum Keys: String, CodingKey { case id, at, kind, from, to, fromLogin, toLogin, trigger, fromUsage, toUsage, reason, until, account }
    private enum Kind: String, Codable { case switched, switchFailed, loginChanged, allExhausted, added, removed, signInNeeded, rescuedLogin }
    private static let signedOut = "signedOut", unsavedLogin = "unsaved"
    // l10n-scan: on

    private static func login(_ c: KeyedDecodingContainer<Keys>, _ ref: Keys, _ kind: Keys) throws -> Login {
        if let a = try c.decodeIfPresent(AccountRef.self, forKey: ref) { return .account(a) }
        return (try? c.decodeIfPresent(String.self, forKey: kind)) == signedOut ? .signedOut : .unsaved
    }

    private static func encode(_ login: Login, _ c: inout KeyedEncodingContainer<Keys>, _ ref: Keys, _ kind: Keys) throws {
        switch login {
        case let .account(a): try c.encode(a, forKey: ref)
        case .unsaved: try c.encode(unsavedLogin, forKey: kind)
        case .signedOut: try c.encode(signedOut, forKey: kind)
        }
    }

    /// A trigger this build does not know is nil (and noted, so the entry is written back as it was read).
    private static func trigger(_ c: KeyedDecodingContainer<Keys>, _ decoder: any Decoder) throws -> SwitchRecord.Trigger? {
        guard let raw = try c.decodeIfPresent(String.self, forKey: .trigger) else { return nil }
        guard let trigger = SwitchRecord.Trigger(rawValue: raw) else {
            HistoryDecodeNotes.of(decoder)?.lossy = true
            return nil
        }
        return trigger
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        id = try c.decode(String.self, forKey: .id)
        at = try c.decode(Date.self, forKey: .at)
        switch try c.decode(Kind.self, forKey: .kind) {
        case .switched:
            event = .switched(from: try Self.login(c, .from, .fromLogin), to: try c.decode(AccountRef.self, forKey: .to),
                              trigger: try Self.trigger(c, decoder),
                              fromUsage: try? c.decodeIfPresent(UsageSnapshot.self, forKey: .fromUsage),
                              toUsage: try? c.decodeIfPresent(UsageSnapshot.self, forKey: .toUsage))
        case .switchFailed:
            // A reason this build does not know reads as "other": the failure itself is still worth showing.
            let text: String? = (try? c.decodeIfPresent(String.self, forKey: .reason)) ?? nil
            let reason = text.flatMap(FailureReason.init(rawValue:))
            if reason == nil { HistoryDecodeNotes.of(decoder)?.lossy = true }
            event = .switchFailed(from: try Self.login(c, .from, .fromLogin), to: try c.decode(AccountRef.self, forKey: .to),
                                  trigger: try Self.trigger(c, decoder), reason: reason ?? .other)
        case .loginChanged: event = .loginChanged(from: try Self.login(c, .from, .fromLogin), to: try Self.login(c, .to, .toLogin))
        case .allExhausted: event = .allExhausted(until: try c.decodeIfPresent(Date.self, forKey: .until))
        case .added: event = .added(try c.decode(AccountRef.self, forKey: .account))
        case .removed: event = .removed(try c.decode(AccountRef.self, forKey: .account))
        case .signInNeeded: event = .signInNeeded(try c.decode(AccountRef.self, forKey: .account))
        case .rescuedLogin: event = .rescuedLogin
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(id, forKey: .id)
        try c.encode(at, forKey: .at)
        switch event {
        case let .switched(from, to, trigger, fromUsage, toUsage):
            try c.encode(Kind.switched, forKey: .kind)
            try Self.encode(from, &c, .from, .fromLogin)
            try c.encode(to, forKey: .to)
            try c.encodeIfPresent(trigger, forKey: .trigger)
            try c.encodeIfPresent(fromUsage, forKey: .fromUsage)
            try c.encodeIfPresent(toUsage, forKey: .toUsage)
        case let .switchFailed(from, to, trigger, reason):
            try c.encode(Kind.switchFailed, forKey: .kind)
            try Self.encode(from, &c, .from, .fromLogin)
            try c.encode(to, forKey: .to)
            try c.encodeIfPresent(trigger, forKey: .trigger)
            try c.encode(reason, forKey: .reason)
        case let .loginChanged(from, to):
            try c.encode(Kind.loginChanged, forKey: .kind)
            try Self.encode(from, &c, .from, .fromLogin)
            try Self.encode(to, &c, .to, .toLogin)
        case let .allExhausted(until):
            try c.encode(Kind.allExhausted, forKey: .kind)
            try c.encodeIfPresent(until, forKey: .until)
        case let .added(a):
            try c.encode(Kind.added, forKey: .kind)
            try c.encode(a, forKey: .account)
        case let .removed(a):
            try c.encode(Kind.removed, forKey: .kind)
            try c.encode(a, forKey: .account)
        case let .signInNeeded(a):
            try c.encode(Kind.signInNeeded, forKey: .kind)
            try c.encode(a, forKey: .account)
        case .rescuedLogin:
            try c.encode(Kind.rescuedLogin, forKey: .kind)
        }
    }
}

/// The history as it is kept: the entries this build reads, and those a newer build wrote that it cannot read, kept as
/// they are so that older and newer builds share one file without losing each other's entries. Oldest first; at most
/// `maxCount` entries, none older than `maxAge`.
public struct AccountHistory: Sendable {
    public static let maxAge: TimeInterval = 30 * 86400
    public static let maxCount = 1000

    enum Stored: Equatable, Sendable {
        /// An entry this build reads. `raw`: as it was in the file, when this build read part of it its own way (a trigger
        /// or a reason it does not know); written back so, so the newer build that wrote it loses nothing.
        case known(AccountHistoryEntry, raw: JSONValue? = nil)
        /// An entry of a kind this build does not know, as it was in the file.
        case foreign(at: Date, raw: JSONValue)

        var at: Date {
            switch self {
            case let .known(e, _): e.at
            case let .foreign(at, _): at
            }
        }

        /// The same entries, however they are written back.
        static func == (a: Stored, b: Stored) -> Bool {
            switch (a, b) {
            case let (.known(x, _), .known(y, _)): x == y
            case let (.foreign(t, r), .foreign(u, s)): t == u && r == s
            default: false
            }
        }
    }

    private(set) var stored: [Stored] = []
    /// The file's version as read (a newer build's stays when this one writes the file back).
    var version = AccountHistoryFile.version

    public init() {}

    init(stored: [Stored], version: Int = AccountHistoryFile.version) {
        self.stored = stored
        self.version = version
    }

    /// What the views show: the entries this build reads, newest first.
    public var entries: [AccountHistoryEntry] {
        stored.reversed().compactMap { if case let .known(e, _) = $0 { e } else { nil } }
    }

    /// Every entry kept, those of newer builds too.
    public var count: Int { stored.count }

    /// Adds an entry in time order (after any of the same time) and drops what is too old or too many.
    public mutating func append(_ entry: AccountHistoryEntry, now: Date) {
        if let last = stored.last, last.at > entry.at {
            let place = stored.lastIndex { $0.at <= entry.at }.map { $0 + 1 } ?? 0
            stored.insert(.known(entry), at: place)
        } else {
            stored.append(.known(entry))
        }
        prune(now: now)
    }

    /// Drops entries older than `maxAge` and, past `maxCount`, the oldest.
    public mutating func prune(now: Date) {
        let oldest = now.addingTimeInterval(-Self.maxAge)
        stored.removeAll { $0.at < oldest }
        if stored.count > Self.maxCount { stored.removeFirst(stored.count - Self.maxCount) }
    }

    public mutating func removeAll() { stored.removeAll() }
}

extension AccountHistory: Equatable {
    /// The same entries in the same order (the file's version aside).
    public static func == (a: AccountHistory, b: AccountHistory) -> Bool { a.stored == b.stored }
}

/// Notes the decoding of one entry leaves for `AccountHistoryFile`: it read part of the entry its own way.
final class HistoryDecodeNotes: @unchecked Sendable {
    var lossy = false
    // l10n-scan: off (a decoder's user info key, not UI)
    static let key = CodingUserInfoKey(rawValue: "works.halil.zembil.history.notes")!
    // l10n-scan: on
    static func of(_ decoder: any Decoder) -> HistoryDecodeNotes? { decoder.userInfo[key] as? HistoryDecodeNotes }
}

/// A JSON value as it was read: an entry of a newer build, written back unchanged.
enum JSONValue: Codable, Equatable, Sendable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case let .bool(b): try c.encode(b)
        case let .number(n): try c.encode(n)
        case let .string(s): try c.encode(s)
        case let .array(a): try c.encode(a)
        case let .object(o): try c.encode(o)
        }
    }

    subscript(key: String) -> JSONValue? {
        if case let .object(o) = self { return o[key] }
        return nil
    }
}

/// Reads and writes the history as JSON beside the accounts' state (`accounts-history.json`), atomically, readable by the
/// user only. Without a URL nothing is kept on disk (agent runs, tests, demos). A missing or unreadable file is an empty
/// history; an entry this build cannot read is kept as it is and shown nowhere.
public struct AccountHistoryFile: Sendable {
    public let url: URL?

    public init(url: URL?) { self.url = url }

    // l10n-scan: off (a file name, not UI)
    public static let fileName = "accounts-history.json"
    // l10n-scan: on

    /// The history beside a state file: the same folder, `accounts-history.json`; no file when the state has none.
    public static func beside(_ state: AccountStateFile) -> AccountHistoryFile {
        AccountHistoryFile(url: state.url?.deletingLastPathComponent().appendingPathComponent(fileName))
    }

    // l10n-scan: off (JSON keys, not UI)
    private enum Keys: String, CodingKey { case version, entries }
    // l10n-scan: on
    static let version = 1

    /// One entry of the file: one this build reads, or one it keeps as it is.
    private struct Element: Decodable {
        let stored: AccountHistory.Stored?
        init(from decoder: any Decoder) throws {
            let notes = HistoryDecodeNotes.of(decoder)
            notes?.lossy = false
            if let entry = try? AccountHistoryEntry(from: decoder) {
                // Read its own way in part: the file's form is what goes back.
                stored = .known(entry, raw: notes?.lossy == true ? try? JSONValue(from: decoder) : nil)
                return
            }
            // Not ours to read: kept with its time, so it ages out like the others. Without a time it is dropped.
            guard let raw = try? JSONValue(from: decoder), case let .number(seconds)? = raw["at"], seconds.isFinite else {
                stored = nil
                return
            }
            stored = .foreign(at: Date(timeIntervalSince1970: seconds), raw: raw)
        }
    }

    private struct Document: Decodable {
        let elements: [Element]
        let version: Int
        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            // A newer version is read as far as it goes: its entries decode one by one.
            elements = (try? c.decode([Element].self, forKey: .entries)) ?? []
            version = (try? c.decodeIfPresent(Int.self, forKey: .version)) ?? AccountHistoryFile.version
        }
    }

    public func load(now: Date) -> AccountHistory {
        guard let url, let data = try? Data(contentsOf: url) else { return AccountHistory() }
        return Self.decode(data, now: now)
    }

    static func decode(_ data: Data, now: Date) -> AccountHistory {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        decoder.userInfo[HistoryDecodeNotes.key] = HistoryDecodeNotes()
        guard let document = try? decoder.decode(Document.self, from: data) else { return AccountHistory() }
        // In time order (a clock set back while it was written keeps its order among equals).
        let stored = document.elements.compactMap(\.stored).enumerated().sorted { a, b in
            a.element.at != b.element.at ? a.element.at < b.element.at : a.offset < b.offset
        }.map(\.element)
        var history = AccountHistory(stored: stored, version: max(document.version, version))
        history.prune(now: now)
        return history
    }

    /// The file's bytes for a history: compact, keys sorted.
    public static func encode(_ history: AccountHistory) throws -> Data {
        struct Out: Encodable {
            let history: AccountHistory
            func encode(to encoder: any Encoder) throws {
                var c = encoder.container(keyedBy: Keys.self)
                // A newer build's file stays at its version: its entries go back as they were.
                try c.encode(max(history.version, AccountHistoryFile.version), forKey: .version)
                var list = c.nestedUnkeyedContainer(forKey: .entries)
                for item in history.stored {
                    switch item {
                    case let .known(_, raw?): try list.encode(raw)
                    case let .known(e, nil): try list.encode(e)
                    case let .foreign(_, raw): try list.encode(raw)
                    }
                }
            }
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Out(history: history))
    }

    public func save(_ history: AccountHistory) throws {
        try write(try Self.encode(history))
    }

    /// Writes bytes made by `encode`, atomically, 0600 in a 0700 folder.
    public func write(_ data: Data) throws {
        guard let url else { return }
        try AtomicFile.write(data, to: url, mode: 0o600, createDirectory: true)
    }
}

/// Writes the history file one write after another, away from the main thread: a slow or failing disk never stops or
/// delays a switch. A failed write is counted and forgotten; the history stays in memory and the next entry writes it all.
final class HistoryWriter: @unchecked Sendable {
    // l10n-scan: off (a queue's label, not UI)
    private let queue = DispatchQueue(label: "works.halil.zembil.accounts.history", qos: .utility)
    // l10n-scan: on
    private let lock = NSLock()
    private var failed = 0

    func write(_ data: Data, to file: AccountHistoryFile) {
        guard file.url != nil else { return }
        queue.async { [self] in
            do { try file.write(data) } catch {
                lock.lock()
                failed += 1
                lock.unlock()
            }
        }
    }

    /// Writes that failed so far.
    var failures: Int {
        lock.lock()
        defer { lock.unlock() }
        return failed
    }

    /// Returns when every write asked for so far is done (at quit, so the last entry reaches the disk).
    func wait() { queue.sync {} }
}
