import Foundation

/// Gemini CLI: `~/.gemini/tmp/<project hash>/chats/session-<time>-<id>.json`, one JSON object per session
/// (`sessionId`, `startTime`, `lastUpdated`, `messages[]`), rewritten as the session goes on. A model message has
/// `timestamp`, `model` and `tokens` (`input` including `cached`, `output`, `thoughts`, `tool`). Newer versions may
/// write `.jsonl` with one such record per line; both are read whole. The folder is known only when the CLI left a
/// `.project_root` file next to `chats/`.
struct GeminiReader: AgentReader {
    let root: String
    var agent: AgentKind { .gemini }
    var roots: [String] { [root] }
    var appends: Bool { false }

    func units() -> [FileStat] { Folder.files(under: root, maxDepth: 3) { Self.isChat($0) } }

    func unit(for path: String) -> FileStat? {
        guard Folder.isInside(path, root), Self.isChat(path) else { return nil }
        return FileStat.of(path)
    }

    static func isChat(_ path: String) -> Bool {
        let parts = path.split(separator: "/")
        guard parts.count >= 2, parts[parts.count - 2] == "chats" else { return false }
        return path.hasSuffix(".json") || path.hasSuffix(".jsonl")
    }

    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64 {
        guard let data = FileManager.default.contents(atPath: unit.path) else { return 0 }
        let project = Self.project(of: unit.path)
        let fallback = ((unit.path as NSString).lastPathComponent as NSString).deletingPathExtension
        var objects: [[String: Any]] = []
        if unit.path.hasSuffix(".jsonl") {
            for line in data.split(separator: 0x0A) {
                if let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any] { objects.append(object) }
            }
        } else if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            objects = [object]
        }
        var session = fallback
        for object in objects {
            if let id = object["sessionId"] as? String { session = id }
            let messages = object["messages"] as? [[String: Any]] ?? (object["tokens"] != nil ? [object] : [])
            for message in messages { Self.event(message, session: session, project: project).map { ledger.add($0) } }
            if let start = (object["startTime"] as? String).flatMap(Timestamp.parse) { ledger.mark(session: session, at: start, project: project) }
            if let end = (object["lastUpdated"] as? String).flatMap(Timestamp.parse) { ledger.mark(session: session, at: end, project: project) }
        }
        ledger.offset = unit.size
        return Int64(data.count)
    }

    static func event(_ message: [String: Any], session: String, project: String?) -> UsageEvent? {
        guard let tokens = message["tokens"] as? [String: Any], let time = (message["timestamp"] as? String).flatMap(Timestamp.parse) else { return nil }
        func n(_ key: String) -> Int64 { max(0, (tokens[key] as? NSNumber)?.int64Value ?? 0) }
        let cached = n("cached"), input = n("input")
        let counts = TokenCounts(input: max(0, input - cached) + n("tool"), output: n("output") + n("thoughts"), cacheRead: min(cached, max(input, cached)), messages: 1)
        guard counts.total > 0 else { return nil }
        let model = (message["model"] as? String).map { CleanText.line($0, limit: 64) } ?? "gemini"
        return UsageEvent(time: time, session: session, model: model, project: project, tokens: counts)
    }

    /// `<hash>/.project_root`, when the CLI wrote one: a path, nothing else.
    static func project(of chat: String) -> String? {
        let folder = ((chat as NSString).deletingLastPathComponent as NSString).deletingLastPathComponent
        guard let data = FileManager.default.contents(atPath: folder + "/.project_root"), data.count < 4096,
              let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), path.hasPrefix("/") else { return nil }
        return path
    }
}

/// Cursor's agent CLI: `~/.cursor/chats/<workspace hash>/<chat id>/store.db`. It keeps no token counts on disk, so a chat
/// counts as a session with its times only.
struct CursorReader: AgentReader {
    let root: String
    var agent: AgentKind { .cursor }
    var roots: [String] { [root] }
    var appends: Bool { false }

    func units() -> [FileStat] {
        Folder.files(under: root, maxDepth: 3) { $0.hasSuffix("/store.db") && $0.split(separator: "/").count == 3 }
    }

    func unit(for path: String) -> FileStat? {
        guard Folder.isInside(path, root) else { return nil }
        let store = path.hasSuffix("/store.db") ? path : (path as NSString).deletingLastPathComponent + "/store.db"
        let relative = store.dropFirst(root.count + 1)
        guard relative.split(separator: "/").count == 3 else { return nil }
        return FileStat.of(store)
    }

    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64 {
        let chat = ((unit.path as NSString).deletingLastPathComponent as NSString).lastPathComponent
        let folder = (unit.path as NSString).deletingLastPathComponent
        let created = (try? FileManager.default.attributesOfItem(atPath: folder)[.creationDate] as? Date)?.timeIntervalSince1970 ?? unit.modified
        ledger.mark(session: chat, at: min(created, unit.modified), project: nil)
        ledger.mark(session: chat, at: unit.modified, project: nil)
        ledger.offset = unit.size
        return 0
    }
}
