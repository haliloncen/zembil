import Darwin
import Foundation
import Synchronization

/// A file (or a unit of files) as we found it on disk.
struct FileStat: Sendable, Equatable {
    var path: String
    var size: Int64
    var modified: Double
    var inode: UInt64

    static func of(_ path: String) -> FileStat? {
        var s = stat()
        guard lstat(path, &s) == 0, (s.st_mode & S_IFMT) == S_IFREG else { return nil }
        let modified = Double(s.st_mtimespec.tv_sec) + Double(s.st_mtimespec.tv_nsec) / 1e9
        return FileStat(path: path, size: Int64(s.st_size), modified: modified, inode: UInt64(s.st_ino))
    }
}

/// What we know about one file: how far it was read, and the numbers it held. Codable for the index on disk.
struct FileLedger: Codable, Sendable {
    var path: String
    var agent: AgentKind
    var size: Int64 = 0
    var modified: Double = 0
    var inode: UInt64 = 0
    /// Bytes read up to the end of the last whole line.
    var offset: Int64 = 0
    var buckets: [BucketKey: TokenCounts] = [:]
    var sessions: [String: SessionMark] = [:]
    /// Hashes of the last message keys, so a message written again (once per content block) is not counted twice.
    var recentKeys: [UInt64] = []
    /// Codex reports running totals; the last one and what the file said so far.
    var codex: CodexState?

    init(path: String, agent: AgentKind) {
        self.path = path
        self.agent = agent
    }

    func isCurrent(with stat: FileStat) -> Bool { stat.size == size && stat.modified == modified && stat.inode == inode }

    /// Starts over: the file was replaced or got shorter.
    mutating func reset() {
        offset = 0
        buckets = [:]
        sessions = [:]
        recentKeys = []
        codex = nil
    }

    mutating func add(_ event: UsageEvent) {
        let key = BucketKey(hour: Int32(clamping: Int((event.time / 3600).rounded(.down))), model: event.model, session: event.session)
        buckets[key, default: TokenCounts()] += event.tokens
        mark(session: event.session, at: event.time, project: event.project)
    }

    mutating func mark(session: String, at time: Double, project: String?) {
        if sessions[session] == nil { sessions[session] = SessionMark(project: project, first: time, last: time) } else { sessions[session]?.extend(time, project: project) }
    }

    /// Takes in another file's numbers: its buckets added, its sessions merged. Where and how far it was read is not kept.
    mutating func fold(_ other: FileLedger) {
        for (key, tokens) in other.buckets { buckets[key, default: TokenCounts()] += tokens }
        for (id, mark) in other.sessions {
            guard sessions[id] != nil else { sessions[id] = mark; continue }
            sessions[id]?.extend(mark.first, project: mark.project)
            sessions[id]?.extend(mark.last, project: nil)
        }
    }

    /// The copies of one answer follow each other (tool results may come between them); a few keys are plenty.
    mutating func remember(_ key: String) -> Bool {
        let hash = Self.hash(key)
        if recentKeys.last == hash || recentKeys.contains(hash) { return false }
        recentKeys.append(hash)
        if recentKeys.count > 8 { recentKeys.removeFirst(recentKeys.count - 8) }
        return true
    }

    /// FNV-1a, stable across launches (unlike `Hasher`).
    static func hash(_ key: String) -> UInt64 {
        var h: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in key.utf8 { h = (h ^ UInt64(byte)) &* 0x100_0000_01B3 }
        return h
    }
}

struct CodexState: Codable, Sendable, Equatable {
    var session: String?
    var project: String?
    var model: String?
    var last: CodexUsage?
}

/// Whole lines of a file from an offset on. A line without its newline (still being written) waits for the next time.
enum LineReader {
    static let chunk = 1 << 20

    /// - Returns: the offset after the last whole line, and the bytes read.
    static func read(path: String, from offset: Int64, pool: LineBuffers = .shared, line: (UnsafeBufferPointer<UInt8>) -> Void) -> (offset: Int64, bytes: Int64)? {
        let fd = open(path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        guard let buffer = pool.take() else { return nil }
        defer { pool.give(buffer) }
        var filled = 0
        var position = offset
        var consumed = offset
        var total: Int64 = 0
        while true {
            // One line longer than the buffer: more room, keeping what was read.
            if filled == buffer.capacity, !buffer.grow(keeping: filled) { break }
            let n = pread(fd, buffer.base + filled, buffer.capacity - filled, off_t(position))
            if n <= 0 { break }
            filled += n
            position += Int64(n)
            total += Int64(n)
            let base = buffer.base
            var start = 0
            while start < filled, let hit = memchr(base + start, 0x0A, filled - start) {
                let end = base.distance(to: hit.assumingMemoryBound(to: UInt8.self))
                if end > start { line(UnsafeBufferPointer(start: base + start, count: end - start)) }
                start = end + 1
            }
            consumed += Int64(start)
            if start > 0 {
                let rest = filled - start
                if rest > 0 { memmove(base, base + start, rest) }
                filled = rest
            }
        }
        return (consumed, total)
    }
}

/// Room for reading, taken from the system directly rather than from malloc: malloc keeps big freed blocks dirty for
/// reuse, and the app runs all day. Unmapped when released, so the memory goes back at once.
final class LineBuffer: @unchecked Sendable {
    private(set) var base: UnsafeMutablePointer<UInt8>
    private(set) var capacity: Int

    init?(capacity: Int) {
        guard let base = Self.map(capacity) else { return nil }
        self.base = base
        self.capacity = capacity
    }

    deinit { munmap(base, capacity) }

    /// Twice the room, with the first `keep` bytes still in place.
    func grow(keeping keep: Int) -> Bool {
        guard let bigger = Self.map(capacity * 2) else { return false }
        memcpy(bigger, base, keep)
        munmap(base, capacity)
        base = bigger
        capacity *= 2
        return true
    }

    private static func map(_ size: Int) -> UnsafeMutablePointer<UInt8>? {
        let raw = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0)
        guard let raw, raw != MAP_FAILED else { return nil }
        return raw.bindMemory(to: UInt8.self, capacity: size)
    }
}

/// A few buffers kept between files while a scan runs (one per core at most); `drain()` gives them back afterwards.
final class LineBuffers: Sendable {
    static let shared = LineBuffers()
    private let pool = Mutex<[LineBuffer]>([])
    let limit = ProcessInfo.processInfo.activeProcessorCount

    func take() -> LineBuffer? { pool.withLock { $0.popLast() } ?? LineBuffer(capacity: LineReader.chunk) }

    /// Buffers grown for a very long line are not kept.
    func give(_ buffer: LineBuffer) {
        guard buffer.capacity == LineReader.chunk else { return }
        pool.withLock { if $0.count < limit { $0.append(buffer) } }
    }

    func drain() { pool.withLock { $0.removeAll() } }

    var pooled: Int { pool.withLock { $0.count } }
}
