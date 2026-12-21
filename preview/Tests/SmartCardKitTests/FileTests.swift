import Foundation
import SmartKit
import Testing
@testable import SmartCardKit

/// A folder of our own for one test; removed afterwards.
final class Scratch {
    let url: URL
    init() {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("smartcard-tests-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
    deinit { try? FileManager.default.removeItem(at: url) }

    @discardableResult
    func put(_ name: String, _ text: String) -> URL { put(name, Data(text.utf8)) }

    @discardableResult
    func put(_ name: String, _ data: Data) -> URL {
        let u = url.appendingPathComponent(name)
        try? FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: u)
        return u
    }

    /// As editors and Claude Code write: a new file beside it, renamed over it.
    func replace(_ u: URL, with text: String) { replace(u, with: Data(text.utf8)) }

    func replace(_ u: URL, with data: Data) {
        let t = u.deletingLastPathComponent().appendingPathComponent(".tmp-\(UUID().uuidString)")
        try? data.write(to: t)
        _ = rename(t.path, u.path)
    }

    func age(_ u: URL, seconds: TimeInterval) {
        try? FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-seconds)], ofItemAtPath: u.path)
    }
}

@Suite("Smart card: text files")
struct TextFileTests {
    @Test func readsUTF8AndKeepsTheNewline() throws {
        let s = Scratch()
        let u = s.put("a.txt", "bir\r\niki\r\n")
        let (file, data) = try TextFile.read(u)
        #expect(file.text == "bir\r\niki\r\n")
        #expect(file.encoding == .utf8)
        #expect(file.newline == .crlf)
        #expect(data == Data("bir\r\niki\r\n".utf8))
    }

    @Test func keepsTheByteOrderMark() throws {
        let s = Scratch()
        let u = s.put("bom.txt", Data([0xEF, 0xBB, 0xBF]) + Data("ılık".utf8))
        let (file, _) = try TextFile.read(u)
        #expect(file.encoding == .utf8BOM)
        #expect(file.text == "ılık")
        #expect(file.encoded("ılık") == Data([0xEF, 0xBB, 0xBF]) + Data("ılık".utf8))
    }

    @Test func readsUTF16() throws {
        let s = Scratch()
        let u = s.put("w.txt", Data([0xFF, 0xFE]) + "şeker".data(using: .utf16LittleEndian)!)
        let (file, _) = try TextFile.read(u)
        #expect(file.encoding == .utf16LE)
        #expect(file.text == "şeker")
    }

    @Test func refusesBinaryAndTooLarge() {
        let s = Scratch()
        let bin = s.put("b.bin", Data([0x00, 0x01, 0x02, 0x00, 0xFF]))
        #expect(throws: TextFile.Problem.binary) { try TextFile.read(bin) }
        let big = s.put("big.txt", String(repeating: "a", count: 2000))
        #expect(throws: TextFile.Problem.self) { try TextFile.read(big, limit: 1000) }
        #expect(throws: TextFile.Problem.missing) { try TextFile.read(s.url.appendingPathComponent("yok.txt")) }
    }
}

@Suite("Smart card: safe save")
struct SafeSaveTests {
    @Test func savesWhenTheDiskIsAsRead() {
        let s = Scratch()
        let u = s.put("a.ts", "eski\n")
        #expect(SafeSave.write(Data("yeni\n".utf8), to: u, expecting: Data("eski\n".utf8)) == .saved)
        #expect(FileManager.default.contents(atPath: u.path) == Data("yeni\n".utf8))
        let leftovers = (try? FileManager.default.contentsOfDirectory(atPath: s.url.path))?.filter { $0.hasPrefix(".zembil-") } ?? []
        #expect(leftovers.isEmpty)
    }

    @Test func refusesToOverwriteNewerBytes() {
        let s = Scratch()
        let u = s.put("a.ts", "eski\n")
        s.replace(u, with: "Claude yazdı\n")
        let outcome = SafeSave.write(Data("benim\n".utf8), to: u, expecting: Data("eski\n".utf8))
        #expect(outcome == .changedOnDisk(Data("Claude yazdı\n".utf8)))
        #expect(FileManager.default.contents(atPath: u.path) == Data("Claude yazdı\n".utf8))
    }

