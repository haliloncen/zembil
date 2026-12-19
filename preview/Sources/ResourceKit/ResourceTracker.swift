import Foundation

/// Looks at the process table now and then and says what each tab has used since the last look. Not thread-safe: one queue owns it.
public final class ResourceTracker {
    private struct PaneState {
        var started: UInt64?
        var terminal: Int32?
        var history: [LoadPoint] = []
        var cpu: Double?, gpu: Double?
    }

    private let source: any ResourceSource
    private let ownPID: pid_t
    private var panes: [String: PaneState] = [:]
    private var seen: [ProcessKey: String] = [:]
    private var smooth: [ProcessKey: Double] = [:]
    /// Shown names, and the kernel's name they were made from: exec keeps the pid and the start time, not the program.
    private var names: [ProcessKey: (kernel: String, shown: String)] = [:]
    private var gates: [String: HeavyGate] = [:]
    private var cpu = CPULedger(), gpu = GPULedger()
    private var lookedAt: UInt64?

    static let historySeconds = 60.0
    /// A longer gap is a time nobody looked. Its mean goes into the line, but it is not "now".
    static let freshSeconds = 12.0

    public init(source: any ResourceSource = SystemSource(), ownPID: pid_t = getpid()) {
        self.source = source
        self.ownPID = ownPID
    }

    /// - Parameter tabs: what is open now; what is no longer in here is forgotten.
    public func sample(_ tabs: [TabRoots]) -> [String: TabUse] {
        let now = source.uptime(), wall = source.wallTime(), table = source.table()
        let dt = lookedAt.map { Double(now - min(now, $0)) / 1e9 }
        lookedAt = now
        let time = Double(now) / 1e9, isFresh = (dt ?? 0) <= Self.freshSeconds
        // A number that is shown leans on the last two seconds, so that it does not flicker.
        let weight = dt.map { 1 - exp(-$0 / 1.5) } ?? 1

        let byPID = Dictionary(table.map { ($0.pid, $0) }, uniquingKeysWith: { a, _ in a })
        let roots = tabs.flatMap(\.panes).map { locate($0, in: byPID) }
        let owners = ProcessTree.owners(roots: roots, table: table, remembered: seen)
        let members = table.filter { owners[$0.pid] != nil }.map { (entry: $0, cost: source.cost(of: $0.pid)) }
        seen = Dictionary(members.map { ($0.entry.key, owners[$0.entry.pid] ?? "") }, uniquingKeysWith: { a, _ in a })
        let spent = cpu.advance(members, wallTime: wall)
        let drawn = tabs.isEmpty ? nil : gpu.advance(source.gpuClients())

        smooth = members.reduce(into: [:]) { out, member in
            guard isFresh, let dt, dt > 0, let ns = spent[member.entry.key] else { return }
            let value = Double(ns) / 1e9 / dt
            out[member.entry.key] = smooth[member.entry.key].map { $0 + (value - $0) * weight } ?? value
        }

        var uses: [String: ResourceUse] = [:]
        let byPane = Dictionary(grouping: members) { owners[$0.entry.pid] ?? "" }
        var wanted: Set<ProcessKey> = []
        for root in roots {
            let mine = (byPane[root.id] ?? []).filter { !$0.entry.isZombie }
            let readable = mine.filter { $0.cost != nil }
            var use = ResourceUse(memory: readable.reduce(0) { $0 + ($1.cost?.footprint ?? 0) }, processes: readable.count,
                                  // login(1), which starts every shell, is root's and costs nothing.
                                  unreadable: mine.filter { $0.cost == nil && $0.entry.isForeign && $0.entry.pid != root.pid }.count)
            if let dt, dt > 0 {
                let raw = Double((byPane[root.id] ?? []).reduce(0) { $0 + (spent[$1.entry.key] ?? 0) }) / 1e9 / dt
                let light = drawn.map { d in min(1, Double(mine.reduce(0) { $0 + (d[$1.entry.pid] ?? 0) }) / 1e9 / dt) }
                take(raw: raw, gpu: light, pane: root.id, time: time, dt: dt, weight: weight)
                if !isFresh { panes[root.id]?.cpu = nil; panes[root.id]?.gpu = nil }
                use.cpu = panes[root.id]?.cpu
                use.gpu = panes[root.id]?.gpu
            }
            let dearest = readable.map { ProcessUse(pid: $0.entry.pid, name: "", cpu: smooth[$0.entry.key] ?? 0, memory: $0.cost?.footprint ?? 0) }
                .sorted(by: ResourceUse.dearer).prefix(3)
            use.top = dearest.map { p in
                let key = byPID[p.pid]?.key ?? ProcessKey(pid: p.pid, started: 0)
                wanted.insert(key)
                return ProcessUse(pid: p.pid, name: name(key), cpu: p.cpu, memory: p.memory)
            }
            if let leader = job(of: root, among: mine.map(\.entry), table: byPID) {
                wanted.insert(leader.key)
                use.job = ForegroundJob(name: name(leader.key), started: Date(timeIntervalSince1970: Double(leader.started) / 1e6))
            }
            uses[root.id] = use
        }
        names = names.filter { wanted.contains($0.key) }

        var out: [String: TabUse] = [:]
        for tab in tabs {
            let measured = tab.panes.filter { uses[$0.id] != nil }.map(\.id)
            let parts = measured.compactMap { uses[$0] }, total = ResourceUse.sum(parts)
            let history = Self.sum(tab.panes.map { panes[$0.id]?.history ?? [] })
            var gate = gates[tab.id] ?? HeavyGate()
            if let dt, let last = history.last { gate.take(cpu: last.cpu, memory: total.memory, seconds: dt, isFresh: isFresh) }
            gates[tab.id] = gate
            out[tab.id] = TabUse(total: total, panes: parts, paneIDs: measured, history: history, time: time, isHeavy: gate.isHeavy)
        }
        gates = gates.filter { out[$0.key] != nil }
        let open = Set(roots.map(\.id))
        panes = panes.filter { open.contains($0.key) }
        return out
    }

