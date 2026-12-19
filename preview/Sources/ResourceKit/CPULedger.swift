import Darwin

/// Turns totals into what was spent since the last look. Pure.
///
/// A process that ended in between is not lost: whoever waited for it carries its time from then on. What we had already
/// counted for it is taken off there. Missed is only the last bit of a process that launchd took over, and everything of a
/// process we may not read (`sudo …`), whose whole life would otherwise fall into one second when it ends. A process of
/// ours that could not be read in passing (it was just ending) counts as having used nothing so far.
struct CPULedger {
    private struct Line {
        var parent: ProcessKey?
        var cost: ProcessCost?
        var isForeign: Bool
    }

    private var lines: [ProcessKey: Line] = [:]
    private var lookedAt: UInt64?

    /// - Parameters:
    ///   - members: every process of every pane, with what it has used so far (nil: not readable).
    ///   - wallTime: µs since 1970, now.
    /// - Returns: ns spent since the last call. Empty on the first one.
    mutating func advance(_ members: [(entry: ProcessEntry, cost: ProcessCost?)], wallTime: UInt64) -> [ProcessKey: UInt64] {
        let before = lines, last = lookedAt
        let keys = Dictionary(members.map { ($0.entry.pid, $0.entry.key) }, uniquingKeysWith: { a, _ in a })
        lines = Dictionary(members.map { ($0.entry.key, Line(parent: keys[$0.entry.parent], cost: $0.cost, isForeign: $0.entry.isForeign)) }, uniquingKeysWith: { a, _ in a })
        lookedAt = wallTime
        guard let last else { return [:] }

        var counted: [ProcessKey: UInt64] = [:], unknown: Set<ProcessKey> = []
        for (key, line) in before where lines[key] == nil {
            var heir = line.parent
            while let h = heir, lines[h] == nil { heir = before[h]?.parent }
            guard let heir else { continue }
            if let cost = line.cost { counted[heir, default: 0] += cost.cpu + cost.children } else if line.isForeign { unknown.insert(heir) }
        }

        var spent: [ProcessKey: UInt64] = [:]
        for (key, line) in lines {
            guard let now = line.cost else { continue }
            let old: ProcessCost
            if let known = before[key]?.cost { old = known }
            else if key.started >= last, before[key] == nil { old = ProcessCost(cpu: 0) }
            else { continue } // older than our last look and new to us: no telling when it spent this
            let own = now.cpu - min(now.cpu, old.cpu)
            var inherited = now.children - min(now.children, old.children)
            inherited = unknown.contains(key) ? 0 : inherited - min(inherited, counted[key] ?? 0)
            spent[key] = own + inherited
        }
        return spent
    }
}

/// The same for the GPU, per process.
struct GPULedger {
    private var times: [UInt64: UInt64]?

    mutating func advance(_ clients: [GPUClient]?) -> [pid_t: UInt64]? {
        guard let clients else { times = nil; return nil }
        let before = times
        times = Dictionary(clients.map { ($0.id, $0.time) }, uniquingKeysWith: max)
        guard let before else { return nil }
        var out: [pid_t: UInt64] = [:]
        for client in clients {
            let spent = client.time - min(client.time, before[client.id] ?? 0)
            if spent > 0 { out[client.pid, default: 0] += spent }
        }
        return out
    }
}
