import CryptoKit
import Foundation
import Sparkle
import Testing
@testable import UpdateKit

/// Runs a script of preview/scripts; never with the keychain's key: every signing test passes `--ed-key-file` with a
/// throwaway key made here.
@discardableResult
func run(_ arguments: [String], environment: [String: String] = [:]) throws -> (status: Int32, out: String, err: String) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = arguments
    process.environment = ProcessInfo.processInfo.environment.merging(environment) { $1 }
    let out = Pipe(), err = Pipe()
    process.standardOutput = out
    process.standardError = err
    try process.run()
    // Read before waiting: a full pipe would stop the script.
    let o = out.fileHandleForReading.readDataToEndOfFile(), e = err.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: o, as: UTF8.self), String(decoding: e, as: UTF8.self))
}

func script(_ name: String) -> String { packageFolder.appendingPathComponent("scripts/\(name)").path }

/// A throwaway EdDSA key in Sparkle's key-file format (the 32-byte seed, base64), in a scratch folder.
struct ThrowawayKey {
    let key = Curve25519.Signing.PrivateKey()
    let file: URL

    init(in folder: URL) throws {
        file = folder.appendingPathComponent("throwaway-eddsa-seed.b64")
        try (key.rawRepresentation.base64EncodedString() + "\n").write(to: file, atomically: true, encoding: .utf8)
    }

    var publicKey: String { key.publicKey.rawRepresentation.base64EncodedString() }
}

/// The pieces of Sparkle that sign-app.sh signs, inside out, under an app.
func sparklePieces(of app: URL) -> [URL] {
    let framework = app.appendingPathComponent("Contents/Frameworks/Sparkle.framework")
    return [framework.appendingPathComponent("Versions/B/Autoupdate"), framework.appendingPathComponent("Versions/B/Updater.app"), framework]
}

/// What `codesign --display` says of a piece: its flags ("adhoc,runtime") and its first authority (nil when ad hoc).
func signing(of url: URL) throws -> (flags: String, authority: String?) {
    let r = try run(["codesign", "--display", "--verbose=2", url.path])
    let text = r.err + r.out
    let flags = text.range(of: #"flags=0x[0-9a-f]+\(([^)]*)\)"#, options: .regularExpression).map { String(text[$0]) } ?? ""
    let authority = text.split(separator: "\n").first { $0.hasPrefix("Authority=") }.map { String($0.dropFirst("Authority=".count)) }
    return (flags, authority)
}

/// The entitlements a piece is signed with (`codesign --display --entitlements`); empty when it has none.
func entitlements(of url: URL) throws -> [String: Any] {
    let r = try run(["codesign", "--display", "--entitlements", "-", "--xml", url.path])
    guard let data = r.out.data(using: .utf8), !data.isEmpty else { return [:] }
    return try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] ?? [:]
}

/// A small app bundle that passes for a Zembil build: its Info.plist, a signed executable (a copy of /usr/bin/true).
/// `sparkle`: with a copy of SwiftPM's Sparkle.framework (no XPC services, as bundle.sh embeds it), every piece signed ad
/// hoc *without* the hardened runtime, so that a test sees whether it was signed again.
func fakeApp(in folder: URL, build: String, version: String, channel: String?, extra: [String: Any] = [:], sparkle: Bool = false) throws -> URL {
    let app = folder.appendingPathComponent("\(build)/Zembil.app", isDirectory: true)
    let macOS = app.appendingPathComponent("Contents/MacOS", isDirectory: true)
    try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
    try FileManager.default.copyItem(at: URL(fileURLWithPath: "/usr/bin/true"), to: macOS.appendingPathComponent("Zembil"))
    var info: [String: Any] = [
        "CFBundleIdentifier": "works.halil.zembil.tests.fake", "CFBundleExecutable": "Zembil", "CFBundlePackageType": "APPL",
        "CFBundleName": "Zembil", "CFBundleVersion": build, "CFBundleShortVersionString": version, "ZembilCommit": "-",
        "SUPublicEDKey": UpdateConfiguration.publicKey, "LSMinimumSystemVersion": "26.0",
    ]
    if let channel { info[UpdateInfoKey.channel] = channel }
    info.merge(extra) { $1 }
    try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0).write(to: app.appendingPathComponent("Contents/Info.plist"))
    if sparkle {
        let source = packageFolder.appendingPathComponent(".build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework")
        let framework = app.appendingPathComponent("Contents/Frameworks/Sparkle.framework")
        try FileManager.default.createDirectory(at: framework.deletingLastPathComponent(), withIntermediateDirectories: true)
        #expect(try run(["ditto", source.path, framework.path]).status == 0)
        try? FileManager.default.removeItem(at: framework.appendingPathComponent("Versions/B/XPCServices"))
        try? FileManager.default.removeItem(at: framework.appendingPathComponent("XPCServices"))
        for piece in sparklePieces(of: app) {
            let r = try run(["codesign", "--force", "--sign", "-", piece.path])
            #expect(r.status == 0, "\(r.err)")
        }
    }
    let signed = try run(["codesign", "--force", "--sign", "-", app.path])
    #expect(signed.status == 0, "\(signed.err)")
    return app
}

