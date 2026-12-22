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
        // Once the first copy ends the lock is free: a relaunch gets it.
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

    /// The versions already installed lock this very file: at another path an update and the copy it replaces, or two copies
    /// under different bundle identifiers, would run side by side on the same files. Only the URL is asked for here.
    @Test func everyVersionTakesTheSameLock() throws {
        let lock = try #require(OneCopy.defaultLock)
        #expect(lock.path.hasSuffix("/Library/Application Support/Zembil/running.lock"), "\(lock.path)")
    }

    @Test func aLockFileThatCannotBeMadeLetsTheCopyRun() {
        let blocked = URL(fileURLWithPath: "/dev/null/zembil/running.lock")
        let take = OneCopy.take(at: blocked)
        #expect(take == .noLockFile)
        #expect(take.runs)
    }
}
