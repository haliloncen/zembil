import Darwin
import Foundation

/// The development channel's server: the folder `dev-publish.sh` writes, read-only over HTTP on 127.0.0.1, and only
/// while an update check or download needs it.
///
/// Why a server at all: Sparkle reads a `file://` appcast, but it refuses an archive whose URL is not http or https
/// (`SUAppcastItem`, "File URL must have a http or https URL scheme"). So the development build names a loopback feed,
/// and Zembil serves it itself, in-process, instead of a daemon that would run all the time:
///
/// - `reservePort()` picks a free port and lets it go again, so that the feed URL can be named before any check (Sparkle
///   asks for it when it starts). Later `listen()` takes the same port again when it is still free.
/// - `listen()` before a check and before a download; after `idleSeconds` without a request, and when `busy()` says no
///   update session is running, it closes the socket.
/// - Only `GET` and `HEAD`, only a plain file name of the folder (no `/`, no `..`, no hidden file, no link), only with a
///   `Host` of 127.0.0.1 or localhost on its own port (a web page that rebinds a name to 127.0.0.1 gets nothing).
public final class DevFeedServer: @unchecked Sendable {
    public let folder: URL
    /// How long the socket stays open after the last request.
    public var idleSeconds: Double = 120
    /// True while Sparkle may still come back (an update session runs, its window is open): the socket stays.
    public var keepOpen: Bool {
        get { lock.withLock { held } }
        set { lock.withLock { held = newValue } }
    }
    public var log: (@Sendable (String) -> Void)?

    private let lock = NSLock()
    private var socket: Int32 = -1
    private var source: DispatchSourceRead?
    private var reserved: UInt16?
    private var lastRequest = Date.distantPast
    private var held = false
    private var idleTimer: DispatchSourceTimer?
    // A queue label. l10n-scan: off
    private let queue = DispatchQueue(label: "works.halil.zembil.devfeed")
    // l10n-scan: on
    private var served: [String] = []
    /// Requests answered ("200 /appcast.xml"), for tests and the log.
    public var answered: [String] { lock.withLock { served } }

    public init(folder: URL) {
        self.folder = folder.standardizedFileURL
    }

    deinit { stop() }

    /// The port the feed URL names: the one listened on, else the one reserved.
    public var port: UInt16? { lock.withLock { reserved } }
    public var isListening: Bool { lock.withLock { socket >= 0 } }

    /// Picks a free port on 127.0.0.1 without listening on it.
    @discardableResult
    public func reservePort() -> UInt16? {
        if let port { return port }
        let fd = Self.bound(port: 0)
        guard fd >= 0 else { return nil }
        let port = Self.localPort(fd)
        close(fd)
        lock.withLock { reserved = port }
        return port
    }

