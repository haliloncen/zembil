import Darwin
import Foundation
import Testing
import TestWaits
@testable import CompanionKit

/// Copies of companion-demo, signed without a certificate, talk to each other as real programs with made-up accounts. What
/// a developer's signature adds (the certificate, the team) no test can sign for; its requirement is only read here.
@Suite("Asked by another app: real programs", .serialized)
struct CompanionProgramTests {
    static let isZembil = "identifier \"test.zembil\"", isCompanion = "identifier \"test.companion\" and \(ProgramSignature.marked)"

    final class Folder {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zembil-companion-\(UUID().uuidString)", isDirectory: true)
        let name = "works.halil.zembil.test.\(UUID().uuidString)"
        init() throws { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
        deinit { try? FileManager.default.removeItem(at: url) }

        /// A copy of the demo as an app with a signature of its own.
        func program(_ identifier: String, mark: Bool = true, hardened: Bool = true, debuggable: Bool = false, loadsOthers: Bool = false, markedLater: Bool = false) throws -> URL {
            let app = url.appendingPathComponent("\(identifier)-\(UUID().uuidString.prefix(6)).app"), contents = app.appendingPathComponent("Contents")
            let program = contents.appendingPathComponent("MacOS/demo"), list = contents.appendingPathComponent("Info.plist")
            try FileManager.default.createDirectory(at: program.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: Self.demo, to: program)
            var info: [String: Any] = ["CFBundleIdentifier": identifier, "CFBundleExecutable": "demo", "CFBundlePackageType": "APPL"]
            if mark { info[ProgramSignature.mark] = true }
            func write(_ object: [String: Any], to file: URL) throws {
                try PropertyListSerialization.data(fromPropertyList: object, format: .xml, options: 0).write(to: file)
            }
            try write(info, to: list)
            let rights = url.appendingPathComponent("rights.plist")
            try write((debuggable ? ["com.apple.security.get-task-allow": true] : [:])
                .merging(loadsOthers ? ["com.apple.security.cs.disable-library-validation": true] : [:]) { a, _ in a }, to: rights)
            let (code, words) = try run(URL(fileURLWithPath: "/usr/bin/codesign"), ["--force", "--sign", "-", "--entitlements", rights.path]
                + (hardened ? ["--options", "runtime"] : []) + [app.path])
            try #require(code == 0, "\(words)")
            if markedLater {
                info[ProgramSignature.mark] = true
                try write(info, to: list)
            }
            return program
        }

        /// Beside the test bundle in the build folder.
        static var demo: URL { Bundle(for: Folder.self).bundleURL.deletingLastPathComponent().appendingPathComponent("companion-demo") }
    }

    /// A made-up Zembil that runs until it is let go.
    final class Running {
        let process = Process(), input = Pipe(), output = Pipe()
        private(set) var accounts: [String: String] = [:]
        init(_ program: URL, _ folder: Folder, trusts: String) throws {
            process.executableURL = program
            process.arguments = ["zembil", folder.name, trusts]
            process.standardInput = input
            process.standardOutput = output
            try process.run()
            while let line = self.line(), line != "open" {
                let parts = line.split(separator: " ").map(String.init)
                if parts.count == 2 { accounts[parts[0]] = parts[1] }
            }
        }
        func line() -> String? {
            var bytes = Data()
            while let byte = try? output.fileHandleForReading.read(upToCount: 1), !byte.isEmpty {
                if byte[0] == 10 { return String(decoding: bytes, as: UTF8.self) }
                bytes.append(byte)
            }
            return nil
        }
        /// Ends it and gives back what it still had to say.
        func end() -> [String] {
            try? input.fileHandleForWriting.close()
            var lines: [String] = []
            while let line = line() { lines.append(line) }
            process.waitUntilExit()
            return lines
        }
        deinit { if process.isRunning { process.terminate() } }
    }

