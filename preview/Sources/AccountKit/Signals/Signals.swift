import Darwin
import Foundation

/// Whether claude-swap runs: its menu bar app (inside "claude-swap Menubar.app", bundle id `com.claude-swap.menubar`)
/// or its command line (`cswap auto`, `cswap menubar`). Then claude-swap manages the accounts and Zembil does not switch.
public protocol SwapToolDetecting: Sendable {
    func isRunning() -> Bool
}

public struct FixedSwapTool: SwapToolDetecting {
    public var running: Bool
    public init(running: Bool) { self.running = running }
    public func isRunning() -> Bool { running }
}

public struct SwapToolDetector: SwapToolDetecting {
    public init() {}

    public func isRunning() -> Bool {
        let me = getuid()
        for pid in Self.pids() where pid > 0 {
            guard Self.owner(of: pid) == me else { continue }
            if let path = Self.path(of: pid), Self.isSwapTool(path: path) { return true }
            // `cswap` runs as Python; only Python processes are asked for their arguments, and only matched, never kept.
            let name = Self.name(of: pid).lowercased()
            if name.hasPrefix("python"), Self.arguments(of: pid).prefix(3).contains(where: Self.isSwapTool(argument:)) { return true }
        }
        return false
    }

    static func isSwapTool(path: String) -> Bool {
        path.contains("/claude-swap Menubar.app/") || path.hasSuffix("/cswap") || path.hasSuffix("/claude-swap")
    }

    static func isSwapTool(argument: String) -> Bool {
        let last = argument.split(separator: "/").last.map(String.init) ?? argument
        return last == "cswap" || last == "claude-swap" || argument.contains("claude_swap") || argument.contains("/claude-swap/")
    }

    static func pids() -> [pid_t] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(count) + 32)
        let n = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return n > 0 ? Array(pids.prefix(Int(n))) : []
    }

    static func owner(of pid: pid_t) -> uid_t? {
        var info = proc_bsdshortinfo()
        let size = Int32(MemoryLayout<proc_bsdshortinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDT_SHORTBSDINFO, 0, &info, size) == size else { return nil }
        return info.pbsi_uid
    }

    static func path(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4 * 1024)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return text(buffer)
    }

    static func name(of pid: pid_t) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        guard proc_name(pid, &buffer, UInt32(buffer.count)) > 0 else { return "" }
        return text(buffer)
    }

    static func text(_ buffer: [CChar]) -> String {
        String(decoding: buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }

    /// argv from `KERN_PROCARGS2`: an argument count, the executable path, padding, then the arguments.
    static func arguments(of pid: pid_t) -> [String] {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 4 else { return [] }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return [] }
        let argc = buffer.withUnsafeBytes { $0.load(as: Int32.self) }
        var i = 4
        while i < size, buffer[i] != 0 { i += 1 } // executable path
        while i < size, buffer[i] == 0 { i += 1 } // padding
        var args: [String] = []
        while i < size, args.count < Int(argc) {
            let start = i
            while i < size, buffer[i] != 0 { i += 1 }
            args.append(String(decoding: buffer[start ..< i], as: UTF8.self))
            i += 1
        }
        return args
    }
}
