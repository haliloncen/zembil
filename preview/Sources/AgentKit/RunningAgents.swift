import Darwin
import Foundation

/// An agent process of this user that someone is working with right now.
public struct RunningProcess: Sendable, Equatable {
    public var kind: AgentKind
    public var pid: Int32
    public var parent: Int32
    /// The process's working directory, when it could be read.
    public var cwd: String?
    public var started: Date

    public init(kind: AgentKind, pid: Int32, parent: Int32, cwd: String?, started: Date) {
        self.kind = kind
        self.pid = pid
        self.parent = parent
        self.cwd = cwd
        self.started = started
    }
}

/// Finds running agents by their executable: Claude Code's native binary lives in `…/claude/versions/<version>` (its
/// process name is the version), npm installs run under `node` with the package's script as the first argument. Only the
/// executable path and the first argument are looked at, never the rest of the command line (it may hold a prompt).
public enum RunningAgents {
    public static func scan() -> [RunningProcess] {
        var all: [(pid: Int32, parent: Int32, started: Date, kind: AgentKind)] = []
        for entry in table() where entry.uid == getuid() {
            if let kind = kind(of: entry.pid, comm: entry.comm) { all.append((entry.pid, entry.parent, entry.started, kind)) }
        }
        let kinds = Dictionary(all.map { ($0.pid, $0.kind) }, uniquingKeysWith: { a, _ in a })
        return all.compactMap { p in
            // Helpers below an agent and daemons that launchd keeps are not sessions.
            guard p.parent > 1, kinds[p.parent] != p.kind else { return nil }
            return RunningProcess(kind: p.kind, pid: p.pid, parent: p.parent, cwd: cwd(of: p.pid), started: p.started)
        }
    }

    struct Entry { var pid: Int32; var parent: Int32; var uid: uid_t; var comm: String; var started: Date }

    static func table() -> [Entry] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        guard sysctl(&mib, 4, nil, &size, nil, 0) == 0, size > 0 else { return [] }
        let count = size / MemoryLayout<kinfo_proc>.stride + 32
        var procs = [kinfo_proc](repeating: kinfo_proc(), count: count)
        size = count * MemoryLayout<kinfo_proc>.stride
        guard sysctl(&mib, 4, &procs, &size, nil, 0) == 0 else { return [] }
        return procs.prefix(size / MemoryLayout<kinfo_proc>.stride).map { p in
            var comm = p.kp_proc.p_comm
            let name = withUnsafeBytes(of: &comm) { raw in String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self) }
            let start = p.kp_proc.p_un.__p_starttime
            return Entry(pid: p.kp_proc.p_pid, parent: p.kp_eproc.e_ppid, uid: p.kp_eproc.e_ucred.cr_uid, comm: name,
                         started: Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1e6))
        }
    }

    static func kind(of pid: Int32, comm: String) -> AgentKind? {
        let path = executable(of: pid) ?? ""
        if let kind = kind(executable: path, comm: comm) { return kind }
        let base = (path as NSString).lastPathComponent
        guard ["node", "bun", "deno"].contains(base) || ["node", "bun"].contains(comm), let script = firstArgument(of: pid) else { return nil }
        return kind(script: script)
    }

    static func kind(executable path: String, comm: String) -> AgentKind? {
        let base = (path as NSString).lastPathComponent.lowercased()
        if path.contains("/claude/versions/") || base == "claude" { return .claude }
        if base.hasPrefix("codex") { return .codex }
        if base.hasPrefix("opencode") { return .opencode }
        if base == "cursor-agent" || path.contains("/cursor-agent/") { return .cursor }
        if base == "gemini" { return .gemini }
        return nil
    }

    static func kind(script: String) -> AgentKind? {
        let s = script.lowercased()
        if s.contains("claude-code") || s.hasSuffix("/claude") { return .claude }
        if s.contains("@openai/codex") || s.hasSuffix("/codex") || s.hasSuffix("/codex.js") { return .codex }
        if s.contains("opencode") { return .opencode }
        if s.contains("gemini-cli") || s.hasSuffix("/gemini") { return .gemini }
        if s.contains("cursor-agent") { return .cursor }
        return nil
    }

    static func executable(of pid: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        let n = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        return n > 0 ? String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self) : nil
    }

    /// argv[1] from KERN_PROCARGS2 (argc, exec path, padding, argv...). Nothing after it is read.
    static func firstArgument(of pid: Int32) -> String? {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return nil }
        let argc = buffer.withUnsafeBytes { $0.load(as: Int32.self) }
        guard argc >= 2 else { return nil }
        var i = 4
        while i < size, buffer[i] != 0 { i += 1 } // exec path
        while i < size, buffer[i] == 0 { i += 1 } // padding
        while i < size, buffer[i] != 0 { i += 1 } // argv[0]
        i += 1
        let start = i
        while i < size, buffer[i] != 0 { i += 1 }
        guard i > start else { return nil }
        return String(decoding: buffer[start ..< i], as: UTF8.self)
    }

    static func cwd(of pid: Int32) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { raw in String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self) }
        return path.isEmpty ? nil : path
    }
}
