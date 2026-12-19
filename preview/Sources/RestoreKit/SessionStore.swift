// The session's folder: `session.json` and one output file per pane, all of it the owner's alone (the folder 0700, the
// files 0600) and kept out of backups (Time Machine): a pane's text may hold a token or a key printed in it. The session
// file is replaced in one step (a new file renamed over the old), so a crash leaves the old one or the new one, never half
// of either.

import Darwin
import Foundation

// l10n-scan: off (RestoreKit has no words: file names, escape sequences, a command line, errors for the log)

public final class SessionStore: Sendable {
    public let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    /// `~/Library/Application Support/Zembil/Session`, beside the app's other state.
    public static func standardFolder(applicationSupport: URL) -> URL {
        applicationSupport.appendingPathComponent("Zembil", isDirectory: true).appendingPathComponent("Session", isDirectory: true)
    }

    public var sessionFile: URL { folder.appendingPathComponent("session.json") }

    /// What the folder holds at launch.
    public enum Loaded: Equatable, Sendable {
        case none
        /// Damaged, of a newer version, too large, or with no tab left after the limits.
        case invalid
        case session(SavedSession)
    }

    // MARK: - The session file

    public func load() -> Loaded {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: sessionFile.path) else { return .none }
        guard attributes[.type] as? FileAttributeType == .typeRegular, ((attributes[.size] as? NSNumber)?.intValue ?? 0) <= SessionLimits.fileBytes,
              let data = try? Data(contentsOf: sessionFile),
              let session = try? JSONDecoder().decode(SavedSession.self, from: data), let capped = session.capped()
        else { return .invalid }
        return .session(capped)
    }

    public func save(_ session: SavedSession) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try writeReplacing(try encoder.encode(session), to: sessionFile)
    }

    /// The session file and every output file.
    public func removeAll() {
        try? FileManager.default.removeItem(at: sessionFile)
        removeOutputs()
    }

    // MARK: - Output files

    /// Names this store writes and reads: no path, no dot in front, nothing but letters, digits, "-", "_" and ".".
    public static func validOutputName(_ name: String) -> String? {
        let allowed = name.unicodeScalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || "-_.".unicodeScalars.contains($0)) }
        guard allowed, !name.isEmpty, name.count <= 64, !name.hasPrefix("."), name.hasSuffix(Self.outputSuffix), name != "session.json" else { return nil }
        return name
    }

    public static let outputSuffix = ".out"

    /// The output file of one pane at one quit. `quit` tells the quits apart: a session file left from an earlier quit
    /// never names a later quit's files.
    public static func outputName(quit: String, tab: Int, pane: Int) -> String { "pane-\(quit)-\(tab)-\(pane)\(outputSuffix)" }

    /// A fresh `quit` for `outputName`: eight letters and digits.
    public static func newQuit() -> String { String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8)).lowercased() }

    public func writeOutput(_ data: Data, name: String) throws {
        guard let name = Self.validOutputName(name) else { throw StoreError.badName }
        try writeReplacing(data, to: folder.appendingPathComponent(name))
    }

    /// Reads an output file and deletes it at once, also when it cannot be read: restored output is shown once.
    public func takeOutput(_ name: String) -> Data? {
        guard let name = Self.validOutputName(name) else { return nil }
        let file = folder.appendingPathComponent(name)
        defer { try? FileManager.default.removeItem(at: file) }
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
              attributes[.type] as? FileAttributeType == .typeRegular,
              ((attributes[.size] as? NSNumber)?.intValue ?? .max) <= SavedOutput.largestFile
        else { return nil }
        return try? Data(contentsOf: file)
    }

    /// Every output file in the folder, whoever wrote it.
    public func outputFiles() -> [URL] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { $0.hasSuffix(Self.outputSuffix) || $0.hasPrefix(".tmp-") }.map { folder.appendingPathComponent($0) }
    }

    public func removeOutputs() {
        outputFiles().forEach { try? FileManager.default.removeItem(at: $0) }
    }

    public enum StoreError: Error { case badName, cannotWrite(Int32) }

    /// Time Machine (and any backup that asks) leaves the folder out, with everything in it.
    func keepOutOfBackups() {
        let current = try? URL(fileURLWithPath: folder.path, isDirectory: true).resourceValues(forKeys: [.isExcludedFromBackupKey])
        guard current?.isExcludedFromBackup != true else { return }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = URL(fileURLWithPath: folder.path, isDirectory: true)
        try? url.setResourceValues(values)
    }

    // MARK: - Writing

    /// The folder (0700, made if needed, out of backups) and a file of the owner's alone (0600), written beside its place
    /// and renamed over it.
    private func writeReplacing(_ data: Data, to file: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        chmod(folder.path, 0o700)
        keepOutOfBackups()
        let temporary = folder.appendingPathComponent(".tmp-\(getpid())-\(UUID().uuidString)")
        let descriptor = open(temporary.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { throw StoreError.cannotWrite(errno) }
        var failure: Int32 = 0
        data.withUnsafeBytes { buffer in
            var offset = 0
            while offset < buffer.count {
                let written = Darwin.write(descriptor, buffer.baseAddress! + offset, buffer.count - offset)
                if written < 0 {
                    if errno == EINTR { continue }
                    failure = errno
                    return
                }
                offset += written
            }
        }
        fchmod(descriptor, 0o600)
        close(descriptor)
        guard failure == 0, rename(temporary.path, file.path) == 0 else {
            let code = failure == 0 ? errno : failure
            unlink(temporary.path)
            throw StoreError.cannotWrite(code)
        }
    }
}
