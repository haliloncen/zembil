import Foundation

/// How auto-switch picks the next account.
public enum SwitchStrategy: String, Codable, Sendable, CaseIterable {
    /// The highest account in the list that has room; with `returnToPriority`, back to a higher one once it has room again.
    case priority
    /// The account with the most room left.
    case mostRoom
}

/// The rules of the automatic switch, as the settings hold them. The app keeps them with its other settings (they travel in
/// settings files); the service keeps a copy in its state so that it decides the same way before the app has told it.
public struct AutoSwitchRules: Equatable, Codable, Sendable {
    /// Leave an account when its 5-hour window reaches this percentage.
    public var fiveHourLine: Double = 90
    /// The weekly window is the budget: it may run closer to its ceiling.
    public var weeklyLine: Double = 95
    public var strategy = SwitchStrategy.priority
    /// By priority: once a higher account has room again (its window reset), go back to it.
    public var returnToPriority = true
    /// A candidate has to have this many points more room than the account it replaces.
    public var minimumGain: Double = 10
    /// At least this long between two automatic switches, unless the active account is at its limit.
    public var cooldown: TimeInterval = 300
    /// A reading older than this decides nothing: the account counts as unknown until it is read again.
    public var staleAfter: TimeInterval = 20 * 60

    public init() {}

    public init(fiveHourLine: Double = 90, weeklyLine: Double = 95, strategy: SwitchStrategy = .priority, returnToPriority: Bool = true,
                minimumGain: Double = 10, cooldown: TimeInterval = 300, staleAfter: TimeInterval = 20 * 60) {
        self.fiveHourLine = fiveHourLine
        self.weeklyLine = weeklyLine
        self.strategy = strategy
        self.returnToPriority = returnToPriority
        self.minimumGain = minimumGain
        self.cooldown = cooldown
        self.staleAfter = staleAfter
    }

    public static let lineRange: ClosedRange<Double> = 50 ... 99
    public static let gainRange: ClosedRange<Double> = 0 ... 30
    /// Seconds: none up to half an hour.
    public static let cooldownRange: ClosedRange<Double> = 0 ... 1800
    /// Seconds: 5 minutes up to an hour. Below 5 minutes every saved account would be stale between two of its readings.
    public static let staleRange: ClosedRange<Double> = 300 ... 3600

    /// Every value inside its range; a value that is not a number takes the default.
    public var clamped: AutoSwitchRules {
        func clamp(_ v: Double, _ r: ClosedRange<Double>, _ d: Double) -> Double { v.isFinite ? Swift.min(r.upperBound, Swift.max(r.lowerBound, v)) : d }
        let d = AutoSwitchRules()
        return AutoSwitchRules(fiveHourLine: clamp(fiveHourLine, Self.lineRange, d.fiveHourLine), weeklyLine: clamp(weeklyLine, Self.lineRange, d.weeklyLine),
                               strategy: strategy, returnToPriority: returnToPriority, minimumGain: clamp(minimumGain, Self.gainRange, d.minimumGain),
                               cooldown: clamp(cooldown, Self.cooldownRange, d.cooldown), staleAfter: clamp(staleAfter, Self.staleRange, d.staleAfter))
    }

    public var lines: Lines { Lines(fiveHour: fiveHourLine, weekly: weeklyLine) }
}

/// The user's choices. The whole feature is off until they turn it on.
public struct AccountSettings: Equatable, Codable, Sendable {
    public var enabled = false
    public var autoSwitch = false
    public var rules = AutoSwitchRules()
    /// Seconds between two readings of the active account, and the shortest gap a press of Refresh waits for. The owner
    /// sets it in the accounts panel. Never under 3 minutes: Anthropic's usage endpoint answers about 30 questions per
    /// account in a sliding hour (claude-swap's measurement, `poll_policy.py`), and 30 s ran into a 429 after two readings
    /// (Zembil's own log, 2026-12-18 23:48). claude-swap's "30 s" repaints its menu; its readings are 180 s apart at least.
    public var readEvery: TimeInterval = PollSchedule.floor {
        didSet { readEvery = Self.clampedReadEvery(readEvery) }
    }

    public init() {}

    /// The intervals the panel offers (owner, 2026-12-18: clear choices rather than a slider; 2026-12-19: 3 minutes at
    /// the shortest, after the 429s at 30 s).
    public static let readEveryChoices: [TimeInterval] = [180, 300, 600, 900]
    /// 3 up to 15 minutes. 15 is also where a reading would turn stale (¾ of the 20 minute stale age).
    public static let readEveryRange: ClosedRange<Double> = 180 ... 900
    /// The nearest of the choices: a file written by the slider of 202612181729 may hold any second in between, and one
    /// from before 2026-12-19 may hold 30 s or 1 minute, which both become 3 minutes. A value that is not a number takes
    /// the default.
    static func clampedReadEvery(_ v: Double) -> Double {
        guard v.isFinite else { return PollSchedule.floor }
        return readEveryChoices.min { abs($0 - v) < abs($1 - v) } ?? PollSchedule.floor
    }

