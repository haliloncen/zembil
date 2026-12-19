import Foundation

/// A lock in the shape of npm's `proper-lockfile`, which Claude Code uses: the lock is a directory, `mkdir` is the
/// test-and-set, the holder touches its modification time every few seconds, and a lock older than `staleness` belongs
/// to a holder that died and may be taken over.
public final class DirectoryLock: @unchecked Sendable {
    public let url: URL
    private let toucher: DispatchSourceTimer
    private var released = false

    public enum Failure: Error, Equatable, Sendable {
        /// Held by someone else for longer than we wait: Claude Code is renewing its login or writing its config.
        case busy(String)
        case failed(String, Int32)
    }

    static let touchInterval: TimeInterval = 3

    private init(url: URL) {
        self.url = url
        toucher = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .utility))
        toucher.schedule(deadline: .now() + Self.touchInterval, repeating: Self.touchInterval, leeway: .milliseconds(300))
        let path = url.path
        toucher.setEventHandler { _ = utimes(path, nil) }
        toucher.resume()
    }

    /// Waits up to `timeout` seconds.
    public static func acquire(_ url: URL, staleness: TimeInterval, timeout: TimeInterval) throws -> DirectoryLock {
        let path = url.path
        let start = Date()
        while true {
            if mkdir(path, 0o755) == 0 { return DirectoryLock(url: url) }
            let err = errno
            guard err == EEXIST else { throw Failure.failed(url.lastPathComponent, err) }
            var st = stat()
            if stat(path, &st) == 0 {
                let mtime = Date(timeIntervalSince1970: TimeInterval(st.st_mtimespec.tv_sec) + TimeInterval(st.st_mtimespec.tv_nsec) / 1e9)
                if Date().timeIntervalSince(mtime) > staleness, takeOver(path, staleness: staleness) { continue }
            }
            let left = timeout - Date().timeIntervalSince(start)
            if left <= 0 { throw Failure.busy(url.lastPathComponent) }
            Thread.sleep(forTimeInterval: min(left, 0.25 + Double.random(in: 0 ... 0.25)))
        }
    }

    /// Removes a dead holder's lock. A sibling `.takeover` directory makes two waiters take turns, and the age is
    /// checked again inside it: the waiter before us may already have taken a fresh lock at the same path.
    private static func takeOver(_ path: String, staleness: TimeInterval) -> Bool {
        let guardPath = path + ".takeover"
        guard mkdir(guardPath, 0o755) == 0 else {
            var g = stat()
            if stat(guardPath, &g) == 0, Date().timeIntervalSince1970 - TimeInterval(g.st_mtimespec.tv_sec) > 5 { rmdir(guardPath) }
            return false
        }
        defer { rmdir(guardPath) }
        var st = stat()
        guard stat(path, &st) == 0, Date().timeIntervalSince1970 - TimeInterval(st.st_mtimespec.tv_sec) > staleness else { return false }
        return rmdir(path) == 0
    }

    public func release() {
        guard !released else { return }
        released = true
        toucher.cancel()
        rmdir(url.path)
    }

    deinit { release() }
}

/// Claude Code's locks around its login and its config, taken in its own order (renewal, then the token store, then the
/// config) so that a waiting Claude Code and a waiting Zembil cannot block each other for longer than a timeout.
public struct ClaudeLocks: Sendable {
    public var home: ClaudeHome
    /// Per lock. Claude Code holds its login lock for one request to the token endpoint, its config lock for a write.
    public var timeout: TimeInterval

    public init(home: ClaudeHome, timeout: TimeInterval = 9) {
        self.home = home
        self.timeout = timeout
    }

    public func withLocks<T>(_ body: () throws -> T) throws -> T {
        try FileManager.default.createDirectory(at: home.configDirectory, withIntermediateDirectories: true)
        let refresh = try DirectoryLock.acquire(home.refreshLock, staleness: 60, timeout: timeout)
        defer { refresh.release() }
        let storage = try DirectoryLock.acquire(home.storageWriteLock, staleness: 60, timeout: timeout)
        defer { storage.release() }
        let legacy = try DirectoryLock.acquire(home.legacyLock, staleness: 60, timeout: timeout)
        defer { legacy.release() }
        let config = try DirectoryLock.acquire(home.configLock, staleness: 10, timeout: timeout)
        defer { config.release() }
        return try body()
    }
}
