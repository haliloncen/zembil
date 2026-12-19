import Foundation

/// One process of a pane, for the list of the dearest.
public struct ProcessUse: Sendable, Equatable {
    public var pid: pid_t
    public var name: String
    /// Cores, 1 is one full core.
    public var cpu: Double
    public var memory: UInt64

    public init(pid: pid_t, name: String, cpu: Double, memory: UInt64) {
        self.pid = pid
        self.name = name
        self.cpu = cpu
        self.memory = memory
    }
}

/// What has the terminal now, when that is not the shell itself.
public struct ForegroundJob: Sendable, Equatable {
    public var name: String
    public var started: Date
    public init(name: String, started: Date) {
        self.name = name
        self.started = started
    }
}

/// What one pane uses, or a tab with all its panes.
public struct ResourceUse: Sendable, Equatable {
    /// Cores over the last seconds, 1 is one full core. nil until there were two looks.
    public var cpu: Double?
    /// Share of time the GPU worked for it, nil while unknown.
    public var gpu: Double?
    public var memory: UInt64
    public var processes: Int
    /// Processes of somebody else (sudo), whose use is not in the numbers.
    public var unreadable: Int
    /// The dearest, at most three, dearest first.
    public var top: [ProcessUse]
    public var job: ForegroundJob?

    public init(cpu: Double? = nil, gpu: Double? = nil, memory: UInt64 = 0, processes: Int = 0, unreadable: Int = 0, top: [ProcessUse] = [], job: ForegroundJob? = nil) {
        self.cpu = cpu
        self.gpu = gpu
        self.memory = memory
        self.processes = processes
        self.unreadable = unreadable
        self.top = top
        self.job = job
    }

    static func sum(_ parts: [ResourceUse]) -> ResourceUse {
        func total(_ values: [Double?]) -> Double? { values.allSatisfy { $0 == nil } ? nil : values.reduce(0) { $0 + ($1 ?? 0) } }
        return ResourceUse(cpu: total(parts.map(\.cpu)), gpu: total(parts.map(\.gpu)), memory: parts.reduce(0) { $0 + $1.memory },
                           processes: parts.reduce(0) { $0 + $1.processes }, unreadable: parts.reduce(0) { $0 + $1.unreadable },
                           top: Array(parts.flatMap(\.top).sorted(by: dearer).prefix(3)), job: parts.count == 1 ? parts[0].job : nil)
    }

    static func dearer(_ a: ProcessUse, _ b: ProcessUse) -> Bool {
        let x = ResourceLoad.weight(cpu: a.cpu, memory: a.memory), y = ResourceLoad.weight(cpu: b.cpu, memory: b.memory)
        return x == y ? a.pid < b.pid : x > y
    }
}

/// How hard something works, as one number.
public enum ResourceLoad {
    /// The two limits: a full core, 4 GB. The gauge is half full at either.
    public static let heavyCPU = 1.0
    public static let heavyMemory: UInt64 = 4 << 30

    /// 1 at either of the two limits.
    static func weight(cpu: Double, memory: UInt64) -> Double { max(cpu / heavyCPU, Double(memory) / Double(heavyMemory)) }

    /// How full a gauge is, 0…1: half at the limit, never quite full.
    public static func level(cpu: Double, memory: UInt64) -> Double {
        let w = weight(cpu: max(0, cpu), memory: memory)
        return w / (1 + w)
    }
}

/// A stretch of time and the mean load in it.
public struct LoadPoint: Sendable, Equatable {
    /// Where it ends, seconds on the clock of the samples, and how long it was.
    public var time: Double
    public var seconds: Double
    public var cpu: Double

    public init(time: Double, seconds: Double, cpu: Double) {
        self.time = time
        self.seconds = seconds
        self.cpu = cpu
    }
}

/// Says when a tab is heavy for a while, and not at every peak.
///
/// A program stuck in a loop on one thread is the most common runaway, and it measures 0.99–1.00 of a core: a gate at
/// exactly one core would leave it to the noise. So a full core counts from 0.9 on, and the gate opens again only below 0.7.
struct HeavyGate: Equatable {
    static let secondsToEnter = 10.0, secondsToLeave = 5.0
    /// Cores: from here on for `secondsToEnter`, and below this for `secondsToLeave`.
    static let enterCPU = 0.9, leaveCPU = 0.7
    /// Bytes, the same way. Memory does not jitter around its limit as a busy core does.
    static let enterMemory = ResourceLoad.heavyMemory, leaveMemory = ResourceLoad.heavyMemory / 5 * 4

    private(set) var isHeavy = false
    private var seconds = 0.0

    /// A long stretch without a look (the panel was closed) counts too, but only a fresh look can turn it on or off.
    mutating func take(cpu: Double, memory: UInt64, seconds dt: Double, isFresh: Bool) {
        let against = isHeavy ? cpu < Self.leaveCPU && memory < Self.leaveMemory : cpu >= Self.enterCPU || memory > Self.enterMemory
        seconds = against ? seconds + dt : 0
        guard isFresh, seconds >= (isHeavy ? Self.secondsToLeave : Self.secondsToEnter) else { return }
        isHeavy.toggle()
        seconds = 0
    }
}

/// The panes of a tab, for the sampler.
public struct TabRoots: Sendable, Hashable {
    public var id: String
    public var panes: [PaneRoot]
    public init(id: String, panes: [PaneRoot]) {
        self.id = id
        self.panes = panes
    }
}

public struct TabUse: Sendable, Equatable {
    public var total: ResourceUse
    /// In the order of `TabRoots.panes` at the time of the look.
    public var panes: [ResourceUse]
    /// `PaneRoot.id` of each of `panes`.
    public var paneIDs: [String]
    /// The last minute, oldest first.
    public var history: [LoadPoint]
    /// When this was measured, on the clock of `history`.
    public var time: Double
    public var isHeavy: Bool

    public init(total: ResourceUse, panes: [ResourceUse] = [], paneIDs: [String] = [], history: [LoadPoint] = [], time: Double = 0, isHeavy: Bool = false) {
        self.total = total
        self.panes = panes
        self.paneIDs = paneIDs
        self.history = history
        self.time = time
        self.isHeavy = isHeavy
    }

    /// The panes as the tab has them now, which may differ from the last look: a pane that was split off or moved in since
    /// has no numbers yet, and none of another pane.
    public func panes(for ids: [String]) -> [ResourceUse] {
        let measured = Dictionary(zip(paneIDs, panes), uniquingKeysWith: { a, _ in a })
        return ids.map { measured[$0] ?? ResourceUse() }
    }
}
