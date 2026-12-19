// The file system as the judge, without letting it hang the terminal: network volumes are never asked, and a look that
// takes too long gives up (the panel stays smooth; the target is simply not marked).
import Darwin
import Foundation
import UniformTypeIdentifiers

public enum FileProbe {
    /// Local volumes only. getfsstat with MNT_NOWAIT never waits for a server.
    static func isLocal(_ path: String) -> Bool { Volumes.shared.isLocal(path) }

    /// A file or folder that exists on a local volume.
    @Sendable public static func kind(_ path: String) -> PathFinder.Kind? {
        guard path.hasPrefix("/"), isLocal(path) else { return nil }
        return PathFinder.onDisk(path)
    }

    /// What a found path is, for the decision what a click does.
    public enum Nature: Equatable, Sendable {
        case folder, application, package, image, pdf, svg, file
    }

    /// A symbolic link is what it points to, as for the check that it exists (`stat` follows it): /tmp, /etc, /var, a
    /// Homebrew `opt/<name>` and a linked project folder are folders. URL resource values would describe the link itself.
    public static func nature(of url: URL) -> Nature {
        let url = pointee(of: url)
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .contentTypeKey])
        let ext = url.pathExtension.lowercased()
        if values?.isDirectory == true {
            if ext == "app" || values?.contentType?.conforms(to: .applicationBundle) == true { return .application }
            return values?.isPackage == true ? .package : .folder
        }
        let type = values?.contentType ?? UTType(filenameExtension: ext)
        if ext == "svg" || type?.conforms(to: .svg) == true { return .svg }
        if type?.conforms(to: .pdf) == true { return .pdf }
        if type?.conforms(to: .image) == true { return .image }
        return .file
    }
}

extension FileProbe {
    /// What a symbolic link points to, link after link (at most 16), each step checked to stay on a local volume before it
    /// is read (as the look never asks a network volume); anything else is returned as it is. Not
    /// `resolvingSymlinksInPath`: that gives /tmp back for /tmp (it drops the /private it found), and /tmp is the link.
    static func pointee(of url: URL) -> URL {
        guard url.isFileURL else { return url }
        var path = url.path // without a trailing slash, which would make lstat follow the link
        var hops = 0
        while hops < 16 {
            var info = stat()
            guard lstat(path, &info) == 0, info.st_mode & S_IFMT == S_IFLNK,
                  let destination = try? FileManager.default.destinationOfSymbolicLink(atPath: path) else { break }
            let next = destination.hasPrefix("/") ? URL(filePath: destination) : URL(filePath: path).deletingLastPathComponent().appending(path: destination)
            path = next.standardized.path
            guard isLocal(path) else { return url }
            hops += 1
        }
        return hops == 0 ? url : URL(filePath: path)
    }
}

/// Mount points and whether they are local; read again when older than a few seconds and somebody asks.
final class Volumes: @unchecked Sendable {
    static let shared = Volumes()
    private let lock = NSLock()
    private var mounts: [(path: String, local: Bool)] = []
    private var read = Date.distantPast

    func isLocal(_ path: String) -> Bool {
        lock.withLock {
            if Date().timeIntervalSince(read) > 5 { refresh() }
            // Longest mount point that holds the path.
            let hit = mounts.first { path == $0.path || path.hasPrefix($0.path == "/" ? "/" : $0.path + "/") }
            return hit?.local ?? true
        }
    }

    private func refresh() {
        read = Date()
        let count = getfsstat(nil, 0, MNT_NOWAIT)
        guard count > 0 else { return }
        let capacity = Int(count) + 4
        let buffer = UnsafeMutablePointer<statfs>.allocate(capacity: capacity)
        defer { buffer.deallocate() }
        let filled = getfsstat(buffer, Int32(capacity * MemoryLayout<statfs>.stride), MNT_NOWAIT)
        guard filled > 0 else { return }
        mounts = (0 ..< Int(filled)).map { index in
            var info = buffer[index]
            let path = withUnsafeBytes(of: &info.f_mntonname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            let type = withUnsafeBytes(of: &info.f_fstypename) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            let local = info.f_flags & UInt32(MNT_LOCAL) != 0 && !["autofs", "nfs", "smbfs", "afpfs", "webdav", "ftp", "cifs"].contains(type)
            return (path, local)
        }.sorted { $0.path.count > $1.path.count }
    }
}

/// Runs one look at the file system with a deadline. One look at a time: while an earlier one still hangs (a dead
/// mount, a permission prompt), new looks give up at once instead of piling up threads.
final class Deadline: @unchecked Sendable {
    static let shared = Deadline()
    // l10n-scan: off (a queue's label, not UI)
    private let queue = DispatchQueue(label: "works.halil.zembil.smart.probe", qos: .userInteractive)
    // l10n-scan: on
    private let lock = NSLock()
    private var busy = false
    /// Gave up at least once (for the bench and the log).
    private(set) var timeouts = 0

    func run<T: Sendable>(within seconds: Double, _ work: @escaping @Sendable () -> T?) -> T? {
        guard lock.withLock({ busy ? false : { busy = true; return true }() }) else { return nil }
        let box = ResultBox<T>()
        let done = DispatchSemaphore(value: 0)
        queue.async { [self] in
            box.value = work()
            lock.withLock { busy = false }
            done.signal()
        }
        guard done.wait(timeout: .now() + seconds) == .success else {
            lock.withLock { timeouts += 1 }
            return nil
        }
        return box.value
    }
}

private final class ResultBox<T>: @unchecked Sendable {
    var value: T?
}
