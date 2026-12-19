// One child process on a pseudo-terminal we own. All I/O runs on one serial queue.

import CPty
import Darwin
import Foundation

public struct PTYSize: Sendable, Equatable {
    public var columns: UInt16
    public var rows: UInt16
    public var widthPixels: UInt16
    public var heightPixels: UInt16

    public init(columns: UInt16, rows: UInt16, widthPixels: UInt16 = 0, heightPixels: UInt16 = 0) {
        self.columns = columns
        self.rows = rows
        self.widthPixels = widthPixels
        self.heightPixels = heightPixels
    }
}

public struct PTYSpawnError: Error, CustomStringConvertible {
    public let errno: Int32
    // For the log: the system call and its error. l10n-scan: off
    public var description: String { "forkpty/exec failed: \(String(cString: strerror(errno)))" }
    // l10n-scan: on
}

public final class PTYProcess: @unchecked Sendable {
    public let pid: pid_t
    public let masterFD: Int32
    public let queue: DispatchQueue
    public let startTime = ContinuousClock.now

    /// Output chunks, called on `queue`. The buffer is valid only during the call.
    public var onOutput: (@Sendable (UnsafeRawBufferPointer) -> Void)?
    /// Called once on `queue` after the remaining output was delivered.
    /// `status` is the raw waitpid status; use `PTYProcess.exitCode(from:)`.
    public var onExit: (@Sendable (_ status: Int32, _ runtime: Duration) -> Void)?

    private var readSource: (any DispatchSourceRead)?
    private var writeSource: (any DispatchSourceWrite)?
    private var processSource: (any DispatchSourceProcess)?
    private var pendingWrite: [UInt8] = []
    private var writeSourceActive = false
    private var readSuspended = false
    private var outputClosed = false
    private var exited = false
    private var buffer = [UInt8](repeating: 0, count: 1 << 16)

    private init(pid: pid_t, masterFD: Int32, queue: DispatchQueue) {
        self.pid = pid
        self.masterFD = masterFD
        self.queue = queue
    }

    /// Spawns `launch` on a new PTY. Call `start()` after setting the callbacks.
    public static func spawn(_ launch: ShellLaunch, size: PTYSize, label: String = "pty") throws -> PTYProcess {
        var cArgs: [UnsafeMutablePointer<CChar>?] = launch.arguments.map { strdup($0) } + [nil]
        var cEnv: [UnsafeMutablePointer<CChar>?] = launch.environment
            .sorted { $0.key < $1.key }
            .map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer {
            cArgs.forEach { free($0) }
            cEnv.forEach { free($0) }
        }
        var master: Int32 = -1
        let pid = launch.executable.withCString { path in
            launch.workingDirectory.withCString { cwd in
                mt_forkpty_exec(&master, path, &cArgs, &cEnv, cwd, size.columns, size.rows, size.widthPixels, size.heightPixels)
            }
        }
        guard pid > 0 else { throw PTYSpawnError(errno: errno) }
        let flags = fcntl(master, F_GETFL)
        _ = fcntl(master, F_SETFL, flags | O_NONBLOCK)
        // A queue label. l10n-scan: off
        return PTYProcess(pid: pid, masterFD: master, queue: DispatchQueue(label: "works.halil.terminal.\(label).\(pid)", qos: .userInitiated))
        // l10n-scan: on
    }

