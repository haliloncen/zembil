// Who has the terminal now: the leader of its foreground process group. Two or three system calls, a few microseconds;
// asked only when a command starts or its title changes, never on a clock. And who reads it (`reader(terminal:)`), for
// ⌘V of a picture.

import Darwin

/// The program in a terminal's foreground. Only the program and the script it runs are read: arguments may hold secrets.
public struct ForegroundProcess: Equatable, Sendable {
    /// The kernel's name for it (`node`, `nvim`, `2.1.4` for a program file named after its version).
    public var name: String
    /// At most the first two arguments: the program and, for an interpreter, its script.
    public var arguments: [String]

    public init(name: String, arguments: [String] = []) {
        self.name = name
        self.arguments = Array(arguments.prefix(2))
    }

    /// A shell at its prompt, or the `login` that started it: nobody else has the terminal.
    public var isShell: Bool {
        let plain = name.hasPrefix("-") ? String(name.dropFirst()) : name
        return ["zsh", "bash", "fish", "sh", "dash", "ksh", "tcsh", "csh", "nu", "login"].contains(plain)
    }
}

public enum ForegroundProbe {
    /// The foreground process of the terminal whose master side is `fd`; nil when it cannot be read or a shell has it.
    public static func read(terminal fd: Int32) -> ForegroundProcess? {
        guard fd >= 0 else { return nil }
        let group = tcgetpgrp(fd)
        guard group > 0 else { return nil }
        let process = read(pid: group)
        return process?.isShell == false ? process : nil
    }

    /// The program that reads the terminal now, which need not lead its foreground process group: of the group's
    /// members whose standard input is the terminal, the one deepest in the family. A program that runs another one on
    /// the terminal gives way to it: Claude Code to the editor it opens on Ctrl+G (in Claude Code's own process group,
    /// where `read(terminal:)` still sees Claude Code), a wrapper script to the Claude Code it starts. A helper whose input
    /// is a pipe or /dev/null does not count. nil when it cannot be read or a shell at its prompt has the terminal.
    /// A few system calls per member of the group; asked on the user's ⌘V of a picture, never on a clock.
    public static func reader(terminal fd: Int32) -> ForegroundProcess? {
        guard fd >= 0 else { return nil }
        let group = tcgetpgrp(fd)
        guard group > 0 else { return nil }
        let process = read(pid: readerPID(group: group) ?? group)
        return process?.isShell == false ? process : nil
    }

    /// A member of a foreground process group, as far as `reader(among:)` needs it.
    struct Member: Equatable {
        var pid: pid_t
        var parent: pid_t
        /// When it started, in microseconds: of two equally deep readers the later one is in front.
        var started: Int64
        /// Its standard input is the terminal.
        var readsTerminal: Bool
    }

    /// Of `members`, the one that reads the terminal: deepest in the family (parents followed within the group) among
    /// those whose input is the terminal; nil when none of them reads it.
    static func reader(among members: [Member]) -> pid_t? {
        let byPID = Dictionary(members.map { ($0.pid, $0) }, uniquingKeysWith: { first, _ in first })
        func depth(_ member: Member) -> Int {
            var depth = 0, next = byPID[member.parent], seen: Set<pid_t> = [member.pid]
            while let parent = next, seen.insert(parent.pid).inserted {
                depth += 1
                next = byPID[parent.parent]
            }
            return depth
        }
        return members.filter(\.readsTerminal).max { (depth($0), $0.started) < (depth($1), $1.started) }?.pid
    }

    private static func readerPID(group: pid_t) -> pid_t? {
        let list = processes(inGroup: group)
        // The terminal of the group: every member has it as its controlling terminal.
        guard let terminal = (list.first { $0.kp_proc.p_pid == group } ?? list.first)?.kp_eproc.e_tdev, terminal != -1 else { return nil }
        return reader(among: list.map { info in
            let start = info.kp_proc.p_un.__p_starttime
            return Member(pid: info.kp_proc.p_pid, parent: info.kp_eproc.e_ppid, started: Int64(start.tv_sec) * 1_000_000 + Int64(start.tv_usec),
                          readsTerminal: input(of: info.kp_proc.p_pid, is: terminal))
        })
    }

    /// The processes of a process group, from the kernel's table.
    private static func processes(inGroup group: pid_t) -> [kinfo_proc] {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PGRP, group]
        var size = 0
        guard sysctl(&mib, 4, nil, &size, nil, 0) == 0, size > 0 else { return [] }
        let stride = MemoryLayout<kinfo_proc>.stride
        // Room for a few that start meanwhile.
        var list = [kinfo_proc](repeating: kinfo_proc(), count: size / stride + 4)
        size = list.count * stride
        guard sysctl(&mib, 4, &list, &size, nil, 0) == 0 else { return [] }
        return Array(list.prefix(size / stride))
    }

    /// Whether the standard input of `pid` is the terminal device `terminal` (false when it cannot be read).
    private static func input(of pid: pid_t, is terminal: dev_t) -> Bool {
        var info = vnode_fdinfo()
        let size = Int32(MemoryLayout<vnode_fdinfo>.size)
        guard proc_pidfdinfo(pid, 0, PROC_PIDFDVNODEINFO, &info, size) == size else { return false }
        let stat = info.pvi.vi_stat
        return stat.vst_mode & S_IFMT == S_IFCHR && dev_t(bitPattern: stat.vst_rdev) == terminal
    }

    static func read(pid: pid_t) -> ForegroundProcess? {
        var buffer = [UInt8](repeating: 0, count: 64)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        if length > 0 { return ForegroundProcess(name: String(decoding: buffer.prefix(Int(length)), as: UTF8.self), arguments: arguments(of: pid)) }
        // A program that runs as another user (top is set-user-ID root) keeps its name from us, but not its short name.
        return command(of: pid).map { ForegroundProcess(name: $0, arguments: []) }
    }

    /// The kernel's short name of the process (16 characters at most), which anyone may read.
    static func command(of pid: pid_t) -> String? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0, size > 0 else { return nil }
        let name = withUnsafeBytes(of: &info.kp_proc.p_comm) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        return name.isEmpty ? nil : name
    }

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
}
