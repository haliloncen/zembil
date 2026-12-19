import Darwin

/// A pane and the process we started for it.
public struct PaneRoot: Sendable, Hashable {
    public var id: String
    public var pid: pid_t
    public init(id: String, pid: pid_t) {
        self.id = id
        self.pid = pid
    }
}

/// Which pane a process belongs to. Pure.
enum ProcessTree {
    struct Root {
        var id: String
        /// nil when the process we started is gone; what it left behind still counts.
        var pid: pid_t?
        var terminal: Int32?
    }

    /// The pane of every process that belongs to one, each process once. Three ways in, in this order: below the process we
    /// started (a child that opened its own session stays below it), on the pane's terminal (its parent is gone), or seen
    /// there before (it left both behind).
    static func owners(roots: [Root], table: [ProcessEntry], remembered: [ProcessKey: String]) -> [pid_t: String] {
        var children: [pid_t: [pid_t]] = [:]
        for entry in table where entry.pid != entry.parent { children[entry.parent, default: []].append(entry.pid) }
        var out: [pid_t: String] = [:]
        func claim(_ pids: [pid_t], for id: String) {
            var open = pids
            while let pid = open.popLast() {
                out[pid] = id
                open += (children[pid] ?? []).filter { out[$0] == nil }
            }
        }
        for root in roots { if let pid = root.pid { out[pid] = root.id } }
        for root in roots { if let pid = root.pid { claim([pid], for: root.id) } }
        for root in roots {
            guard let terminal = root.terminal else { continue }
            for entry in table where entry.terminal == terminal && out[entry.pid] == nil { claim([entry.pid], for: root.id) }
        }
        guard !remembered.isEmpty else { return out }
        let open = Set(roots.map(\.id))
        for entry in table where out[entry.pid] == nil {
            if let id = remembered[entry.key], open.contains(id) { claim([entry.pid], for: id) }
        }
        return out
    }
}
