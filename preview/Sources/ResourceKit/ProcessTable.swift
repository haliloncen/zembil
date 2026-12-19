// The system's process table and what one process has used so far. Public calls only (sysctl, libproc), no permission needed.

import Darwin

/// One line of the process table. Readable for every process, root's included.
public struct ProcessEntry: Sendable, Equatable {
    public var pid: pid_t
    public var parent: pid_t
    /// µs since 1970. Together with the pid it names a process for good, because pids are used again.
    public var started: UInt64
    /// Device number of the controlling terminal, nil without one.
    public var terminal: Int32?
    public var group: pid_t
    /// The process group that has the terminal right now.
    public var foreground: pid_t
    public var isZombie: Bool
    /// Runs as somebody else (root, through sudo): its use cannot be read.
    public var isForeign: Bool

    public init(pid: pid_t, parent: pid_t, started: UInt64, terminal: Int32? = nil, group: pid_t = 0, foreground: pid_t = 0, isZombie: Bool = false, isForeign: Bool = false) {
        self.pid = pid
        self.parent = parent
        self.started = started
        self.terminal = terminal
        self.group = group
        self.foreground = foreground
        self.isZombie = isZombie
        self.isForeign = isForeign
    }

    var key: ProcessKey { ProcessKey(pid: pid, started: started) }
}

struct ProcessKey: Hashable, Sendable {
    var pid: pid_t
    var started: UInt64
}

/// Totals since the process started.
public struct ProcessCost: Sendable, Equatable {
    /// User and system time, ns.
    public var cpu: UInt64
    /// The same for its children that have ended and were waited for, theirs included.
    public var children: UInt64
    /// Physical footprint: the number Activity Monitor calls memory.
    public var footprint: UInt64

    public init(cpu: UInt64, children: UInt64 = 0, footprint: UInt64 = 0) {
        self.cpu = cpu
        self.children = children
        self.footprint = footprint
    }
}

/// Where the numbers come from; tests put their own in.
public protocol ResourceSource: Sendable {
    func table() -> [ProcessEntry]
    /// nil when the process is not ours to read (root's), or gone.
    func cost(of pid: pid_t) -> ProcessCost?
    func name(of pid: pid_t) -> String
    /// The kernel's short name, cheap enough to read at every look. When it changes the process ran another program (exec),
    /// and its name is made again.
    func kernelName(of pid: pid_t) -> String
    /// nil when this system does not tell.
    func gpuClients() -> [GPUClient]?
    /// Running time without sleep, ns.
    func uptime() -> UInt64
    /// µs since 1970, the clock of `ProcessEntry.started`.
    func wallTime() -> UInt64
}

extension ResourceSource {
    public func kernelName(of pid: pid_t) -> String { name(of: pid) }
}

public struct SystemSource: ResourceSource {
    private let timebase: mach_timebase_info_data_t

    public init() {
        var base = mach_timebase_info_data_t()
        mach_timebase_info(&base)
        timebase = base
    }

