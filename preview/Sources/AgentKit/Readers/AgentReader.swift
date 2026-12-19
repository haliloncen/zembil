import Foundation

/// Reads one agent's local files. A reader takes numbers, times, model names, session ids and folders; it never keeps,
/// returns or logs message text.
protocol AgentReader: Sendable {
    var agent: AgentKind { get }
    /// Folders to watch. Only those that exist are watched.
    var roots: [String] { get }
    /// True when files only grow and can be read from where we stopped; false when a changed unit is read again whole.
    var appends: Bool { get }
    /// True when the numbers of a file that disappears stay counted (`AgentIndex.history`): the agent deletes its old
    /// files itself and never moves their numbers to another place we read. False drops them with the file.
    var keepsGone: Bool { get }
    /// Everything there is to read now.
    func units() -> [FileStat]
    /// The unit a changed path belongs to, nil when it is not ours or gone.
    func unit(for path: String) -> FileStat?
    /// Reads what is new into the ledger; returns the bytes read.
    func read(_ unit: FileStat, into ledger: inout FileLedger) -> Int64
}

extension AgentReader {
    /// Most agents keep their files, or move their numbers elsewhere (OpenCode's older files into its database): a file
    /// that is gone takes its numbers with it, so nothing is counted twice.
    var keepsGone: Bool { false }
}

enum Folder {
    /// Regular files under `root` whose names pass `accept`, as relative walks are cheap and need no permission prompts.
    static func files(under root: String, maxDepth: Int = 8, accept: (String) -> Bool) -> [FileStat] {
        guard let walker = FileManager.default.enumerator(atPath: root) else { return [] }
        var found: [FileStat] = []
        while let next = walker.nextObject() as? String {
            if walker.level > maxDepth { walker.skipDescendants(); continue }
            guard accept(next) else { continue }
            if let stat = FileStat.of(root + "/" + next) { found.append(stat) }
        }
        return found
    }

    static func exists(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    static func isInside(_ path: String, _ root: String) -> Bool { path.hasPrefix(root.hasSuffix("/") ? root : root + "/") }
}

/// The agents' usual places under a home folder.
public struct AgentPlaces: Sendable {
    public var home: String

    public init(home: String = NSHomeDirectory()) { self.home = home }

    var claude: String { home + "/.claude/projects" }
    var codex: String { home + "/.codex/sessions" }
    var opencode: String { home + "/.local/share/opencode" }
    var gemini: String { home + "/.gemini/tmp" }
    var cursor: String { home + "/.cursor/chats" }

    func readers(_ kinds: Set<AgentKind> = Set(AgentKind.allCases)) -> [any AgentReader] {
        var all: [any AgentReader] = []
        if kinds.contains(.claude) { all.append(ClaudeCodeReader(root: claude)) }
        if kinds.contains(.codex) { all.append(CodexReader(root: codex)) }
        if kinds.contains(.opencode) { all.append(OpenCodeReader(root: opencode)) }
        if kinds.contains(.gemini) { all.append(GeminiReader(root: gemini)) }
        if kinds.contains(.cursor) { all.append(CursorReader(root: cursor)) }
        return all
    }
}
