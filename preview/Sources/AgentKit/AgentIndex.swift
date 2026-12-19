import Foundation

/// The ledgers of every file, and how to bring them up to date. Not thread-safe: the monitor keeps it on its queue.
final class AgentIndex: @unchecked Sendable {
    let readers: [any AgentReader]
    private(set) var ledgers: [String: FileLedger] = [:]
    /// Per agent whose reader `keepsGone`, the numbers of its files that are gone, merged into one ledger (path empty):
    /// Claude Code deletes transcripts after 30 days, and all time must not shrink with them.
    private(set) var history: [AgentKind: FileLedger] = [:]
    /// Files that were read at least once in this process or loaded from the index.
    var isEmpty: Bool { ledgers.isEmpty }
    /// What the summary adds up: the files there are and the history of those that are gone.
    var all: [FileLedger] { Array(ledgers.values) + Array(history.values) }

    init(readers: [any AgentReader]) { self.readers = readers }

    struct Work {
        var reader: any AgentReader
        var unit: FileStat
    }

    /// Every unit that is new or changed, newest first, and the ledgers of units that are gone.
    func changes() -> (work: [Work], gone: [String], total: Int) {
        var work: [Work] = [], seen = Set<String>(), unreachable = Set<AgentKind>()
        for reader in readers {
            if !reachable(reader) { unreachable.insert(reader.agent) }
            for unit in reader.units() {
                seen.insert(unit.path)
                if let ledger = ledgers[unit.path], ledger.isCurrent(with: unit) { continue }
                work.append(Work(reader: reader, unit: unit))
            }
        }
        work.sort { $0.unit.modified > $1.unit.modified }
        let gone = ledgers.filter { !seen.contains($0.key) && !unreachable.contains($0.value.agent) }.map(\.key)
        return (work, gone, seen.count)
    }

    /// The units behind paths that changed.
    func changes(at paths: Set<String>) -> (work: [Work], gone: [String]) {
        var work: [Work] = [], gone: [String] = [], units = Set<String>()
        for path in paths {
            guard let reader = readers.first(where: { r in r.roots.contains { path == $0 || Folder.isInside(path, $0) } }) else { continue }
            if let unit = reader.unit(for: path) {
                guard units.insert(unit.path).inserted else { continue }
                if let ledger = ledgers[unit.path], ledger.isCurrent(with: unit) { continue }
                work.append(Work(reader: reader, unit: unit))
            } else if ledgers[path] != nil, reachable(reader) {
                gone.append(path)
            }
        }
        return (work, gone)
    }

    /// Reads one unit into a copy of its ledger. Safe to call from several threads at once.
    func read(_ item: Work) -> (FileLedger, Int64) {
        var ledger = ledgers[item.unit.path] ?? FileLedger(path: item.unit.path, agent: item.reader.agent)
        if !item.reader.appends || ledger.inode != item.unit.inode || item.unit.size < ledger.offset { ledger.reset() }
        let bytes = item.reader.read(item.unit, into: &ledger)
        ledger.size = item.unit.size
        ledger.modified = item.unit.modified
        ledger.inode = item.unit.inode
        return (ledger, bytes)
    }

    func store(_ ledger: FileLedger) { ledgers[ledger.path] = ledger }

    /// A file that is gone: its numbers go into the history when its reader keeps them, else they go with it.
    func remove(_ path: String) {
        guard let ledger = ledgers.removeValue(forKey: path), keepsGone(ledger.agent) else { return }
        history[ledger.agent, default: FileLedger(path: "", agent: ledger.agent)].fold(ledger)
    }

    private func keepsGone(_ agent: AgentKind) -> Bool { readers.contains { $0.agent == agent && $0.keepsGone } }

    /// False while every folder of a reader that keeps the gone is missing (moved away, not there for a moment): its
    /// files are not taken as gone then, or they would count twice when they come back.
    private func reachable(_ reader: any AgentReader) -> Bool {
        !reader.keepsGone || reader.roots.contains { FileManager.default.fileExists(atPath: $0) }
    }

    // MARK: On disk

    struct Saved: Codable {
        static let version = 1
        var version: Int
        var files: [FileLedger]
        /// `history`; missing in an index written before it was kept.
        var gone: [FileLedger]?
    }

    func save(to url: URL) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let data = try encoder.encode(Saved(version: Saved.version, files: Array(ledgers.values), gone: Array(history.values)))
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    /// A damaged or older index is ignored: everything is read again.
    @discardableResult
    func load(from url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url), let saved = try? PropertyListDecoder().decode(Saved.self, from: data), saved.version == Saved.version else { return false }
        let agents = Set(readers.map(\.agent))
        for ledger in saved.files where agents.contains(ledger.agent) { ledgers[ledger.path] = ledger }
        for ledger in saved.gone ?? [] where keepsGone(ledger.agent) { history[ledger.agent] = ledger }
        return true
    }
}
