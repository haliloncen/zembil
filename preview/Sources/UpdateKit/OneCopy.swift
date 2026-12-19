import Darwin
import Foundation

/// One Zembil per user (owner, 2026-12-18): a relaunch after an update once opened two copies at once, each with its
/// own menu bar icons and global key. The first copy takes an exclusive lock on a file in its support folder and holds
/// it for its whole life; a copy that cannot take it leaves before it shows anything.
///
/// The lock goes with the process: when a copy ends (also by a crash), the system lets go of it, so Sparkle's relaunch
/// finds it free. The file is opened close-on-exec, so the shells Zembil starts never hold it. Agent copies
/// (`--no-hotkey`) do not take it: they run side by side by design, and under their own home.
public enum OneCopy {
    /// The lock file in the user's Zembil support folder (follows `CFFIXED_USER_HOME`, like the rest of the support files).
    public static var defaultLock: URL? {
        // A folder name, not text. l10n-scan: off
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Zembil", isDirectory: true)
            .appendingPathComponent("running.lock")
        // l10n-scan: on
    }

    /// Takes the lock at `url` and returns its descriptor, to keep open for the life of the copy; nil when another copy
    /// holds it. A file that cannot be made at all lets the copy run: two copies are better than none.
    public static func take(at url: URL) -> Take {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let fd = open(url.path, O_RDWR | O_CREAT | O_CLOEXEC, 0o644)
        guard fd >= 0 else { return .noLockFile }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            close(fd)
            return .heldByAnother
        }
        return .taken(fd)
    }

    public enum Take: Equatable, Sendable {
        case taken(Int32)
        case heldByAnother
        case noLockFile

        /// Whether this copy may go on.
        public var runs: Bool { self != .heldByAnother }
    }

    /// Lets go of a lock this process took (tests; the app keeps its lock until it ends).
    public static func release(_ take: Take) {
        if case .taken(let fd) = take { close(fd) }
    }
}