    @Test func goneWhenDeleted() {
        let s = Scratch()
        let u = s.put("a.ts", "x")
        try? FileManager.default.removeItem(at: u)
        #expect(SafeSave.write(Data("y".utf8), to: u, expecting: Data("x".utf8)) == .gone)
    }

    @Test func keepsRightsAndWritesThroughALink() throws {
        let s = Scratch()
        let u = s.put("run.sh", "echo 1\n")
        chmod(u.path, 0o755)
        let link = s.url.appendingPathComponent("link.sh")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: u)
        #expect(SafeSave.write(Data("echo 2\n".utf8), to: link, expecting: Data("echo 1\n".utf8)) == .saved)
        let attributes = try FileManager.default.attributesOfItem(atPath: u.path)
        #expect((attributes[.posixPermissions] as? Int) == 0o755)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: link.path) == u.path)
        #expect(FileManager.default.contents(atPath: u.path) == Data("echo 2\n".utf8))
    }
}

@Suite("Smart card: big files")
struct BigTextTests {
    func numbered(_ n: Int) -> String { (1 ... n).map { "satır \($0)" }.joined(separator: "\n") + "\n" }

    @Test func showsTheLastLines() throws {
        let s = Scratch()
        let u = s.put("big.log", numbered(12000))
        let part = try BigText.read(u, around: nil, lines: 5000)
        #expect(part.part == .tail)
        #expect(part.firstLine == 7001)
        let lines = part.text.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines.first == "satır 7001")
        #expect(lines.contains("satır 12000"))
        #expect(!lines.contains("satır 7000"))
    }

    @Test func showsTheLinesAroundTheMention() throws {
        let s = Scratch()
        let u = s.put("big.log", numbered(12000))
        let part = try BigText.read(u, around: 6000, lines: 1000)
        #expect(part.part == .around(6000))
        let lines = part.text.split(separator: "\n", omittingEmptySubsequences: false)
        #expect(lines[6000 - part.firstLine] == "satır 6000")
        #expect(part.firstLine <= 5600 && part.firstLine >= 5400)
    }

    @Test func aLineNearTheStartStartsAtOne() throws {
        let s = Scratch()
        let u = s.put("big.log", numbered(3000))
        let part = try BigText.read(u, around: 3, lines: 1000)
        #expect(part.firstLine == 1)
        #expect(part.text.hasPrefix("satır 1\n"))
    }

    @Test func longLinesStayWithinTheCap() throws {
        let s = Scratch()
        let line = String(repeating: "x", count: 4000)
        let u = s.put("wide.log", (0 ..< 3000).map { _ in line }.joined(separator: "\n"))
        let part = try BigText.read(u, around: nil, lines: 5000)
        #expect(part.text.utf8.count <= BigText.maxBytes)
        #expect(part.firstLine > 1)
    }
}

@Suite("Smart card: what a path is")
struct FileFactsTests {
    @Test func kinds() throws {
        let s = Scratch()
        #expect(FileFacts.look(s.put("a.ts", "export const a = 1\n")).kind == .code)
        #expect(FileFacts.look(s.put("README.md", "# Başlık\n")).kind == .markdown)
        #expect(FileFacts.look(s.put("f.csv", "a,b\n1,2\n")).kind == .table)
        #expect(FileFacts.look(s.put("Makefile", "all:\n\techo\n")).kind == .code)
        #expect(FileFacts.look(s.url).kind == .folder)
        #expect(FileFacts.look(s.url.appendingPathComponent("yok.ts")).kind == .missing)
        #expect(FileFacts.look(URL(string: "https://example.com/a")!).kind == .web)
        // An MPEG transport stream shares .ts with TypeScript: its bytes tell.
        let stream = Data((0 ..< 188 * 8).map { $0 % 188 == 0 ? 0x47 : ($0 % 7 == 0 ? 0 : 0x10) })
        #expect(FileFacts.look(s.put("video.ts", stream)).kind != .code)
        try FileManager.default.createDirectory(at: s.url.appendingPathComponent("Uyg.app/Contents"), withIntermediateDirectories: true)
        #expect(FileFacts.look(s.url.appendingPathComponent("Uyg.app")).kind == .package)
    }