/// An appcast's items, as Sparkle reads them: build, version, enclosure, signature, length.
struct FeedItem {
    var build: String, version: String, url: String, signature: String, length: Int, notes: String, minimumSystem: String
}

func feedItems(_ feed: URL) throws -> [FeedItem] {
    let doc = try XMLDocument(contentsOf: feed)
    let sparkle = "http://www.andymatuschak.org/xml-namespaces/sparkle"
    return try doc.nodes(forXPath: "/rss/channel/item").compactMap { $0 as? XMLElement }.map { item in
        let enclosure = try #require(item.elements(forName: "enclosure").first)
        func child(_ name: String) -> String { item.elements(forLocalName: name, uri: sparkle).first?.stringValue ?? "" }
        return FeedItem(build: child("version"), version: child("shortVersionString"),
                        url: enclosure.attribute(forName: "url")?.stringValue ?? "",
                        signature: enclosure.attribute(forLocalName: "edSignature", uri: sparkle)?.stringValue ?? "",
                        length: Int(enclosure.attribute(forName: "length")?.stringValue ?? "") ?? -1,
                        notes: item.elements(forName: "description").first?.stringValue ?? "", minimumSystem: child("minimumSystemVersion"))
    }
}

@Suite("Updates: build numbers")
struct BuildNumberTests {
    private func next(_ now: String, _ previous: String...) throws -> String {
        let r = try run([script("build-number.sh")] + previous, environment: ["BUILD_NOW": now])
        #expect(r.status == 0, "\(r.err)")
        return r.out.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The UTC minute, and never below or equal to a number given before: Sparkle offers only a greater one.
    @Test func everyBuildIsGreaterThanTheOneBefore() throws {
        #expect(try next("202612181430") == "202612181430")
        #expect(try next("202612181430", "2") == "202612181430")
        #expect(try next("202612181430", "202612181430") == "202612181431")
        #expect(try next("202612181430", "202612181500", "7") == "202612181501")
        #expect(try next("202612181430", "not-a-number") == "202612181430")
        let comparator = SUStandardVersionComparator.default
        var last = "2"
        for (now, previous) in [("202612181430", "2"), ("202612181430", "202612181430"), ("202612181429", "202612181431"), ("202701010000", "202612181432")] {
            let n = try next(now, previous)
            #expect(comparator.compareVersion(n, toVersion: previous) == .orderedDescending, "\(n) > \(previous)")
            #expect(comparator.compareVersion(n, toVersion: last) == .orderedDescending, "\(n) > \(last)")
            last = n
        }
        let bad = try run([script("build-number.sh")], environment: ["BUILD_NOW": "2026-12-18"])
        #expect(bad.status != 0)
    }

    /// Without a clock given it is today's UTC minute, 12 digits.
    @Test func theClockIsUTC() throws {
        let r = try run([script("build-number.sh")])
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd"
        #expect(r.out.hasPrefix(formatter.string(from: Date())) || r.out.hasPrefix(formatter.string(from: Date().addingTimeInterval(-60))))
        #expect(r.out.trimmingCharacters(in: .whitespacesAndNewlines).count == 12)
    }
}

@Suite("Updates: the development channel, end to end", .serialized)
@MainActor
struct DevPublishTests {
    /// Two builds go into a scratch feed, signed with a throwaway key: newest first, each archive's signature verifies, and
    /// Sparkle itself, asked from the older build through the loopback server, offers the newer one.
    @Test func publishTwoBuildsAndTheNewerIsOffered() async throws {
        let dir = try scratchFolder("publish")
        defer { try? FileManager.default.removeItem(at: dir) }
        let key = try ThrowawayKey(in: dir)
        let feedDir = dir.appendingPathComponent("feed", isDirectory: true)
        // The apps carry the throwaway public key: dev-publish checks the signature against the app's own SUPublicEDKey.
        let older = try fakeApp(in: dir, build: "202612180900", version: "0.2", channel: "development", extra: ["SUPublicEDKey": key.publicKey])
        let newer = try fakeApp(in: dir, build: "202612181000", version: "0.3", channel: "development",
                                extra: ["SUPublicEDKey": key.publicKey, "LSMinimumSystemVersion": "15.0"])
        for app in [older, newer] {
            let r = try run([script("dev-publish.sh"), "--feed-dir", feedDir.path, "--ed-key-file", key.file.path, "--no-ping", app.path])
            #expect(r.status == 0, "\(r.err)")
            #expect(!r.out.contains("told the running"), "a scratch feed is never pinged")
        }

        let feed = feedDir.appendingPathComponent("appcast.xml")
        let items = try feedItems(feed)
        #expect(items.map(\.build) == ["202612181000", "202612180900"])
        #expect(items.map(\.version) == ["0.3", "0.2"])
        // The minimum is the package's own LSMinimumSystemVersion.
        #expect(items.map(\.minimumSystem) == ["15.0", "26.0"])
        for item in items {
            #expect(item.url == "Zembil-\(item.build).zip")
            // The island's Release Notes page, where the app looks for it.
            let page = try #require(DevChannelNotes.page(build: item.build, in: feedDir), "notes-\(item.build).html")
            #expect(page.lastPathComponent == "notes-\(item.build).html")
            let html = try String(contentsOf: page, encoding: .utf8)
            #expect(html.contains("<title>Zembil \(item.version) (\(item.build))</title>"))
            #expect(html.contains("<li>"))
            let archive = try Data(contentsOf: feedDir.appendingPathComponent(item.url))
            #expect(archive.count == item.length)
            let signature = try #require(Data(base64Encoded: item.signature))
            #expect(key.key.publicKey.isValidSignature(signature, for: archive), "\(item.url)")
            // Another key's signature does not pass.
            #expect(!Curve25519.Signing.PrivateKey().publicKey.isValidSignature(signature, for: archive))
            // The archive holds the app itself (ditto --keepParent).
            let listing = try run(["unzip", "-l", feedDir.appendingPathComponent(item.url).path])
            #expect(listing.out.contains("Zembil.app/Contents/Info.plist"))
        }

        // Sparkle's turn: the older build, with the throwaway public key, reads the scratch feed through DevFeedServer.
        // One fixed name, deleted afterwards through cfprefsd (`defaults delete`): Sparkle keeps its state (last check,
        // choices) in the host's defaults.
        let id = "works.halil.zembil.tests.probe"
        let host = try fakeApp(in: dir.appendingPathComponent("host"), build: "202612180900", version: "0.2", channel: "development",
                               extra: ["CFBundleIdentifier": id, "SUPublicEDKey": key.publicKey, UpdateInfoKey.devFeedFolder: feedDir.path,
                                       "SUEnableAutomaticChecks": false, "SUAutomaticallyUpdate": false, "SUVerifyUpdateBeforeExtraction": true])
        defer {
            UserDefaults.standard.removePersistentDomain(forName: id)
            CFPreferencesAppSynchronize(id as CFString)
            _ = try? run(["defaults", "delete", id])
            try? FileManager.default.removeItem(at: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences/\(id).plist"))
        }
        let bundle = try #require(Bundle(url: host))
        let configuration = try #require(UpdateConfiguration(info: bundle.infoDictionary ?? [:], home: dir))
        #expect(configuration.devFolder.path == feedDir.path)
        var lines: [String] = []
        let updater = SparkleUpdater(configuration: configuration, bundle: bundle, log: { lines.append($0) })
        updater.start()
        #expect(updater.state.isEnabled, "\(lines)")
        let (found, reason) = await withCheckedContinuation { (done: CheckedContinuation<(UpdateItem?, String?), Never>) in
            updater.onProbe = { done.resume(returning: ($0, $1)) }
            updater.probe()
        }
        #expect(found?.build == "202612181000", "\(reason ?? "") \(lines)")
        #expect(found?.version == "0.3")
        #expect(updater.server?.answered.contains("200 /appcast.xml") == true)
        updater.server?.stop()

        // sign_update agrees: the signature verifies with the same key.
        let newest = items[0]
        let verified = try run([packageFolder.appendingPathComponent(".build/artifacts/sparkle/Sparkle/bin/sign_update").path, "--ed-key-file", key.file.path,
                                "--verify", feedDir.appendingPathComponent(newest.url).path, newest.signature])
        #expect(verified.status == 0, "\(verified.err)")
    }

    /// The feed keeps the newest builds and deletes the archives it drops; an older build is refused; a release build too.
    @Test func theFeedKeepsTheNewestAndRefusesTheRest() throws {
        let dir = try scratchFolder("keep")
        defer { try? FileManager.default.removeItem(at: dir) }
        let key = try ThrowawayKey(in: dir)
        let feedDir = dir.appendingPathComponent("feed", isDirectory: true)
        func publish(_ app: URL, keep: Int = 2, _ more: [String] = []) throws -> (status: Int32, out: String, err: String) {
            try run([script("dev-publish.sh"), "--feed-dir", feedDir.path, "--ed-key-file", key.file.path, "--keep", "\(keep)", "--no-ping"] + more + [app.path])
        }
        func dev(_ build: String, in sub: String = "", key publicKey: String? = nil) throws -> URL {
            try fakeApp(in: dir.appendingPathComponent(sub), build: build, version: "0.2", channel: "development",
                        extra: ["SUPublicEDKey": publicKey ?? key.publicKey])
        }
        for build in ["202612180800", "202612180900", "202612181000"] {
            #expect(try publish(try dev(build)).status == 0)
        }
        #expect(try feedItems(feedDir.appendingPathComponent("appcast.xml")).map(\.build) == ["202612181000", "202612180900"])
        let files = try FileManager.default.contentsOfDirectory(atPath: feedDir.path)
        #expect(files.filter { $0.hasSuffix(".zip") }.sorted() == ["Zembil-202612180900.zip", "Zembil-202612181000.zip"])
        // The dropped build's notes page went with its archive.
        #expect(files.filter { $0.hasSuffix(".html") }.sorted() == ["notes-202612180900.html", "notes-202612181000.html"])

        let old = try publish(try dev("202612170000", in: "old"))
        #expect(old.status != 0)
        #expect(old.err.contains("older than the feed's newest"))
        let release = try publish(try fakeApp(in: dir.appendingPathComponent("rel"), build: "202612190000", version: "0.3", channel: "release",
                                              extra: ["SUPublicEDKey": key.publicKey]))
        #expect(release.status != 0)
        #expect(release.err.contains("not a development build"))
        // The same build number again: a copy already on it would never take it.
        let same = try publish(try dev("202612181000", in: "same"))
        #expect(same.status != 0)
        #expect(same.err.contains("already in the feed"))
        // Signed with a key the app does not carry (here the real public key): its copies would refuse it.
        let otherKey = try publish(try dev("202612181100", in: "otherkey", key: UpdateConfiguration.publicKey))
        #expect(otherKey.status != 0)
        #expect(otherKey.err.contains("signing key is not the one"))
        // None of them touched the feed.
        #expect(try feedItems(feedDir.appendingPathComponent("appcast.xml")).map(\.build) == ["202612181000", "202612180900"])
        #expect(!FileManager.default.fileExists(atPath: feedDir.appendingPathComponent("Zembil-202612181100.zip").path))

        // --replace puts the same build in place.
        let replacement = try fakeApp(in: dir.appendingPathComponent("replace"), build: "202612181000", version: "0.2.1", channel: "development",
                                      extra: ["SUPublicEDKey": key.publicKey])
        let replaced = try publish(replacement, ["--replace"])
        #expect(replaced.status == 0, "\(replaced.err)")
        #expect(replaced.out.contains("replaced (--replace)"))
        let after = try feedItems(feedDir.appendingPathComponent("appcast.xml"))
        #expect(after.map(\.build) == ["202612181000", "202612180900"])
        #expect(after.map(\.version) == ["0.2.1", "0.2"])
    }
}
