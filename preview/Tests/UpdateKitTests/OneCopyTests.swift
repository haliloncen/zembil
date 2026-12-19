import Darwin
import Foundation
import Testing
@testable import UpdateKit

/// One Zembil per user: the second copy finds the lock held and leaves (owner, 2026-12-18).
@Suite struct OneCopyTests {
    private func scratch() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("onecopy-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("running.lock")
    }

    @Test func theSecondCopyFindsTheLockHeld() {
        let url = scratch()
        let first = OneCopy.take(at: url)
        #expect(first.runs)
        guard case .taken = first else { Issue.record("the first copy took no lock: \(first)"); return }
        // flock belongs to the open file, so a second open in this process stands for a second copy.
        let second = OneCopy.take(at: url)
        #expect(second == .heldByAnother)
        #expect(!second.runs)
        OneCopy.release(first)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func theLockIsFreeOnceTheFirstCopyEnds() {
        let url = scratch()
        let first = OneCopy.take(at: url)
        OneCopy.release(first)
        let next = OneCopy.take(at: url)
        guard case .taken = next else { Issue.record("a relaunch found the lock held: \(next)"); return }
        OneCopy.release(next)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    @Test func theShellsDoNotInheritTheLock() {
        let url = scratch()
        let first = OneCopy.take(at: url)
        guard case .taken(let fd) = first else { Issue.record("no lock: \(first)"); return }
        #expect(fcntl(fd, F_GETFD) & FD_CLOEXEC != 0)
        OneCopy.release(first)
        try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
    }

    /// The lock is Zembil's, not a bundle identifier's: a copy under the earlier id (`works.halil.terminal.preview`) and one
    /// under `works.halil.zembil` take the same file, so they never run side by side. Only the URL is asked for here.
    @Test func theLockDoesNotDependOnTheBundleIdentifier() throws {
        let lock = try #require(OneCopy.defaultLock)
        let support = try #require(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)
        #expect(lock == support.appendingPathComponent("Zembil", isDirectory: true).appendingPathComponent("running.lock"))
        #expect(!lock.path.contains("works.halil"))
    }

    @Test func aLockFileThatCannotBeMadeLetsTheCopyRun() {
        let blocked = URL(fileURLWithPath: "/dev/null/zembil/running.lock")
        let take = OneCopy.take(at: blocked)
        #expect(take == .noLockFile)
        #expect(take.runs)
    }
}
