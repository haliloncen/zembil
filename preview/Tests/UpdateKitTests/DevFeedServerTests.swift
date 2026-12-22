import Foundation
import Testing
import TestWaits
@testable import UpdateKit

func scratchFolder(_ name: String) throws -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("UpdateKitTests-\(name)-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// Plain HTTP over loopback, the way Sparkle fetches it (URLSession, no cache).
func fetch(_ url: URL, method: String = "GET", host: String? = nil) async throws -> (status: Int, body: Data) {
    var request = URLRequest(url: url)
    request.httpMethod = method
    if let host { request.setValue(host, forHTTPHeaderField: "Host") }
    let session = URLSession(configuration: .ephemeral)
    defer { session.invalidateAndCancel() }
    let (data, response) = try await session.data(for: request)
    return ((response as? HTTPURLResponse)?.statusCode ?? 0, data)
}

@Suite("Updates: the development feed's server")
struct DevFeedServerTests {
    private let folder = URL(fileURLWithPath: "/tmp/feed", isDirectory: true)

    private func head(_ line: String, host: String = "127.0.0.1:4000") -> String { "\(line)\r\nHost: \(host)\r\nAccept: */*" }

    @Test func onlyPlainNamesOfTheFolder() {
        #expect(DevFeedServer.isPlainName("appcast.xml"))
        #expect(DevFeedServer.isPlainName("Zembil-202612181430.zip"))
        for bad in ["", ".hidden", "../etc/passwd", "a/b", "..", "%2e%2e", "a b", "x\u{0}y", "Zembil.app/Contents"] {
            #expect(!DevFeedServer.isPlainName(bad), "\(bad)")
        }
    }

    @Test func theRequestRules() {
        #expect(DevFeedServer.route(head("POST /appcast.xml HTTP/1.1"), folder: folder, port: 4000).status == 405)
        #expect(DevFeedServer.route(head("GET /appcast.xml"), folder: folder, port: 4000).status == 400)
        #expect(DevFeedServer.route("GET /appcast.xml HTTP/1.1\r\nAccept: */*", folder: folder, port: 4000).status == 403)
        #expect(DevFeedServer.route(head("GET /appcast.xml HTTP/1.1", host: "evil.example:4000"), folder: folder, port: 4000).status == 403)
        #expect(DevFeedServer.route(head("GET /appcast.xml HTTP/1.1", host: "127.0.0.1:4001"), folder: folder, port: 4000).status == 403)
        #expect(DevFeedServer.route(head("GET /..%2Fsecret HTTP/1.1"), folder: folder, port: 4000).status == 404)
        #expect(DevFeedServer.route(head("GET /sub/appcast.xml HTTP/1.1"), folder: folder, port: 4000).status == 404)
    }

    @Test func servesTheFolderOverLoopbackAndNothingElse() async throws {
        let dir = try scratchFolder("serve")
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data("<rss/>".utf8).write(to: dir.appendingPathComponent("appcast.xml"))
        let zip = Data((0..<300_000).map { UInt8($0 % 251) })
        try zip.write(to: dir.appendingPathComponent("Zembil-2.zip"))
        try Data("secret".utf8).write(to: dir.deletingLastPathComponent().appendingPathComponent("\(dir.lastPathComponent)-outside.txt"))
        defer { try? FileManager.default.removeItem(at: dir.deletingLastPathComponent().appendingPathComponent("\(dir.lastPathComponent)-outside.txt")) }
        try FileManager.default.createSymbolicLink(at: dir.appendingPathComponent("link.xml"), withDestinationURL: URL(fileURLWithPath: "/etc/hosts"))

        let server = DevFeedServer(folder: dir)
        defer { server.stop() }
        let reserved = try #require(server.reservePort())
        #expect(!server.isListening)
        let port = try #require(server.listen())
        #expect(port == reserved)
        #expect(server.isListening)
        let base = URL(string: "http://127.0.0.1:\(port)/")!

        let feed = try await fetch(base.appendingPathComponent("appcast.xml"))
        #expect(feed.status == 200)
        #expect(String(decoding: feed.body, as: UTF8.self) == "<rss/>")
        let archive = try await fetch(base.appendingPathComponent("Zembil-2.zip"))
        #expect(archive.status == 200)
        #expect(archive.body == zip)
        #expect(try await fetch(base.appendingPathComponent("Zembil-2.zip"), method: "HEAD").body.isEmpty)
        #expect(try await fetch(base.appendingPathComponent("link.xml")).status == 404)
        #expect(try await fetch(URL(string: "http://127.0.0.1:\(port)/..%2F\(dir.lastPathComponent)-outside.txt")!).status == 404)
        #expect(try await fetch(base.appendingPathComponent("missing.zip")).status == 404)
        #expect(try await fetch(URL(string: "http://localhost:\(port)/appcast.xml")!).status == 200)
        #expect(server.answered.contains("200 /appcast.xml"))

        // Bound to loopback only: the port is not open on the Mac's other addresses.
        #expect(Self.connects(to: Self.otherAddress(), port: port) != true)
    }

    @Test func closesWhenIdleAndOpensTheSamePortAgain() async throws {
        let dir = try scratchFolder("idle")
        defer { try? FileManager.default.removeItem(at: dir) }
        // The server looks every 5 s whether it is idle. Two side by side, so the test waits for one look only: the one an
        // update session holds opens first, so its look comes first too.
        let held = DevFeedServer(folder: dir), server = DevFeedServer(folder: dir)
        defer { held.stop() }
        for s in [held, server] { s.idleSeconds = 0.2 }
        held.keepOpen = true
        #expect(held.listen() != nil)
        let port = try #require(server.listen())
        await until { !server.isListening }
        #expect(!server.isListening)
        try await Task.sleep(for: .milliseconds(200))
        #expect(held.isListening, "an update session keeps it open")
        // The socket itself closes a moment after; until then its port is not free to take again.
        await until { Self.connects(to: "127.0.0.1", port: port) == false }
        #expect(server.port == port)
        #expect(server.listen() == port)
        server.stop()
    }

    /// The first non-loopback IPv4 address of this Mac, if it has one.
    static func otherAddress() -> String? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return nil }
        defer { freeifaddrs(list) }
        var p = list
        while let a = p?.pointee {
            if let sa = a.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET), (a.ifa_flags & UInt32(IFF_LOOPBACK)) == 0 {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(sa, socklen_t(sa.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                    return String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
                }
            }
            p = a.ifa_next
        }
        return nil
    }

    static func connects(to address: String?, port: UInt16) -> Bool? {
        guard let address else { return nil }
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        defer { close(fd) }
        var sa = sockaddr_in()
        sa.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        sa.sin_family = sa_family_t(AF_INET)
        sa.sin_port = port.bigEndian
        sa.sin_addr = in_addr(s_addr: inet_addr(address))
        return withUnsafePointer(to: &sa) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } } == 0
    }
}
