import Darwin
import Foundation

/// The bytes of a text file and how they were written, so that a save changes only what the user changed.
public struct TextFile: Equatable, Sendable {
    public enum Encoding: String, Sendable { case utf8, utf8BOM, utf16LE, utf16BE, windows1254 }
    public enum Newline: String, Sendable { case lf = "\n", crlf = "\r\n", cr = "\r" }
    public enum Problem: Error, Equatable, Sendable { case missing, folder, notRegular, binary, tooLarge(Int), noPermission, other(Int32) }

    /// Above this a file is shown read-only in part (`BigText`), never edited.
    public static let editLimit = 12 << 20

    /// The text as it is on disk: line ends are not converted, so untouched lines go back byte for byte.
    public var text: String
    public var encoding: Encoding
    /// What a new line gets. `isMixed`: the file has more than one kind, old lines keep theirs.
    public var newline: Newline
    public var isMixed: Bool

    public static func read(_ url: URL, limit: Int = editLimit) throws(Problem) -> (file: TextFile, data: Data) {
        var info = stat()
        guard stat(url.path, &info) == 0 else { throw errno == ENOENT || errno == ENOTDIR ? .missing : errno == EACCES || errno == EPERM ? .noPermission : .other(errno) }
        if info.st_mode & S_IFMT == S_IFDIR { throw .folder }
        // A named pipe or a device would block or never end.
        guard info.st_mode & S_IFMT == S_IFREG else { throw .notRegular }
        guard info.st_size <= limit else { throw .tooLarge(Int(info.st_size)) }
        let data: Data
        do { data = try Data(contentsOf: url) } catch {
            let code = (error as NSError).code
            throw code == NSFileReadNoPermissionError ? .noPermission : code == NSFileReadNoSuchFileError ? .missing : .other(Int32(truncatingIfNeeded: code))
        }
        guard let file = TextFile(data: data) else { throw .binary }
        return (file, data)
    }

    public init?(data: Data) {
        if data.starts(with: [0xEF, 0xBB, 0xBF]), let t = String(validatingUTF8Bytes: data.dropFirst(3)) {
            (text, encoding) = (t, .utf8BOM)
        } else if data.starts(with: [0xFF, 0xFE]), data.count % 2 == 0, let t = String(data: data.dropFirst(2), encoding: .utf16LittleEndian) {
            (text, encoding) = (t, .utf16LE)
        } else if data.starts(with: [0xFE, 0xFF]), data.count % 2 == 0, let t = String(data: data.dropFirst(2), encoding: .utf16BigEndian) {
            (text, encoding) = (t, .utf16BE)
        } else if data.prefix(8192).contains(0) {
            return nil
        } else if let t = String(validatingUTF8Bytes: data) {
            (text, encoding) = (t, .utf8)
        } else if let t = String(data: data, encoding: .windowsCP1254), t.data(using: .windowsCP1254) == data {
            // Old Turkish files. Only when it survives the way back.
            (text, encoding) = (t, .windows1254)
        } else { return nil }
        var lf = 0, crlf = 0, cr = 0, last: UInt8 = 0
        for b in text.utf8 {
            if b == 10 { if last == 13 { crlf += 1; cr -= 1 } else { lf += 1 } } else if b == 13 { cr += 1 }
            last = b
        }
        newline = crlf > lf && crlf >= cr ? .crlf : cr > lf ? .cr : .lf
        isMixed = [lf, crlf, cr].count { $0 > 0 } > 1
    }

    /// nil when a character does not exist in the file's encoding (only possible for windows1254).
    public func encoded(_ text: String) -> Data? {
        switch encoding {
        case .utf8: Data(text.utf8)
        case .utf8BOM: Data([0xEF, 0xBB, 0xBF]) + Data(text.utf8)
        case .utf16LE: text.data(using: .utf16LittleEndian).map { Data([0xFF, 0xFE]) + $0 }
        case .utf16BE: text.data(using: .utf16BigEndian).map { Data([0xFE, 0xFF]) + $0 }
        case .windows1254: text.data(using: .windowsCP1254, allowLossyConversion: false)
        }
    }
}

