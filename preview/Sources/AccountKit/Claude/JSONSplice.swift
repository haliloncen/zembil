import Foundation

/// Finds and replaces the value of one top-level key in a JSON object's bytes, leaving every other byte as it was.
/// Claude Code's global config holds much more than the login (projects, settings, history); a switch changes only
/// `oauthAccount`, so it must not re-encode the rest.
public enum JSONSplice {
    public enum Failure: Error, Equatable, Sendable {
        case notAnObject
        case malformed(at: Int)
        case duplicateKey
        case valueNotAnObject
    }

    /// The byte range of the value of `key` at the top level, or nil when the key is absent.
    public static func range(of key: String, in data: Data) throws -> Range<Int>? {
        var scanner = Scanner(bytes: [UInt8](data))
        return try scanner.topLevelRange(of: key)
    }

    /// The value's bytes, or nil when absent.
    public static func value(of key: String, in data: Data) throws -> Data? {
        guard let r = try range(of: key, in: data) else { return nil }
        return data.subdata(in: r)
    }

    /// The JSON with `key` set to `value` (bytes of a JSON object). An absent key is added first in the object.
    public static func replacing(_ key: String, with value: Data, in data: Data) throws -> Data {
        guard (try? JSONSerialization.jsonObject(with: value)) is [String: Any] else { throw Failure.valueNotAnObject }
        var bytes = [UInt8](data)
        var scanner = Scanner(bytes: bytes)
        if let r = try scanner.topLevelRange(of: key) {
            bytes.replaceSubrange(r, with: [UInt8](value))
            return Data(bytes)
        }
        // Absent: insert right after the opening brace.
        guard let open = scanner.openingBrace else { throw Failure.notAnObject }
        let keyBytes = try JSONSerialization.data(withJSONObject: key, options: [.fragmentsAllowed])
        var insert = [UInt8](keyBytes) + Array(": ".utf8) + [UInt8](value)
        if !scanner.isEmptyObject { insert += Array(",".utf8) }
        bytes.insert(contentsOf: insert, at: open + 1)
        return Data(bytes)
    }

    private struct Scanner {
        let bytes: [UInt8]
        var i = 0
        var openingBrace: Int?
        var isEmptyObject = false

        init(bytes: [UInt8]) { self.bytes = bytes }

        mutating func topLevelRange(of key: String) throws -> Range<Int>? {
            i = 0
            skipSpace()
            // A byte order mark is allowed before the object.
            if bytes.count >= i + 3, bytes[i] == 0xEF, bytes[i + 1] == 0xBB, bytes[i + 2] == 0xBF { i += 3; skipSpace() }
            guard i < bytes.count, bytes[i] == UInt8(ascii: "{") else { throw Failure.notAnObject }
            openingBrace = i
            i += 1
            skipSpace()
            if peek == UInt8(ascii: "}") { isEmptyObject = true; return nil }
            var found: Range<Int>?
            while true {
                skipSpace()
                let name = try string()
                skipSpace()
                try expect(UInt8(ascii: ":"))
                skipSpace()
                let start = i
                try skipValue()
                if name == key {
                    if found != nil { throw Failure.duplicateKey }
                    found = start ..< i
                }
                skipSpace()
                guard let c = peek else { throw Failure.malformed(at: i) }
                i += 1
                if c == UInt8(ascii: "}") { break }
                guard c == UInt8(ascii: ",") else { throw Failure.malformed(at: i - 1) }
            }
            return found
        }

        var peek: UInt8? { i < bytes.count ? bytes[i] : nil }

        mutating func skipSpace() {
            while i < bytes.count, [0x20, 0x0A, 0x0D, 0x09].contains(bytes[i]) { i += 1 }
        }

        mutating func expect(_ c: UInt8) throws {
            guard peek == c else { throw Failure.malformed(at: i) }
            i += 1
        }

        /// A string, decoded.
        mutating func string() throws -> String {
            let start = i
            try skipString()
            let raw = Data(bytes[start ..< i])
            guard let s = (try? JSONSerialization.jsonObject(with: raw, options: [.fragmentsAllowed])) as? String else {
                throw Failure.malformed(at: start)
            }
            return s
        }

        mutating func skipString() throws {
            try expect(UInt8(ascii: "\""))
            while i < bytes.count {
                let c = bytes[i]
                if c == UInt8(ascii: "\\") { i += 2; continue }
                i += 1
                if c == UInt8(ascii: "\"") { return }
                if c < 0x20 { throw Failure.malformed(at: i - 1) }
            }
            throw Failure.malformed(at: i)
        }

        mutating func skipValue() throws {
            guard let c = peek else { throw Failure.malformed(at: i) }
            switch c {
            case UInt8(ascii: "\""): try skipString()
            case UInt8(ascii: "{"), UInt8(ascii: "["):
                var depth = 0
                while i < bytes.count {
                    let b = bytes[i]
                    if b == UInt8(ascii: "\"") { try skipString(); continue }
                    if b == UInt8(ascii: "{") || b == UInt8(ascii: "[") { depth += 1 }
                    if b == UInt8(ascii: "}") || b == UInt8(ascii: "]") {
                        depth -= 1
                        if depth == 0 { i += 1; return }
                    }
                    i += 1
                }
                throw Failure.malformed(at: i)
            default:
                // Number, true, false, null.
                let start = i
                while i < bytes.count, !([UInt8(ascii: ","), UInt8(ascii: "}"), UInt8(ascii: "]"), 0x20, 0x0A, 0x0D, 0x09].contains(bytes[i])) { i += 1 }
                guard i > start else { throw Failure.malformed(at: start) }
            }
        }
    }
}