    @discardableResult
    static func run(_ program: URL, _ arguments: [String]) throws -> (Int32, String) {
        let process = Process(), output = Pipe()
        process.executableURL = program
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let words = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        return (process.terminationStatus, words.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    @Test func aCompanionAsksAndSwitches() throws {
        let folder = try Folder()
        let zembil = try Running(folder.program("test.zembil", mark: false), folder, trusts: Self.isCompanion)
        let companion = try folder.program("test.companion")
        let (work, home) = (try #require(zembil.accounts["work"]), try #require(zembil.accounts["home"]))
        func ask(_ words: String...) throws -> String { try Self.run(companion, [words[0], folder.name, Self.isZembil] + words.dropFirst()).1 }

        #expect(try ask("state") == #"{"active":"\#(work)","busy":false,"canSwitch":true,"protocol":1,"result":"state"}"#)
        let press = UUID().uuidString
        #expect(try ask("switch", home, press) == #"{"active":"\#(home)","protocol":1,"request":"\#(press)","result":"switched"}"#)
        #expect(try ask("switch", home).contains(#""result":"already""#))
        #expect(try ask("switch", work).contains(#""result":"switched""#))
        // The first press again: its answer, and Claude Code stays where the person put it since.
        #expect(try ask("switch", home, press).contains(#""result":"switched""#))
        #expect(try ask("state").contains(#""active":"\#(work)""#))
        #expect(try ask("switch", "nobody").contains(#""result":"noAccount""#))
        #expect(try ask("switch", home, UUID().uuidString, "600").contains(#""result":"expired""#))

        let log = zembil.end().joined(separator: "\n")
        #expect(log.contains("companion: switch → switched"))
        #expect(!log.contains(work) && !log.contains(home) && !log.contains("example.com") && !log.contains("at-"))
        #expect(try ask("state") == "notRunning")
    }

    @Test func nobodyElseIsAnswered() throws {
        let folder = try Folder()
        let zembil = try Running(folder.program("test.zembil", mark: false), folder, trusts: Self.isCompanion)
        let home = try #require(zembil.accounts["home"]), work = try #require(zembil.accounts["work"])
        let strangers = try [folder.program("test.stranger"), folder.program("test.companion", mark: false),
                             folder.program("test.companion", hardened: false), folder.program("test.companion", debuggable: true), folder.program("test.companion", loadsOthers: true)]
        for stranger in strangers {
            #expect(try Self.run(stranger, ["switch", folder.name, Self.isZembil, home]).1 == "refused")
        }
        let companion = try folder.program("test.companion")
        #expect(try Self.run(companion, ["state", folder.name, Self.isZembil]).1.contains(work))
        #expect(!zembil.end().contains { $0.contains("switch") })
    }

    /// The mark put into the Info.plist after signing: the app itself knows that it was changed, and one that asks all the
    /// same is not answered.
    @Test func aMarkPutInLaterDoesNotCount() throws {
        let folder = try Folder()
        let zembil = try Running(folder.program("test.zembil", mark: false), folder, trusts: Self.isCompanion)
        let changed = try folder.program("test.companion", mark: false, markedLater: true)
        #expect(try Self.run(changed, ["state", folder.name, Self.isZembil]).1 == "replaced")
        let asker = Process(), input = Pipe()
        asker.executableURL = changed
        asker.arguments = ["late", folder.name, "stay"]
        asker.standardInput = input
        try asker.run()
        // One after the other: its question was judged when Zembil has said so.
        #expect(zembil.line() == "companion: an unknown program was not answered")
        try input.fileHandleForWriting.close()
        asker.waitUntilExit()
        #expect(asker.terminationStatus == 0)
        #expect(zembil.end() == [])
    }

    /// A stranger asks for a switch and becomes the genuine companion before Zembil looks: Zembil stands still meanwhile.
    @Test func aStrangerThatBecomesTheCompanionIsNotAnswered() throws {
        let folder = try Folder()
        let zembil = try Running(folder.program("test.zembil", mark: false), folder, trusts: Self.isCompanion)
        let companion = try folder.program("test.companion"), stranger = Process(), output = Pipe()
        kill(zembil.process.processIdentifier, SIGSTOP)
        stranger.executableURL = try folder.program("test.stranger", mark: false)
        stranger.arguments = ["late", folder.name, companion.path, "state", folder.name, Self.isZembil]
        stranger.standardOutput = output
        try stranger.run()
        func runs() -> String {
            var path = [CChar](repeating: 0, count: 4096)
            proc_pidpath(stranger.processIdentifier, &path, 4096)
            return path.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
        }
        var limit = Patience()
        while !runs().contains("test.companion"), !limit.isOver() { usleep(5000) }
        #expect(runs().contains("test.companion"))
        kill(zembil.process.processIdentifier, SIGCONT)
        // What it asks as the companion is answered; what it asked before is not.
        #expect(String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).contains(#""result":"state""#))
        stranger.waitUntilExit()
        #expect(zembil.end() == ["companion: an unknown program was not answered", "companion: state → state"])
    }

    /// Updated on disk while it runs: a companion could not check its answers any more, so nothing is switched unseen.
    @Test func aZembilReplacedOnDiskSwitchesNothing() throws {
        let folder = try Folder()
        let program = try folder.program("test.zembil", mark: false), companion = try folder.program("test.companion")
        let zembil = try Running(program, folder, trusts: Self.isCompanion)
        let home = try #require(zembil.accounts["home"])
        func ask(_ words: String...) throws -> String { try Self.run(companion, [words[0], folder.name, Self.isZembil] + words.dropFirst()).1 }
        #expect(try ask("state").contains(#""result":"state""#))
        try FileManager.default.removeItem(at: program.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent())
        #expect(try ask("switch", home) == "noAnswer")
        #expect(try ask("switch", home) == "notRunning")
        #expect(zembil.end() == ["companion: state → state", "companion: Zembil was replaced on disk, closed until it is started again"])
    }

    @Test func anImpostorUnderZembilsNameIsNotBelieved() throws {
        let folder = try Folder()
        let impostor = try Running(folder.program("test.impostor", mark: false), folder, trusts: Self.isCompanion)
        #expect(try Self.run(folder.program("test.companion"), ["state", folder.name, Self.isZembil]).1 == "notZembil")
        _ = impostor.end()
    }

    @Test func theRequirementsOfAReleaseCanBeRead() {
        #expect(ProgramSignature("nonsense") == nil)
        #expect(ProgramSignature(ProgramSignature.companionRule(team: "ABCDE12345")) != nil)
        #expect(ProgramSignature(ProgramSignature.zembilRule(team: "ABCDE12345")) != nil)
        // The tests' own program is no released Zembil: such a build answers nobody.
        #expect(ProgramSignature.companion() == nil)
    }
}