private extension String {
    init?(validatingUTF8Bytes bytes: some Collection<UInt8>) {
        guard let s = String(validating: bytes, as: UTF8.self) else { return nil }
        self = s
    }
}

/// Writes a file so that nobody's newer bytes are lost, even when another program writes it in the same instant.
///
/// 1. if the file is no longer what the editor read, nothing is written: the caller shows "changed on disk";
/// 2. our text goes to a temporary file next to the target, with the target's rights and attributes;
/// 3. the two files are exchanged in one step (`renamex_np` with `RENAME_SWAP`, public, APFS), so what was there before
///    comes back to us under the temporary name;
/// 4. if that is not what the editor had read, somebody wrote between 1 and 3: theirs is exchanged back at once and
///    nothing of ours stays. No lock is shared with other programs, so a gap of a few system calls stays
///    (spike/smart-view measured it: a paced race lost none of the other writer's lines).
public enum SafeSave {
    public enum Outcome: Equatable, Sendable {
        case saved
        /// Nothing of ours is on disk; this is.
        case changedOnDisk(Data)
        case gone
        case failed(Int32)
    }

    public static func write(_ data: Data, to url: URL, expecting base: Data) -> Outcome {
        // A link stays a link: write where it points.
        guard let real = realpath(url.path, nil).map({ p in defer { free(p) }; return String(cString: p) }) else { return errno == ENOENT ? .gone : .failed(errno) }
        guard let current = FileManager.default.contents(atPath: real) else { return errno == ENOENT ? .gone : .failed(errno) }
        guard current == base else { return .changedOnDisk(current) }
        let temporary = (real as NSString).deletingLastPathComponent + "/.zembil-\(UInt32.random(in: 0 ... .max)).tmp"
        let fd = open(temporary, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0o600)
        guard fd >= 0 else { return .failed(errno) }
        defer { unlink(temporary) }
        let source = open(real, O_RDONLY | O_CLOEXEC)
        if source >= 0 {
            // Rights, ACL and extended attributes; not the times.
            fcopyfile(source, fd, nil, copyfile_flags_t(COPYFILE_ACL | COPYFILE_XATTR | COPYFILE_STAT))
            close(source)
        }
        var written = 0
        let ok = data.withUnsafeBytes { p -> Bool in
            guard let start = p.baseAddress else { return true }
            while written < p.count {
                let n = Darwin.write(fd, start + written, p.count - written)
                if n < 0 { if errno == EINTR { continue }; return false }
                written += n
            }
            return true
        }
        futimes(fd, nil)
        guard ok, fsync(fd) == 0 else { let e = errno; close(fd); return .failed(e) }
        close(fd)
        guard renamex_np(temporary, real, UInt32(RENAME_SWAP)) == 0 else {
            // Not APFS (a network share, exFAT): look once more, then an ordinary rename with the small gap it has.
            guard errno == ENOTSUP || errno == EINVAL else { return errno == ENOENT ? .gone : .failed(errno) }
            if let again = FileManager.default.contents(atPath: real), again != base { return .changedOnDisk(again) }
            return rename(temporary, real) == 0 ? .saved : .failed(errno)
        }
        guard let out = FileManager.default.contents(atPath: temporary), out != base else { return .saved }
        // Somebody wrote between our look and our exchange. Theirs goes back at once; a writer that checks before it
        // writes (Claude Code does) then sees a change and reads again. If a third write came in meanwhile, it is newer.
        guard renamex_np(temporary, real, UInt32(RENAME_SWAP)) == 0 else { return .failed(errno) }
        if let third = FileManager.default.contents(atPath: temporary), third != data {
            _ = renamex_np(temporary, real, UInt32(RENAME_SWAP))
            return .changedOnDisk(third)
        }
        return .changedOnDisk(out)
    }
}