    @Test func overTheEditLimitIsBigText() throws {
        let s = Scratch()
        let u = s.url.appendingPathComponent("huge.log")
        FileManager.default.createFile(atPath: u.path, contents: nil)
        let h = try FileHandle(forWritingTo: u)
        let chunk = Data(String(repeating: "2026-12-18 INFO istek\n", count: 50000).utf8)
        while (try h.offset()) <= UInt64(TextFile.editLimit) { h.write(chunk) }
        try h.close()
        #expect(FileFacts.look(u).kind == .bigText)
    }

    @Test func recentMeansTenMinutes() {
        let s = Scratch()
        let fresh = s.put("new.ts", "1")
        let old = s.put("old.ts", "1")
        s.age(old, seconds: 3600)
        #expect(FileFacts.look(fresh).isRecent)
        #expect(!FileFacts.look(old).isRecent)
    }

    @Test func folderListsNewestFirstWithoutHiddenFiles() {
        let s = Scratch()
        let a = s.put("d/a.sql", "1"), b = s.put("d/b.sql", "22")
        s.put("d/.gizli", "x")
        s.age(a, seconds: 100)
        s.age(b, seconds: 10)
        let listed = FolderEntry.list(s.url.appendingPathComponent("d"), limit: 12)
        #expect(listed?.entries.map(\.name) == ["b.sql", "a.sql"])
        #expect(listed?.total == 2)
    }
}

@Suite("Smart card: the ⌘Y list")
struct ListItemTests {
    @Test func groupsInAnswerOrderAndDropsRepeats() {
        let s = Scratch()
        let changed = s.put("p/src/a.ts", "1"), other = s.put("p/README.md", "x"), other2 = s.put("p/test/b.ts", "2")
        s.age(other, seconds: 7200)
        s.age(other2, seconds: 7200)
        let web = URL(string: "https://vitest.dev/guide")!
        let items = ListItem.make([
            SmartTarget(url: other), SmartTarget(url: web), SmartTarget(url: changed, line: 4),
            SmartTarget(url: other2), SmartTarget(url: changed, line: 9), SmartTarget(url: web),
        ])
        #expect(items.map(\.name) == ["a.ts", "README.md", "b.ts", "vitest.dev"])
        #expect(items.map(\.section) == [.recent, .other, .other, .links])
        #expect(items[0].lineText == "4")
        // Rows name their folder from the project's folder.
        #expect(items[0].detail == "src")
        #expect(items[1].detail == "")
        #expect(items[2].detail == "test")
        #expect(items[3].detail == "/guide")
    }

    @Test func commonFolder() {
        #expect(ListItem.commonFolder(["/Users/h/p/src", "/Users/h/p/test"]) == "/Users/h/p")
        #expect(ListItem.commonFolder(["/Users/h/p/src"]) == nil)
        #expect(ListItem.commonFolder(["/Users/h/p", "/tmp/x"]) == nil)
    }
}

@Suite("Smart card: tables")
struct TableTests {
    @Test func quotesSeparatorsAndNumbers() {
        let t = Table.parse("kod,ad,fiyat\nK-1,\"Isı, Işık\",12.40\nK-2,\"\"\"ISI\"\"\",18\n", separator: ",")
        #expect(t.rows == [["kod", "ad", "fiyat"], ["K-1", "Isı, Işık", "12.40"], ["K-2", "\"ISI\"", "18"]])
        #expect(t.total == 3)
        #expect(t.numeric == [false, false, true])
    }

    @Test func crlfAndATrailingLine() {
        let t = Table.parse("a;b\r\n1;2\r\n", separator: ";")
        #expect(t.rows == [["a", "b"], ["1", "2"]])
    }
}