    /// Opens the socket (the reserved port when it is free, else another one), or keeps it open for another while.
    @discardableResult
    public func listen() -> UInt16? {
        lock.lock()
        lastRequest = Date()
        if socket >= 0 { defer { lock.unlock() }; return reserved }
        lock.unlock()
        var fd = Self.bound(port: port ?? 0)
        if fd < 0 { fd = Self.bound(port: 0) }
        guard fd >= 0, Darwin.listen(fd, 16) == 0 else {
            if fd >= 0 { close(fd) }
            log?("devfeed: cannot listen (\(String(cString: strerror(errno))))")
            return nil
        }
        let port = Self.localPort(fd)
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
        source.setEventHandler { [weak self] in self?.accept() }
        source.setCancelHandler { close(fd) }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 5, repeating: 5)
        timer.setEventHandler { [weak self] in self?.closeWhenIdle() }
        lock.withLock {
            socket = fd
            reserved = port
            self.source = source
            idleTimer = timer
        }
        source.resume()
        timer.resume()
        log?("devfeed: listening on 127.0.0.1:\(port) for \(folder.path)")
        return port
    }

    /// Closes the socket now. The reserved port is kept for the next `listen()`.
    public func stop() {
        let (source, timer) = lock.withLock { () -> (DispatchSourceRead?, DispatchSourceTimer?) in
            defer { self.source = nil; idleTimer = nil; socket = -1 }
            return (self.source, idleTimer)
        }
        timer?.cancel()
        source?.cancel()
    }

    private func closeWhenIdle() {
        let (idle, held) = lock.withLock { (Date().timeIntervalSince(lastRequest), self.held) }
        guard idle >= idleSeconds, !held else { return }
        log?("devfeed: idle for \(Int(idle)) s, closed")
        stop()
    }

    // MARK: requests

    private func accept() {
        let fd = lock.withLock { socket }
        guard fd >= 0 else { return }
        let client = Darwin.accept(fd, nil, nil)
        guard client >= 0 else { return }
        lock.withLock { lastRequest = Date() }
        DispatchQueue.global(qos: .utility).async { [self] in
            answer(client)
            close(client)
        }
    }

    private func answer(_ client: Int32) {
        var on: Int32 = 1
        setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
        var timeout = timeval(tv_sec: 5, tv_usec: 0)
        setsockopt(client, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(client, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
        guard let head = Self.readHead(client) else { return }
        let response = Self.route(head, folder: folder, port: port ?? 0)
        lock.withLock { served.append("\(response.status) \(response.path)") }
        write(client, response)
    }

    /// What one request gets. Pure, so that the rules are tested without a socket.
    struct Response: Equatable {
        var status: Int
        var path: String
        var file: URL?
        var length: Int = 0
        // HTTP, not words. l10n-scan: off
        var type = "text/plain; charset=utf-8"
        // l10n-scan: on
        var bodyOnly = true
    }

    static func route(_ head: String, folder: URL, port: UInt16) -> Response {
        let lines = head.components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ", omittingEmptySubsequences: true) ?? []
        guard parts.count == 3, parts[2].hasPrefix("HTTP/1.") else { return Response(status: 400, path: "-") }
        let method = String(parts[0]), target = String(parts[1])
        guard method == "GET" || method == "HEAD" else { return Response(status: 405, path: target) }
        // The Host must be the loopback address we listen on, by number or as localhost.
        let host = lines.dropFirst().first { $0.lowercased().hasPrefix("host:") }.map { $0.dropFirst(5).trimmingCharacters(in: .whitespaces).lowercased() }
        guard let host, ["127.0.0.1:\(port)", "localhost:\(port)"].contains(host) else { return Response(status: 403, path: target) }
        let rawPath = target.split(separator: "?", maxSplits: 1).first.map(String.init) ?? target
        guard rawPath.hasPrefix("/"), let name = String(rawPath.dropFirst()).removingPercentEncoding, isPlainName(name) else {
            return Response(status: 404, path: target)
        }
        let file = folder.appendingPathComponent(name)
        // A regular file right in the folder; a link could point anywhere.
        guard let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]),
              values.isRegularFile == true, values.isSymbolicLink != true, let size = values.fileSize else {
            return Response(status: 404, path: target)
        }
        return Response(status: 200, path: target, file: file, length: size, type: contentType(name), bodyOnly: method == "GET")
    }

    /// One component of letters, digits, dots, dashes and underscores that does not start with a dot.
    static func isPlainName(_ name: String) -> Bool {
        guard let first = name.unicodeScalars.first, first != ".", name.count <= 255 else { return false }
        return name.unicodeScalars.allSatisfy { CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-").contains($0) }
    }

    static func contentType(_ name: String) -> String {
        // Media types. l10n-scan: off
        switch (name as NSString).pathExtension.lowercased() {
        case "xml": return "application/xml; charset=utf-8"
        case "zip": return "application/zip"
        case "html": return "text/html; charset=utf-8"
        case "delta": return "application/octet-stream"
        default: return "application/octet-stream"
        }
        // l10n-scan: on
    }

    private func write(_ client: Int32, _ r: Response) {
        // HTTP's reason phrases, read by Sparkle only. l10n-scan: off
        let reason = [200: "OK", 400: "Bad Request", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed"][r.status] ?? "Error"
        // l10n-scan: on
        var header = "HTTP/1.1 \(r.status) \(reason)\r\nConnection: close\r\nCache-Control: no-store\r\n"
        if r.status == 200 {
            header += "Content-Type: \(r.type)\r\nContent-Length: \(r.length)\r\n\r\n"
        } else {
            header += "Content-Length: 0\r\n\r\n"
        }
        guard Self.send(client, Data(header.utf8)), r.status == 200, r.bodyOnly, let file = r.file, let handle = try? FileHandle(forReadingFrom: file) else { return }
        defer { try? handle.close() }
        while let chunk = try? handle.read(upToCount: 64 * 1024), !chunk.isEmpty {
            guard Self.send(client, chunk) else { return }
        }
    }

    private static func send(_ client: Int32, _ data: Data) -> Bool {
        data.withUnsafeBytes { raw -> Bool in
            var offset = 0
            while offset < raw.count {
                let n = Darwin.write(client, raw.baseAddress! + offset, raw.count - offset)
                if n <= 0 { return false }
                offset += n
            }
            return true
        }
    }

    /// The request line and the headers, up to 16 KB.
    private static func readHead(_ client: Int32) -> String? {
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while data.count < 16 * 1024 {
            let n = read(client, &buffer, buffer.count)
            guard n > 0 else { return nil }
            data.append(buffer, count: n)
            if let end = data.range(of: Data("\r\n\r\n".utf8)) { return String(decoding: data[..<end.lowerBound], as: UTF8.self) }
        }
        return nil
    }

    // MARK: sockets

    /// A TCP socket bound to 127.0.0.1:`port` (0: any free one), or -1.
    private static func bound(port: UInt16) -> Int32 {
        let fd = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return -1 }
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &on, socklen_t(MemoryLayout<Int32>.size))
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        address.sin_addr = in_addr(s_addr: inet_addr("127.0.0.1"))
        let ok = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        guard ok == 0 else { close(fd); return -1 }
        return fd
    }

    private static func localPort(_ fd: Int32) -> UInt16 {
        var address = sockaddr_in()
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withUnsafeMutablePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &length) } }
        return UInt16(bigEndian: address.sin_port)
    }
}
