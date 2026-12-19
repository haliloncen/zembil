import Foundation

/// The login keychain through `/usr/bin/security`, the way Claude Code itself reads and writes its login. The item's
/// access list trusts that tool, so going through it neither asks the user nor changes who may read the item.
///
/// The value travels hex-encoded on the tool's standard input, not on its command line, so other processes cannot see
/// it in the process list. A command longer than the tool's input line (4096 bytes) goes on the command line instead,
/// hex-encoded: a cut line would store a truncated login.
/// Values must be printable text (the tool prints other data as hex); Claude Code's login is JSON.
public struct SecurityToolKeychain: KeychainStore {
    public static let tool = "/usr/bin/security"
    static let notFound: Int32 = 44
    static let lineLimit = 4096 - 64

    public var timeout: TimeInterval

    public init(timeout: TimeInterval = 5) { self.timeout = timeout }

    public func read(service: String, account: String) throws -> Data? {
        let r = try run(["find-generic-password", "-a", account, "-s", service, "-w"])
        if r.status == Self.notFound { return nil }
        guard r.status == 0 else { throw Self.error(r.status) }
        // The tool ends the value with one newline.
        var out = r.output
        if out.last == 0x0A { out.removeLast() }
        return out
    }

    public func write(_ data: Data, service: String, account: String) throws {
        let hex = data.map { String(format: "%02x", $0) }.joined()
        let line = "add-generic-password -U -a \(Self.quote(account)) -s \(Self.quote(service)) -X \(hex)\n"
        let r: (status: Int32, output: Data)
        if line.utf8.count <= Self.lineLimit {
            r = try run(["-i"], input: Data(line.utf8))
        } else {
            r = try run(["add-generic-password", "-U", "-a", account, "-s", service, "-X", hex])
        }
        guard r.status == 0 else { throw Self.error(r.status) }
    }

    public func delete(service: String, account: String) throws {
        let r = try run(["delete-generic-password", "-a", account, "-s", service])
        guard r.status == 0 || r.status == Self.notFound else { throw Self.error(r.status) }
    }

    /// `security -i` splits its line like a shell: quote, and escape quotes and backslashes.
    static func quote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    static func error(_ status: Int32) -> KeychainError {
        switch status {
        case 36: .interactionNotAllowed // errSecInteractionNotAllowed, as the tool reports a locked keychain
        case 51, 128: .denied
        default: .failed(status)
        }
    }

    private func run(_ arguments: [String], input: Data? = nil) throws -> (status: Int32, output: Data) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: Self.tool)
        process.arguments = arguments
        let out = Pipe(), inPipe = Pipe()
        process.standardOutput = out
        process.standardError = FileHandle.nullDevice
        process.standardInput = input == nil ? FileHandle.nullDevice : inPipe
        do { try process.run() } catch { throw KeychainError.failed(-1) }

        let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)
        if let input {
            inPipe.fileHandleForWriting.write(input)
            try? inPipe.fileHandleForWriting.close()
        }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        killer.cancel()
        if process.terminationReason == .uncaughtSignal { throw KeychainError.timedOut }
        return (process.terminationStatus, data)
    }
}
