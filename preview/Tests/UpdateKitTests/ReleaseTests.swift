import CryptoKit
import Foundation
import Testing
@testable import UpdateKit

/// release.sh, only ever as a dry run here: signed ad hoc, nothing sent to Apple, the update signed with a throwaway key,
/// a prebuilt stand-in for the release build (a test cannot run `swift build` on the package it is part of).
@Suite("Updates: release.sh --dry-run and the appcast", .serialized)
struct ReleaseTests {
    /// A release build stand-in, with Sparkle's framework whose pieces are signed without the hardened runtime: release.sh
    /// must sign every one of them again.
    private func releaseApp(in dir: URL, version: String = "0.3", build: String = "202612181430", extra: [String: Any] = [:]) throws -> URL {
        try fakeApp(in: dir, build: build, version: version, channel: "release",
                    extra: [UpdateInfoKey.feedURL: "https://zembil.halil.works/appcast.xml", "CFBundleIdentifier": "works.halil.zembil.tests.release"]
                        .merging(extra) { $1 },
                    sparkle: true)
    }

    private func notes(in dir: URL) throws -> URL {
        let url = dir.appendingPathComponent("0.3.md")
        try "# Zembil 0.3\n\nZembil **updates itself**.\n\n- Restart Now asks first\n- [Website](https://zembil.halil.works)\n\n<script>x</script>\n"
            .write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    @Test func aDryRunMakesEverythingAndUploadsNothing() throws {
        let dir = try scratchFolder("release")
        defer { try? FileManager.default.removeItem(at: dir) }
        let key = try ThrowawayKey(in: dir)
        let app = try releaseApp(in: dir)
        let notes = try notes(in: dir)
        // The published appcast already holds 0.2.
        let previous = dir.appendingPathComponent("published.xml")
        let old = try run(["python3", script("appcast.py"), "add", previous.path, "--version", "0.2", "--build", "202612010000",
                           "--url", "https://github.com/haliloncen/zembil/releases/download/v0.2/Zembil-0.2.zip", "--length", "10",
                           "--signature", String(repeating: "A", count: 86) + "=="])
        #expect(old.status == 0, "\(old.err)")
        let out = dir.appendingPathComponent("dist/0.3")
        // The prebuilt pieces have no hardened runtime yet.
        for piece in sparklePieces(of: app) + [app] { #expect(try !signing(of: piece).flags.contains("runtime"), "\(piece.lastPathComponent)") }
        let r = try run([script("release.sh"), "0.3", "--dry-run", "--app", app.path, "--notes", notes.path, "--appcast", previous.path,
                         "--ed-key-file", key.file.path, "--out", out.path])
        #expect(r.status == 0, "\(r.out)\n\(r.err)")

        // Every piece of the prebuilt app was signed again, inside out, with the hardened runtime (ad hoc in a dry run;
        // Developer ID and a timestamp in a real release, the same script).
        let packaged = out.appendingPathComponent("Zembil.app")
        for piece in sparklePieces(of: packaged) + [packaged] {
            let signed = try signing(of: piece)
            #expect(signed.flags.contains("adhoc") && signed.flags.contains("runtime"), "\(piece.lastPathComponent): \(signed.flags)")
        }
        #expect(try run(["codesign", "--verify", "--strict", "--deep", packaged.path]).status == 0)
        // The test key is not the app's SUPublicEDKey (the real one): a dry run says so, a real release refuses.
        #expect(r.out.contains("the test key is not the app's SUPublicEDKey"))

        // Everything is there.
        for name in ["Zembil.app", "Zembil-0.3.zip", "Zembil-0.3.dmg", "appcast.xml", "zembil.rb", "release-notes.html"] {
            #expect(FileManager.default.fileExists(atPath: out.appendingPathComponent(name).path), "\(name)")
        }
        // Apple and the network are only printed, and the keychain's key is never asked for.
        #expect(r.out.contains("(dry run, not run) xcrun notarytool submit"))
        #expect(r.out.contains("--keychain-profile zembil --wait"))
        #expect(r.out.contains("(dry run, not run) xcrun stapler staple"))
        #expect(!r.out.contains("--account"))
        // The owner's steps, in order, with the tap's one name; the tap commit adds the cask (a first release has none).
        #expect(r.out.contains("add Casks/zembil.rb"))
        #expect(!r.out.contains("commit -am"))
        let gh = try #require(r.out.range(of: "gh release create v0.3"))
        let site = try #require(r.out.range(of: "https://zembil.halil.works/appcast.xml", range: gh.upperBound ..< r.out.endIndex))
        let tap = try #require(r.out.range(of: "brew install --cask haliloncen/tap/zembil", range: site.upperBound ..< r.out.endIndex))
        #expect(tap.lowerBound > site.lowerBound)
        #expect(r.out.contains("github.com/haliloncen/homebrew-tap"))
        #expect(r.out.contains("--repo haliloncen/zembil"))

        // The appcast: 0.3 on top of 0.2, its archive on GitHub, the signature of the archive that was made.
        let items = try feedItems(out.appendingPathComponent("appcast.xml"))
        #expect(items.map(\.version) == ["0.3", "0.2"])
        #expect(items.map(\.build) == ["202612181430", "202612010000"])
        let top = items[0]
        #expect(top.url == "https://github.com/haliloncen/zembil/releases/download/v0.3/Zembil-0.3.zip")
        let archive = try Data(contentsOf: out.appendingPathComponent("Zembil-0.3.zip"))
        #expect(top.length == archive.count)
        #expect(key.key.publicKey.isValidSignature(try #require(Data(base64Encoded: top.signature)), for: archive))
        // The notes are HTML, and what was HTML in the Markdown is text.
        #expect(top.notes.contains("<strong>updates itself</strong>"))
        #expect(top.notes.contains("<a href=\"https://zembil.halil.works\">Website</a>"))
        #expect(!top.notes.contains("<script>"))
        #expect(top.notes.contains("&lt;script&gt;"))
        let doc = try XMLDocument(contentsOf: out.appendingPathComponent("appcast.xml"))
        let link = try doc.nodes(forXPath: "/rss/channel/item[1]/*[local-name()='fullReleaseNotesLink']").first?.stringValue
        #expect(link == "https://github.com/haliloncen/zembil/releases/tag/v0.3")

        // The minimum macOS is the package's.
        #expect(top.minimumSystem == "26.0")

        // The cask: filled in, the DMG's checksum, updates itself, the appcast for livecheck.
        let cask = try String(contentsOf: out.appendingPathComponent("zembil.rb"), encoding: .utf8)
        // The template's notes stay out of it, and no line is longer than brew style allows.
        #expect(cask.hasPrefix("cask \"zembil\" do\n"))
        #expect(!cask.contains("(template)"))
        #expect(cask.split(separator: "\n").allSatisfy { $0.count <= 118 })
        let dmg = try Data(contentsOf: out.appendingPathComponent("Zembil-0.3.dmg"))
        let sha = SHA256.hash(data: dmg).map { String(format: "%02x", $0) }.joined()
        #expect(cask.contains("version \"0.3\""))
        #expect(cask.contains("sha256 \"\(sha)\""))
        #expect(cask.contains("url \"https://github.com/haliloncen/zembil/releases/download/v#{version}/Zembil-#{version}.dmg\""))
        for line in ["auto_updates true", "depends_on arch: :arm64\n", "depends_on macos: :tahoe\n", "app \"Zembil.app\"", "zap trash:",
                     "url \"https://zembil.halil.works/appcast.xml\"", "strategy :sparkle", "~/Library/Preferences/works.halil.zembil.tests.release.plist",
                     "\"~/Library/Logs/Zembil\"", "~/Library/Saved Application State/works.halil.zembil.tests.release.savedState"] {
            #expect(cask.contains(line), "\(line)")
        }
        #expect(cask.range(of: "@[A-Z_0-9]+@", options: .regularExpression) == nil)

        // The DMG is a compressed image, signed (ad hoc in a dry run).
        let sig = try run(["codesign", "--verify", out.appendingPathComponent("Zembil-0.3.dmg").path])
        #expect(sig.status == 0, "\(sig.err)")

        // Again: a dry run's folder is replaced.
        let again = try run([script("release.sh"), "0.3", "--dry-run", "--app", app.path, "--notes", notes.path, "--ed-key-file", key.file.path,
                             "--out", out.path])
        #expect(again.status == 0, "\(again.err)")
        #expect(try feedItems(out.appendingPathComponent("appcast.xml")).map(\.version) == ["0.3"])
    }

    /// Without a test key a dry run signs nothing: the keychain's key is only named in a printed command.
    @Test func withoutATestKeyNothingIsSigned() throws {
        let dir = try scratchFolder("release-nokey")
        defer { try? FileManager.default.removeItem(at: dir) }
        let out = dir.appendingPathComponent("out")
        let r = try run([script("release.sh"), "0.3", "--dry-run", "--app", try releaseApp(in: dir).path, "--notes", try notes(in: dir).path,
                         "--out", out.path], environment: ["TAP": "someone/apps"])
        #expect(r.status == 0, "\(r.err)")
        #expect(r.out.contains("(dry run, not run) "))
        #expect(r.out.contains("sign_update --account zembil -p"))
        #expect(!FileManager.default.fileExists(atPath: out.appendingPathComponent("appcast.xml").path))
        // The tap is one variable.
        #expect(r.out.contains("brew install --cask someone/apps/zembil"))
        #expect(r.out.contains("github.com/someone/homebrew-apps"))
    }

    /// The appcast's minimumSystemVersion and the cask's depends_on come from the package's LSMinimumSystemVersion; an app
    /// signed for the key it carries is verified against it.
    @Test func theMinimumAndTheKeyComeFromThePackage() throws {
        let dir = try scratchFolder("release-min")
        defer { try? FileManager.default.removeItem(at: dir) }
        let key = try ThrowawayKey(in: dir)
        let app = try releaseApp(in: dir, extra: ["LSMinimumSystemVersion": "15.0", "SUPublicEDKey": key.publicKey])
        let out = dir.appendingPathComponent("out")
        let r = try run([script("release.sh"), "0.3", "--dry-run", "--app", app.path, "--notes", try notes(in: dir).path,
                         "--ed-key-file", key.file.path, "--out", out.path])
        #expect(r.status == 0, "\(r.out)\n\(r.err)")
        #expect(r.out.contains("signed and verified against the app's SUPublicEDKey"))
        #expect(try feedItems(out.appendingPathComponent("appcast.xml")).map(\.minimumSystem) == ["15.0"])
        let cask = try String(contentsOf: out.appendingPathComponent("zembil.rb"), encoding: .utf8)
        #expect(cask.contains("depends_on macos: :sequoia\n"))

        // A macOS Homebrew has no name for is refused before anything is made.
        let old = try releaseApp(in: dir.appendingPathComponent("old"), extra: ["LSMinimumSystemVersion": "10.15"])
        let refused = try run([script("release.sh"), "0.3", "--dry-run", "--app", old.path, "--notes", try notes(in: dir).path,
                               "--out", dir.appendingPathComponent("out2").path])
        #expect(refused.status != 0)
        #expect(refused.err.contains("no Homebrew name for macOS 10.15"))
    }

    /// sign-app.sh: Sparkle's pieces inside out, then the app, each with the identity asked for and the hardened runtime.
    @Test func signAppSignsEveryPieceAgain() throws {
        let dir = try scratchFolder("sign-app")
        defer { try? FileManager.default.removeItem(at: dir) }
        let app = try releaseApp(in: dir)
        let r = try run([script("sign-app.sh"), app.path, "-"])
        #expect(r.status == 0, "\(r.err)")
        for piece in sparklePieces(of: app) + [app] {
            let signed = try signing(of: piece)
            #expect(signed.flags.contains("runtime"), "\(piece.lastPathComponent): \(signed.flags)")
            #expect(signed.authority == nil)
        }
        // Zembil carries what a terminal needs under the hardened runtime (bundle/Zembil.entitlements): commands run in it
        // are asked about in its name, so without these macOS refuses Apple Events, the microphone and the camera
        // without asking. Sparkle's pieces carry none.
        let own = try entitlements(of: app)
        #expect(Set(own.keys) == ["com.apple.security.automation.apple-events", "com.apple.security.device.audio-input",
                                  "com.apple.security.device.camera"], "\(own)")
        #expect(own.values.allSatisfy { ($0 as? Bool) == true })
        for piece in sparklePieces(of: app) { #expect(try entitlements(of: piece).isEmpty, "\(piece.lastPathComponent)") }
        // Info.plist says why, for each of them (macOS shows the text when it asks).
        let info = try #require(NSDictionary(contentsOf: packageFolder.appendingPathComponent("bundle/Info.plist")) as? [String: Any])
        for key in ["NSAppleEventsUsageDescription", "NSMicrophoneUsageDescription", "NSCameraUsageDescription"] {
            #expect((info[key] as? String)?.isEmpty == false, "\(key)")
        }
        // Without Sparkle there is nothing Zembil could update itself with: refused.
        let bare = try fakeApp(in: dir.appendingPathComponent("bare"), build: "1", version: "0.3", channel: "release")
        let refused = try run([script("sign-app.sh"), bare.path, "-"])
        #expect(refused.status != 0)
        #expect(refused.err.contains("no Sparkle.framework"))
    }

    @Test func aBuildOfAnotherVersionOrChannelIsRefused() throws {
        let dir = try scratchFolder("release-wrong")
        defer { try? FileManager.default.removeItem(at: dir) }
        let notes = try notes(in: dir)
        let wrongVersion = try run([script("release.sh"), "0.3", "--dry-run", "--app", try releaseApp(in: dir, version: "0.2").path,
                                    "--notes", notes.path, "--out", dir.appendingPathComponent("a").path])
        #expect(wrongVersion.status != 0)
        #expect(wrongVersion.err.contains("not 0.3"))
        let dev = try fakeApp(in: dir.appendingPathComponent("dev"), build: "202612181430", version: "0.3", channel: "development")
        let wrongChannel = try run([script("release.sh"), "0.3", "--dry-run", "--app", dev.path, "--notes", notes.path,
                                    "--out", dir.appendingPathComponent("b").path])
        #expect(wrongChannel.status != 0)
        #expect(wrongChannel.err.contains("not a release-channel build"))
        let noNotes = try run([script("release.sh"), "9.9", "--dry-run", "--out", dir.appendingPathComponent("c").path])
        #expect(noNotes.status != 0)
        #expect(noNotes.err.contains("no release notes"))
        // A build that still has the development identifier of the builds before 1.0.0.
        let earlierID = try releaseApp(in: dir.appendingPathComponent("earlier-id"), extra: ["CFBundleIdentifier": "works.halil.terminal.preview"])
        let wrongID = try run([script("release.sh"), "0.3", "--dry-run", "--app", earlierID.path, "--notes", notes.path,
                               "--out", dir.appendingPathComponent("d").path])
        #expect(wrongID.status != 0)
        #expect(wrongID.err.contains("bundle identifier is works.halil.terminal.preview"))
    }

    /// The appcast's shape as Sparkle reads it: RSS 2.0 with Sparkle's namespace, newest first, at most --keep items, the
    /// same build replaced, the dropped archives named.
    @Test func theAppcastShape() throws {
        let dir = try scratchFolder("appcast")
        defer { try? FileManager.default.removeItem(at: dir) }
        let feed = dir.appendingPathComponent("appcast.xml")
        let signature = String(repeating: "B", count: 86) + "=="
        func add(_ build: String, keep: Int = 3) throws -> String {
            let r = try run(["python3", script("appcast.py"), "add", feed.path, "--version", "0.2", "--build", build, "--url", "Zembil-\(build).zip",
                             "--length", "5", "--signature", signature, "--keep", "\(keep)"])
            #expect(r.status == 0, "\(r.err)")
            return r.out
        }
        for build in ["3", "1", "2"] { _ = try add(build) }
        #expect(try feedItems(feed).map(\.build) == ["3", "2", "1"])
        #expect(try add("4") == "removed Zembil-1.zip\n")
        #expect(try feedItems(feed).map(\.build) == ["4", "3", "2"])
        #expect(try add("3") == "")
        #expect(try feedItems(feed).map(\.build) == ["4", "3", "2"])

        let doc = try XMLDocument(contentsOf: feed)
        let root = try #require(doc.rootElement())
        #expect(root.name == "rss")
        #expect(root.attribute(forName: "version")?.stringValue == "2.0")
        #expect(root.namespace(forPrefix: "sparkle")?.stringValue == "http://www.andymatuschak.org/xml-namespaces/sparkle")
        let enclosure = try #require(try doc.nodes(forXPath: "/rss/channel/item[1]/enclosure").first as? XMLElement)
        #expect(enclosure.attribute(forName: "type")?.stringValue == "application/octet-stream")
        #expect(try doc.nodes(forXPath: "/rss/channel/item[1]/pubDate").count == 1)

        // Not a signature, not a number: refused.
        let bad = try run(["python3", script("appcast.py"), "add", feed.path, "--version", "0.2", "--build", "5", "--url", "x.zip", "--length", "5",
                           "--signature", "not-a-signature"])
        #expect(bad.status != 0)
        let badBuild = try run(["python3", script("appcast.py"), "add", feed.path, "--version", "0.2", "--build", "1.2", "--url", "x.zip",
                                "--length", "5", "--signature", signature])
        #expect(badBuild.status != 0)
    }
}