    /// The process we started for the pane, checked: after it ended its number may belong to somebody else.
    private func locate(_ pane: PaneRoot, in table: [pid_t: ProcessEntry]) -> ProcessTree.Root {
        var state = panes[pane.id] ?? PaneState()
        let entry = table[pane.pid].flatMap { $0.parent == ownPID && (state.started == nil || state.started == $0.started) ? $0 : nil }
        if let entry {
            state.started = entry.started
            // Not there yet in the first moments of a new shell.
            if let terminal = entry.terminal { state.terminal = terminal }
        }
        panes[pane.id] = state
        return ProcessTree.Root(id: pane.id, pid: entry?.pid, terminal: state.terminal)
    }

    private func take(raw: Double, gpu light: Double?, pane id: String, time: Double, dt: Double, weight: Double) {
        guard var state = panes[id] else { return }
        state.cpu = state.cpu.map { $0 + (raw - $0) * weight } ?? raw
        state.gpu = light.map { value in state.gpu.map { $0 + (value - $0) * weight } ?? value }
        state.history.append(LoadPoint(time: time, seconds: dt, cpu: raw))
        // One point before the minute stays, so that the line reaches its left end.
        while state.history.count > 2, state.history[1].time < time - Self.historySeconds { state.history.removeFirst() }
        panes[id] = state
    }

    /// Panes are looked at together, so their points lie at the same times; a younger pane only has fewer.
    static func sum(_ histories: [[LoadPoint]]) -> [LoadPoint] {
        guard histories.count > 1 else { return histories.first ?? [] }
        var out: [Double: LoadPoint] = [:]
        for point in histories.joined() {
            var sum = out[point.time] ?? LoadPoint(time: point.time, seconds: point.seconds, cpu: 0)
            sum.cpu += point.cpu
            out[point.time] = sum
        }
        return out.values.sorted { $0.time < $1.time }
    }

    /// The leader of the group that has the terminal, unless that is the shell.
    private func job(of root: ProcessTree.Root, among mine: [ProcessEntry], table: [pid_t: ProcessEntry]) -> ProcessEntry? {
        guard let terminal = root.terminal, let group = mine.first(where: { $0.terminal == terminal && $0.foreground > 0 })?.foreground else { return nil }
        let members = mine.filter { $0.group == group && $0.terminal == terminal }
        // The shell is what login(1) turned into: the only child of the process we started, or that process itself.
        guard !members.contains(where: { $0.pid == root.pid || $0.parent == root.pid }) else { return nil }
        return members.first { $0.pid == group } ?? members.min { $0.started < $1.started }
    }

    private func name(_ key: ProcessKey) -> String {
        let kernel = source.kernelName(of: key.pid)
        // Empty: it ended a moment ago, and keeps the name it had.
        if let known = names[key], known.kernel == kernel || kernel.isEmpty { return known.shown }
        let shown = source.name(of: key.pid)
        names[key] = (kernel, shown)
        return shown
    }
}