    public func table() -> [ProcessEntry] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL]
        let stride = MemoryLayout<kinfo_proc>.stride
        // The table may grow between the two calls.
        for spare in [32, 256, 2048] {
            var size = 0
            guard sysctl(&mib, 3, nil, &size, nil, 0) == 0 else { return [] }
            let room = size / stride + spare
            var failed = false
            let entries = [kinfo_proc](unsafeUninitializedCapacity: room) { buffer, count in
                var bytes = room * stride
                failed = sysctl(&mib, 3, buffer.baseAddress, &bytes, nil, 0) != 0
                count = failed ? 0 : bytes / stride
            }
            if !failed { return entries.map(Self.entry) }
        }
        return []
    }

    private static func entry(_ k: kinfo_proc) -> ProcessEntry {
        let start = k.kp_proc.p_un.__p_starttime, terminal = k.kp_eproc.e_tdev
        return ProcessEntry(
            pid: k.kp_proc.p_pid, parent: k.kp_eproc.e_ppid,
            started: UInt64(max(0, start.tv_sec)) * 1_000_000 + UInt64(max(0, start.tv_usec)),
            terminal: terminal == -1 ? nil : terminal, group: k.kp_eproc.e_pgid, foreground: k.kp_eproc.e_tpgid,
            isZombie: Int32(k.kp_proc.p_stat) == SZOMB, isForeign: k.kp_eproc.e_ucred.cr_uid != getuid())
    }

    public func cost(of pid: pid_t) -> ProcessCost? {
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        guard result == 0 else { return nil }
        // Mach ticks, not ns: 125/3 ns each on Apple silicon.
        func ns(_ ticks: UInt64) -> UInt64 { ticks * UInt64(timebase.numer) / UInt64(timebase.denom) }
        return ProcessCost(cpu: ns(info.ri_user_time + info.ri_system_time),
                           children: ns(info.ri_child_user_time + info.ri_child_system_time), footprint: info.ri_phys_footprint)
    }

    public func name(of pid: pid_t) -> String {
        ProcessName.shown(kernel: Self.kernelName(pid), arguments: { Self.arguments(of: pid) })
    }

    public func kernelName(of pid: pid_t) -> String { Self.kernelName(pid) }

    private static func kernelName(_ pid: pid_t) -> String {
        var buffer = [UInt8](repeating: 0, count: 64)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        return String(decoding: buffer.prefix(Int(max(0, length))), as: UTF8.self)
    }

    /// The first arguments. Only the program and the script are looked at: arguments may hold secrets.
    private static func arguments(of pid: pid_t) -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return [] }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &bytes, &size, nil, 0) == 0, size > 4 else { return [] }
        let count = bytes.withUnsafeBytes { Int($0.loadUnaligned(as: Int32.self)) }
        // argc, the path of the program, zeros, then the arguments one after the other.
        var rest = bytes[4 ..< size].drop { $0 != 0 }.drop { $0 == 0 }
        var out: [String] = []
        while out.count < min(count, 2), let end = rest.firstIndex(of: 0) {
            out.append(String(decoding: rest[..<end], as: UTF8.self))
            rest = rest[(end + 1)...]
        }
        return out
    }

    public func gpuClients() -> [GPUClient]? { GPUClient.readAll() }
    public func uptime() -> UInt64 { clock_gettime_nsec_np(CLOCK_UPTIME_RAW) }
    public func wallTime() -> UInt64 { clock_gettime_nsec_np(CLOCK_REALTIME) / 1000 }
}

enum ProcessName {
    private static let interpreters: Set<String> = ["node", "bun", "deno", "python", "python3", "ruby", "perl", "php"]

    /// What people call it. Claude Code's program file is named after its version, and "node" alone says little.
    static func shown(kernel: String, arguments: () -> [String]) -> String {
        let looksLikeVersion = kernel.contains { $0.isNumber } && kernel.allSatisfy { $0.isNumber || $0 == "." || $0 == "-" }
        if kernel.isEmpty || looksLikeVersion {
            let name = arguments().first.map(lastPart) ?? ""
            return name.isEmpty ? kernel : name
        }
        // "python3.12" and "Python" are python too.
        let plain = kernel.lowercased().prefix { $0.isLetter || $0 == "3" }
        guard interpreters.contains(String(plain)) else { return kernel }
        let all = arguments()
        guard all.count > 1, !all[1].hasPrefix("-"), !all[1].contains(" ") else { return kernel }
        var script = lastPart(all[1])
        // ".../vite/bin/index.js" is vite.
        if ["index.js", "cli.js", "main.js", "main.py", "__main__.py"].contains(script) {
            let parts = all[1].split(separator: "/").dropLast().filter { !["bin", "dist", "lib", "src", "cjs"].contains($0) }
            if let folder = parts.last { script = String(folder) }
        }
        return script.isEmpty ? kernel : "\(kernel) · \(script)"
    }

    private static func lastPart(_ path: String) -> String {
        let part = path.split(separator: "/").last.map(String.init) ?? ""
        return part.hasPrefix("-") ? String(part.dropFirst()) : part // a login shell calls itself "-zsh"
    }
}
