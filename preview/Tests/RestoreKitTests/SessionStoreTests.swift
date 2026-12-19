import Darwin
import Foundation
@testable import RestoreKit
import Testing

/// The session's folder on disk: owner-only, replaced in one step, output shown once.
struct SessionStoreTests {
    final class Folder {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("restore-store-\(UUID().uuidString)", isDirectory: true)
        lazy var store = SessionStore(folder: url.appendingPathComponent("Session", isDirectory: true))
        deinit { try? FileManager.default.removeItem(at: url) }
    }

    static func mode(_ url: URL) -> Int {
        var info = stat()
        return lstat(url.path, &info) == 0 ? Int(info.st_mode & 0o777) : -1
    }

    static let session = SavedSession(layout: SavedLayout(tabs: [SavedTab(name: "one", layout: .shell(SavedShell(folder: "/tmp", output: "pane-0-0.out")))],
                                                          selected: 0), saved: Date(timeIntervalSince1970: 1_800_000_000), atQuit: true)

    @Test func theFolderAndItsFilesAreTheOwnersAlone() throws {
        let f = Folder()
        try f.store.save(Self.session)
        try f.store.writeOutput(Data("hello".utf8), name: "pane-0-0.out")
        #expect(Self.mode(f.store.folder) == 0o700)
        #expect(Self.mode(f.store.sessionFile) == 0o600)
        #expect(Self.mode(f.store.folder.appendingPathComponent("pane-0-0.out")) == 0o600)
        // A folder that was there with wider permissions is narrowed.
        chmod(f.store.folder.path, 0o755)
        try f.store.save(Self.session)
        #expect(Self.mode(f.store.folder) == 0o700)
        // No temporary file stays behind.
        let names = try FileManager.default.contentsOfDirectory(atPath: f.store.folder.path).sorted()
        #expect(names == ["pane-0-0.out", "session.json"])
    }

    @Test func theFolderIsLeftOutOfBackups() throws {
        // A pane's text may hold a key it printed: Time Machine never copies it, though the files wait until the launch.
        let f = Folder()
        try f.store.writeOutput(Data("token".utf8), name: "pane-0-0.out")
        let values = try URL(fileURLWithPath: f.store.folder.path, isDirectory: true).resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }

    @Test func whatIsSavedIsLoaded() throws {
        let f = Folder()
        #expect(f.store.load() == .none)
        try f.store.save(Self.session)
        #expect(f.store.load() == .session(Self.session))
    }

    @Test func aDamagedTooLargeOrNewerFileIsInvalid() throws {
        let f = Folder()
        try f.store.save(Self.session)
        try Data("{ not json".utf8).write(to: f.store.sessionFile)
        #expect(f.store.load() == .invalid)
        try Data(#"{"format":"zembil-session","version":99,"saved":0,"tabs":[]}"#.utf8).write(to: f.store.sessionFile)
        #expect(f.store.load() == .invalid)
        try Data(count: SessionLimits.fileBytes + 1).write(to: f.store.sessionFile)
        #expect(f.store.load() == .invalid)
        try Data(#"{"format":"zembil-session","version":1,"saved":0,"tabs":[]}"#.utf8).write(to: f.store.sessionFile)
        #expect(f.store.load() == .invalid)
        // A folder where the file should be.
        try FileManager.default.removeItem(at: f.store.sessionFile)
        try FileManager.default.createDirectory(at: f.store.sessionFile, withIntermediateDirectories: true)
        #expect(f.store.load() == .invalid)
    }

    @Test func outputIsShownOnceAndBadNamesAreRefused() throws {
        let f = Folder()
        try f.store.writeOutput(Data("text".utf8), name: "pane-0-0.out")
        #expect(f.store.takeOutput("pane-0-0.out") == Data("text".utf8))
        #expect(f.store.takeOutput("pane-0-0.out") == nil)
        #expect(f.store.outputFiles().isEmpty)
        for bad in ["../x.out", "/etc/passwd", ".hidden.out", "session.json", "pane.txt", "", String(repeating: "a", count: 70) + ".out", "pä.out"] {
            #expect(SessionStore.validOutputName(bad) == nil, "\(bad)")
            #expect(throws: (any Error).self) { try f.store.writeOutput(Data("x".utf8), name: bad) }
        }
        #expect(SessionStore.validOutputName(SessionStore.outputName(quit: SessionStore.newQuit(), tab: 29, pane: 15)) != nil)
        #expect(SessionStore.newQuit() != SessionStore.newQuit())
    }

    @Test func aFileTooLargeIsDeletedUnread() throws {
        let f = Folder()
        try f.store.writeOutput(Data(count: SavedOutput.largestFile + 1), name: "pane-1-0.out")
        #expect(f.store.takeOutput("pane-1-0.out") == nil)
        #expect(f.store.outputFiles().isEmpty)
    }

    @Test func aLinkInThePlaceOfAnOutputFileIsNotFollowed() throws {
        let f = Folder()
        try f.store.save(Self.session)
        let outside = f.url.appendingPathComponent("outside.txt")
        try Data("secret".utf8).write(to: outside)
        try FileManager.default.createSymbolicLink(at: f.store.folder.appendingPathComponent("pane-0-0.out"), withDestinationURL: outside)
        #expect(f.store.takeOutput("pane-0-0.out") == nil)
        // The link went; what it pointed at stays as it was.
        #expect(try Data(contentsOf: outside) == Data("secret".utf8))
        #expect(f.store.outputFiles().isEmpty)
    }

    @Test func removeAllLeavesNothingOfOurs() throws {
        let f = Folder()
        try f.store.save(Self.session)
        try f.store.writeOutput(Data("a".utf8), name: "pane-0-0.out")
        try f.store.writeOutput(Data("b".utf8), name: "pane-3-2.out")
        try Data("left".utf8).write(to: f.store.folder.appendingPathComponent(".tmp-1-crashed"))
        f.store.removeAll()
        #expect(try FileManager.default.contentsOfDirectory(atPath: f.store.folder.path).isEmpty)
        #expect(f.store.load() == .none)
    }

    @Test func theStandardPlaceIsBesideTheAppsState() {
        let support = URL(fileURLWithPath: "/Users/x/Library/Application Support", isDirectory: true)
        #expect(SessionStore.standardFolder(applicationSupport: support).path == "/Users/x/Library/Application Support/Zembil/Session")
    }
}