    // The rules' fields, as the policy and the views read them.
    public var fiveHourLine: Double {
        get { rules.fiveHourLine }
        set { rules.fiveHourLine = newValue }
    }
    public var weeklyLine: Double {
        get { rules.weeklyLine }
        set { rules.weeklyLine = newValue }
    }
    /// The minimum gain, under its first name.
    public var margin: Double {
        get { rules.minimumGain }
        set { rules.minimumGain = newValue }
    }
    public var cooldown: TimeInterval {
        get { rules.cooldown }
        set { rules.cooldown = newValue }
    }

    public var lines: Lines { rules.lines }

    public static let lineRange = AutoSwitchRules.lineRange

    // State files from before the rules (pack6) keep `fiveHourLine`, `weeklyLine`, `margin` and `cooldown` at the top
    // level; every key may be missing. A file that decodes with fewer keys must never lose the accounts around it.
    // l10n-scan: off (JSON keys, not UI)
    private enum Keys: String, CodingKey { case enabled, autoSwitch, fiveHourLine, weeklyLine, margin, cooldown, strategy, returnToPriority, staleAfter, readEvery }
    // l10n-scan: on

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? false
        autoSwitch = (try? c.decodeIfPresent(Bool.self, forKey: .autoSwitch)) ?? false
        var r = AutoSwitchRules()
        if let v = try? c.decodeIfPresent(Double.self, forKey: .fiveHourLine) { r.fiveHourLine = v }
        if let v = try? c.decodeIfPresent(Double.self, forKey: .weeklyLine) { r.weeklyLine = v }
        if let v = try? c.decodeIfPresent(Double.self, forKey: .margin) { r.minimumGain = v }
        if let v = try? c.decodeIfPresent(Double.self, forKey: .cooldown) { r.cooldown = v }
        if let v = try? c.decodeIfPresent(SwitchStrategy.self, forKey: .strategy) { r.strategy = v }
        if let v = try? c.decodeIfPresent(Bool.self, forKey: .returnToPriority) { r.returnToPriority = v }
        if let v = try? c.decodeIfPresent(Double.self, forKey: .staleAfter) { r.staleAfter = v }
        rules = r.clamped
        // didSet does not run in the type's own initializer: clamp here.
        if let v = try? c.decodeIfPresent(Double.self, forKey: .readEvery) { readEvery = Self.clampedReadEvery(v) }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(enabled, forKey: .enabled)
        try c.encode(autoSwitch, forKey: .autoSwitch)
        try c.encode(rules.fiveHourLine, forKey: .fiveHourLine)
        try c.encode(rules.weeklyLine, forKey: .weeklyLine)
        try c.encode(rules.minimumGain, forKey: .margin)
        try c.encode(rules.cooldown, forKey: .cooldown)
        try c.encode(rules.strategy, forKey: .strategy)
        try c.encode(rules.returnToPriority, forKey: .returnToPriority)
        try c.encode(rules.staleAfter, forKey: .staleAfter)
        try c.encode(readEvery, forKey: .readEvery)
    }
}

public struct SwitchRecord: Equatable, Codable, Sendable {
    /// `priority`: back to a higher account in the list that has room again. `loginRefused`: the login of the account left
    /// was over (its time was up, Claude Code gave it up or emptied it, or the server refused it twice).
    public enum Trigger: String, Codable, Sendable { case manual, fiveHour, weekly, exhausted, priority, loginRefused }
    public var from: AccountID?
    public var to: AccountID
    public var at: Date
    public var trigger: Trigger

    public init(from: AccountID?, to: AccountID, at: Date, trigger: Trigger) {
        self.from = from
        self.to = to
        self.at = at
        self.trigger = trigger
    }

    // Builds from before the rules know four triggers and would refuse the whole state file for a fifth: `trigger` keeps
    // a value they know (the later ones are automatic switches, as `fiveHour` is), `kind` the real one, which a build that
    // does not know it leaves aside.
    // l10n-scan: off (JSON keys, not UI)
    private enum Keys: String, CodingKey { case from, to, at, trigger, kind }
    // l10n-scan: on

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        from = try c.decodeIfPresent(AccountID.self, forKey: .from)
        to = try c.decode(AccountID.self, forKey: .to)
        at = try c.decode(Date.self, forKey: .at)
        let kind = (try? c.decodeIfPresent(String.self, forKey: .kind)).flatMap { $0.flatMap(Trigger.init(rawValue:)) }
        let old = (try? c.decodeIfPresent(String.self, forKey: .trigger)).flatMap { $0.flatMap(Trigger.init(rawValue:)) }
        trigger = kind ?? old ?? .fiveHour
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encodeIfPresent(from, forKey: .from)
        try c.encode(to, forKey: .to)
        try c.encode(at, forKey: .at)
        try c.encode([.priority, .loginRefused].contains(trigger) ? Trigger.fiveHour : trigger, forKey: .trigger)
        try c.encode(trigger, forKey: .kind)
    }
}