    public func start() {
        queue.async { [self] in
            let read = DispatchSource.makeReadSource(fileDescriptor: masterFD, queue: queue)
            read.setEventHandler { [weak self] in self?.drainOutput() }
            watchCancellation(of: read)
            readSource = read
            read.resume()

            let process = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: queue)
            process.setEventHandler { [weak self] in self?.handleProcessExit() }
            processSource = process
            process.resume()
        }
    }

    /// Thread-safe. Bytes are written in order; partial writes are retried when writable.
    public func write(_ bytes: [UInt8]) {
        guard !bytes.isEmpty else { return }
        queue.async { [self] in writeOnQueue(bytes) }
    }

    public func write(_ data: Data) { write([UInt8](data)) }

    /// Must be called on `queue` (used by the output path to answer queries in order).
    public func writeOnQueue(_ bytes: [UInt8]) {
        dispatchPrecondition(condition: .onQueue(queue))
        guard !outputClosed else { return } // the master fd is closed or about to be
        pendingWrite += bytes
        flushWrites()
    }

    public func resize(_ size: PTYSize) {
        queue.async { [self] in
            guard !wantsClose else { return }
            _ = mt_pty_set_size(masterFD, size.columns, size.rows, size.widthPixels, size.heightPixels)
        }
    }

    /// Backpressure: stop reading while the consumer is behind.
    public func setReadingSuspended(_ suspended: Bool) {
        queue.async { [self] in
            guard let readSource, suspended != readSuspended, !outputClosed else { return }
            readSuspended = suspended
            if suspended { readSource.suspend() } else { readSource.resume() }
        }
    }

    /// Ends the session like closing a terminal window does: the master side is closed, and the kernel then
    /// sends SIGHUP to the session leader and the foreground job. Signalling the pid alone is not enough,
    /// because login(1) runs as root and the shell has its own process group.
    public func hangUp() {
        queue.async { [self] in
            if !exited { // once reaped, the pid may belong to another process
                kill(-pid, SIGHUP)
                kill(pid, SIGHUP)
            }
            closeOutput()
            wantsClose = true
            closeMasterIfUnused()
        }
    }

    public static func exitCode(from status: Int32) -> Int32 {
        if status & 0x7F == 0 { return (status >> 8) & 0xFF } // WIFEXITED
        return 128 + (status & 0x7F) // signal
    }

    // MARK: - Queue side

    private func drainOutput(untilEmpty: Bool = false) {
        while !outputClosed {
            let count = buffer.withUnsafeMutableBytes { Darwin.read(masterFD, $0.baseAddress, $0.count) }
            if count > 0 {
                buffer.withUnsafeBytes { onOutput?(UnsafeRawBufferPointer(rebasing: $0[0 ..< count])) }
                if count < buffer.count, !untilEmpty { return } // likely drained; the source fires again if not
            } else if count == 0 || (errno != EAGAIN && errno != EINTR) {
                closeOutput() // EOF or EIO: every slave descriptor is closed
            } else if errno == EAGAIN {
                return
            }
        }
    }

    private func closeOutput() {
        guard !outputClosed else { return }
        outputClosed = true
        if readSuspended { readSource?.resume() } // a suspended source must not be released
        readSource?.cancel()
        readSource = nil
        if let writeSource, !writeSourceActive { writeSource.resume() }
        writeSource?.cancel()
        writeSource = nil
        writeSourceActive = false
        finishIfDone()
    }

    private var exitStatus: Int32?
    private var wantsClose = false
    private var masterClosed = false
    private var activeSources = 0

    /// A descriptor must stay open until the sources that watch it have finished cancelling.
    private func watchCancellation(of source: any DispatchSourceProtocol) {
        activeSources += 1
        source.setCancelHandler { [self] in
            activeSources -= 1
            closeMasterIfUnused()
        }
    }

    private func closeMasterIfUnused() {
        guard wantsClose, activeSources == 0, !masterClosed else { return }
        masterClosed = true
        close(masterFD)
    }

    private func handleProcessExit() {
        var status: Int32 = 0
        let result = waitpid(pid, &status, WNOHANG)
        guard result == pid else { return }
        exited = true
        exitStatus = status
        processSource?.cancel()
        processSource = nil
        // Deliver what is still buffered in the PTY before reporting the exit.
        if !outputClosed {
            if readSuspended {
                readSuspended = false
                readSource?.resume()
            }
            drainOutput(untilEmpty: true)
        }
        // Background jobs may keep the slave open; report the exit anyway.
        closeOutput()
        finishIfDone()
    }

    private var reportedExit = false

    private func finishIfDone() {
        guard exited, outputClosed, !reportedExit, let status = exitStatus else { return }
        reportedExit = true
        wantsClose = true
        closeMasterIfUnused()
        onExit?(status, ContinuousClock.now - startTime)
        // The callbacks hold the session, and the session holds us.
        onOutput = nil
        onExit = nil
    }

    private func flushWrites() {
        while !pendingWrite.isEmpty {
            let written = pendingWrite.withUnsafeBytes { Darwin.write(masterFD, $0.baseAddress, $0.count) }
            if written > 0 {
                pendingWrite.removeFirst(written)
            } else if written < 0, errno == EINTR {
                continue
            } else if written < 0, errno == EAGAIN {
                armWriteSource()
                return
            } else {
                pendingWrite.removeAll() // EIO etc.: the other side is gone
                return
            }
        }
        if writeSourceActive {
            writeSourceActive = false
            writeSource?.suspend()
        }
    }

    private func armWriteSource() {
        if writeSource == nil {
            let source = DispatchSource.makeWriteSource(fileDescriptor: masterFD, queue: queue)
            source.setEventHandler { [weak self] in self?.flushWrites() }
            watchCancellation(of: source)
            writeSource = source
            writeSourceActive = true
            source.resume()
        } else if !writeSourceActive {
            writeSourceActive = true
            writeSource?.resume()
        }
    }
}
