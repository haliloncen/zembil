import Darwin
import Foundation
import SQLite3

/// OpenCode: newer versions keep everything in `~/.local/share/opencode/opencode.db` (SQLite). The table `session_v2`
/// has a row per session with its running totals (`tokens_input`, `tokens_output`, `tokens_reasoning`,
/// `tokens_cache_read`, `tokens_cache_write`), `model`, `directory` and `time_created` / `time_updated` (ms); we read
/// only those columns, opened read-only. Older versions wrote one JSON file per message under
/// `storage/message/<session>/` (`modelID`, `time.created`, `path.cwd`, `tokens.{input,output,reasoning,cache.read,cache.write}`);
/// a session folder is read whole. Totals per session have no hours: they count at the session's last update.
struct OpenCodeReader: AgentReader {
    let root: String
    var agent: AgentKind { .opencode }
    var roots: [String] { [root] }
    var appends: Bool { false }

    var database: String { root + "/opencode.db" }
    var legacy: String { root + "/storage/message" }

    func units() -> [FileStat] {
        var all: [FileStat] = []
        if let db = databaseStat() { all.append(db) }
        if Folder.exists(legacy), let names = try? FileManager.default.contentsOfDirectory(atPath: legacy) {
            all += names.compactMap { folderStat(legacy + "/" + $0) }
        }
        return all
    }

    func unit(for path: String) -> FileStat? {
        if path.hasPrefix(database) { return databaseStat() }
        guard Folder.isInside(path, legacy) else { return nil }
        let rest = path.dropFirst(legacy.count + 1).split(separator: "/")
        guard let session = rest.first else { return nil }
        return folderStat(legacy + "/" + session)
    }

    /// The database and its write-ahead log change together.
    private func databaseStat() -> FileStat? {
        guard var db = FileStat.of(database) else { return nil }
        if let wal = FileStat.of(database + "-wal") {
            db.size += wal.size
            db.modified = max(db.modified, wal.modified)
        }
        return db
    }

    private func folderStat(_ folder: String) -> FileStat? {
        var s = stat()
        guard lstat(folder, &s) == 0, (s.st_mode & S_IFMT) == S_IFDIR else { return nil }
        let files = Folder.files(under: folder, maxDepth: 1) { $0.hasSuffix(".json") }
        return FileStat(path: folder, size: files.reduce(0) { $0 + $1.size }, modified: files.map(\.modified).max() ?? 0, inode: UInt64(s.st_ino))
    }

    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64 {
        ledger.offset = unit.size
        return unit.path == database ? readDatabase(into: &ledger) : readFolder(unit.path, into: &ledger)
    }

    // MARK: SQLite

    private func readDatabase(into ledger: inout FileLedger) -> Int64 {
        var db: OpaquePointer?
        // An SQLite URI. l10n-scan: off
        let uri = "file:" + (database.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? database) + "?mode=ro"
        // l10n-scan: on
        guard sqlite3_open_v2(uri, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_NOMUTEX, nil) == SQLITE_OK, let db else {
            sqlite3_close(db)
            return 0
        }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 200)
        let sql = """
            SELECT id, directory, model, tokens_input, tokens_output, tokens_reasoning, tokens_cache_read, tokens_cache_write,
                   time_created, time_updated FROM session_v2
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else { return 0 }
        defer { sqlite3_finalize(statement) }
        var rows: Int64 = 0
        func text(_ i: Int32) -> String? { sqlite3_column_text(statement, i).map { String(cString: $0) } }
        while sqlite3_step(statement) == SQLITE_ROW {
            rows += 1
            guard let id = text(0) else { continue }
            let directory = text(1)
            let model = Self.modelName(text(2))
            let created = Self.seconds(sqlite3_column_int64(statement, 8)), updated = Self.seconds(sqlite3_column_int64(statement, 9))
            let tokens = TokenCounts(input: max(0, sqlite3_column_int64(statement, 3)),
                                     output: max(0, sqlite3_column_int64(statement, 4)) + max(0, sqlite3_column_int64(statement, 5)),
                                     cacheRead: max(0, sqlite3_column_int64(statement, 6)), cacheWrite: max(0, sqlite3_column_int64(statement, 7)), messages: 0)
            ledger.mark(session: id, at: created, project: directory)
            if tokens.total > 0 { ledger.add(UsageEvent(time: max(created, updated), session: id, model: model, project: directory, tokens: tokens)) } else {
                ledger.mark(session: id, at: updated, project: directory)
            }
        }
        return rows
    }

    /// Milliseconds or seconds since 1970.
    static func seconds(_ value: Int64) -> Double { value > 100_000_000_000 ? Double(value) / 1000 : Double(value) }

    /// `anthropic/claude-…`, a JSON object with `modelID`, or a plain id.
    static func modelName(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "unknown" }
        if raw.hasPrefix("{"), let data = raw.data(using: .utf8), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return CleanText.line((object["modelID"] ?? object["id"]) as? String ?? "unknown", limit: 64)
        }
        return CleanText.line(raw.split(separator: "/").last.map(String.init) ?? raw, limit: 64)
    }

    // MARK: JSON files

    private func readFolder(_ folder: String, into ledger: inout FileLedger) -> Int64 {
        var bytes: Int64 = 0
        for file in Folder.files(under: folder, maxDepth: 1, accept: { $0.hasSuffix(".json") }) {
            guard let data = FileManager.default.contents(atPath: file.path),
                  let message = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            bytes += Int64(data.count)
            Self.event(message, fallbackSession: (folder as NSString).lastPathComponent).map { ledger.add($0) }
        }
        return bytes
    }

    static func event(_ message: [String: Any], fallbackSession: String) -> UsageEvent? {
        guard message["role"] as? String == "assistant", let tokens = message["tokens"] as? [String: Any] else { return nil }
        func n(_ any: Any?) -> Int64 { max(0, (any as? NSNumber)?.int64Value ?? 0) }
        let cache = tokens["cache"] as? [String: Any] ?? [:]
        let counts = TokenCounts(input: n(tokens["input"]), output: n(tokens["output"]) + n(tokens["reasoning"]), cacheRead: n(cache["read"]), cacheWrite: n(cache["write"]), messages: 1)
        let time = (message["time"] as? [String: Any]).map { n($0["completed"]) > 0 ? n($0["completed"]) : n($0["created"]) } ?? 0
        guard counts.total > 0, time > 0 else { return nil }
        let path = message["path"] as? [String: Any]
        return UsageEvent(time: seconds(time), session: message["sessionID"] as? String ?? fallbackSession, model: modelName(message["modelID"] as? String),
                          project: (path?["root"] ?? path?["cwd"]) as? String, tokens: counts)
    }
}