/// Everything that is written to disk. No tokens: those are in the keychain.
public struct AccountsState: Equatable, Codable, Sendable {
    public static let version = 1

    public var version = AccountsState.version
    public var accounts: [Account] = []
    public var settings = AccountSettings()
    public var lastSwitch: SwitchRecord?
    /// Copies of logins that belonged to no saved account when a switch replaced them (vault names).
    public var rescued: [String] = []

    public init() {}

    // l10n-scan: off (JSON keys, not UI)
    private enum Keys: String, CodingKey { case version, accounts, settings, lastSwitch, rescued }
    // l10n-scan: on

    /// Lenient: an account, a setting or a record this build cannot read is left out, never the rest with it.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        version = try c.decode(Int.self, forKey: .version)
        accounts = ((try? c.decodeIfPresent([Lenient<Account>].self, forKey: .accounts)) ?? []).compactMap(\.value)
        settings = (try? c.decodeIfPresent(AccountSettings.self, forKey: .settings)) ?? AccountSettings()
        lastSwitch = try? c.decodeIfPresent(SwitchRecord.self, forKey: .lastSwitch)
        rescued = (try? c.decodeIfPresent([String].self, forKey: .rescued)) ?? []
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(version, forKey: .version)
        try c.encode(accounts, forKey: .accounts)
        try c.encode(settings, forKey: .settings)
        try c.encodeIfPresent(lastSwitch, forKey: .lastSwitch)
        try c.encode(rescued, forKey: .rescued)
    }

    /// The accounts in priority order: the list's own order, the first is the most wanted.
    public func priority(of id: AccountID) -> Int? { index(of: id).map { $0 + 1 } }

    public func account(_ id: AccountID?) -> Account? { id.flatMap { id in accounts.first { $0.id == id } } }
    public func index(of id: AccountID) -> Int? { accounts.firstIndex { $0.id == id } }

    /// The saved account that holds this identity.
    public func account(matching identity: AccountIdentity) -> Account? {
        accounts.first { $0.identity.isSameAccount(as: identity) }
    }
}

/// One element of a list that may fail to decode on its own.
struct Lenient<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: any Decoder) throws { value = try? T(from: decoder) }
}

/// Reads and writes the state as JSON, atomically, readable by the user only. Without a URL it keeps nothing
/// (agent runs and tests).
public struct AccountStateFile: Sendable {
    public let url: URL?

    public init(url: URL?) { self.url = url }

    public static var standardURL: URL {
        // l10n-scan: off (folder and file names, not UI)
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("Zembil", isDirectory: true).appendingPathComponent("accounts.json")
        // l10n-scan: on
    }

    public func load() -> AccountsState {
        guard let url, let data = try? Data(contentsOf: url) else { return AccountsState() }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        guard let state = try? decoder.decode(AccountsState.self, from: data), state.version <= AccountsState.version else {
            return AccountsState()
        }
        return state
    }

    public func save(_ state: AccountsState) throws {
        guard let url else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try AtomicFile.write(try encoder.encode(state), to: url, mode: 0o600, createDirectory: true)
    }
}

/// Write to a sibling file, then rename over the target: a reader sees the old file or the new one, never half.
enum AtomicFile {
    static func write(_ data: Data, to url: URL, mode: mode_t? = nil, createDirectory: Bool = false) throws {
        let fm = FileManager.default
        let dir = url.deletingLastPathComponent()
        if createDirectory { try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
        // Keep the target's permissions; a new file gets `mode` or 0600.
        let existing = (try? fm.attributesOfItem(atPath: url.path)[.posixPermissions] as? NSNumber)?.uint16Value
        let perms = mode_t(existing ?? UInt16(mode ?? 0o600))
        // l10n-scan: off (a temporary file's name, not UI)
        let tmp = dir.appendingPathComponent(".\(url.lastPathComponent).zembil-\(UUID().uuidString.prefix(8)).tmp")
        // l10n-scan: on
        let fd = open(tmp.path, O_WRONLY | O_CREAT | O_EXCL, perms)
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        var ok = false
        defer {
            if !ok { unlink(tmp.path) }
        }
        let written = data.withUnsafeBytes { buf -> Int in
            guard let base = buf.baseAddress else { return 0 }
            var done = 0
            while done < buf.count {
                let n = Darwin.write(fd, base.advanced(by: done), buf.count - done)
                if n <= 0 { break }
                done += n
            }
            return done
        }
        fchmod(fd, perms)
        let synced = fsync(fd) == 0
        close(fd)
        guard written == data.count, synced else { throw POSIXError(.EIO) }
        guard rename(tmp.path, url.path) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        ok = true
    }
}
