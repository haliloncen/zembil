import Foundation

/// Reads a few fields out of one JSON object without building the rest. Large values (message text, tool results) are
/// stepped over byte by byte and never turned into strings, so nothing of them can leave the reader.
struct JSONSkim {
    private let bytes: UnsafeBufferPointer<UInt8>
    private(set) var at: Int

    init(_ bytes: UnsafeBufferPointer<UInt8>) {
        self.bytes = bytes
        at = 0
    }

    enum Value: Equatable {
        case string(String)
        case number(Double)
        case bool(Bool)
        case null
        /// An object or array that was skipped.
        case skipped
    }

    private static let quote = UInt8(ascii: "\""), backslash = UInt8(ascii: "\\")
    private static let open = UInt8(ascii: "{"), close = UInt8(ascii: "}"), openList = UInt8(ascii: "["), closeList = UInt8(ascii: "]")
    private static let comma = UInt8(ascii: ","), colon = UInt8(ascii: ":")

    var isAtEnd: Bool { at >= bytes.count }

    private mutating func skipSpace() {
        while at < bytes.count {
            switch bytes[at] {
            case 0x20, 0x09, 0x0A, 0x0D: at += 1
            default: return
            }
        }
    }

    /// Walks the members of the object that starts here. `member` reads or skips the value; it must consume it.
    /// Returns false on damaged input.
    @discardableResult
    mutating func object(_ member: (inout JSONSkim, _ key: Key) -> Bool) -> Bool {
        skipSpace()
        guard at < bytes.count, bytes[at] == Self.open else { return false }
        at += 1
        skipSpace()
        if at < bytes.count, bytes[at] == Self.close { at += 1; return true }
        while true {
            skipSpace()
            guard let key = rawString() else { return false }
            skipSpace()
            guard at < bytes.count, bytes[at] == Self.colon else { return false }
            at += 1
            skipSpace()
            guard member(&self, key) else { return false }
            skipSpace()
            guard at < bytes.count else { return false }
            if bytes[at] == Self.comma { at += 1; continue }
            if bytes[at] == Self.close { at += 1; return true }
            return false
        }
    }

    /// A key as raw bytes; compared without decoding.
    struct Key {
        let base: UnsafeBufferPointer<UInt8>
        let range: Range<Int>

        func `is`(_ name: StaticString) -> Bool {
            guard range.count == name.utf8CodeUnitCount else { return false }
            let p = name.utf8Start
            for i in 0 ..< range.count where base[range.lowerBound + i] != p[i] { return false }
            return true
        }
    }

    /// The raw bytes between the quotes; escapes are left as they are.
    private mutating func rawString() -> Key? {
        guard at < bytes.count, bytes[at] == Self.quote else { return nil }
        let start = at + 1
        var i = start
        while i < bytes.count {
            let b = bytes[i]
            if b == Self.backslash { i += 2; continue }
            if b == Self.quote {
                at = i + 1
                return Key(base: bytes, range: start ..< i)
            }
            i += 1
        }
        return nil
    }

    /// Reads a string value, decoded. Longer ones are refused (and skipped): no field we want is long.
    mutating func string(limit: Int = 4096) -> String? {
        skipSpace()
        guard let raw = rawString() else { _ = skip(); return nil }
        guard raw.range.count <= limit else { return nil }
        var hasEscape = false
        for i in raw.range where bytes[i] == Self.backslash { hasEscape = true; break }
        let slice = UnsafeBufferPointer(rebasing: bytes[raw.range])
        if !hasEscape { return String(decoding: slice, as: UTF8.self) }
        return Self.unescape(slice)
    }

    private static func unescape(_ s: UnsafeBufferPointer<UInt8>) -> String? {
        var out: [UInt8] = []
        out.reserveCapacity(s.count)
        var i = 0
        func hex(_ at: Int) -> UInt32? {
            guard at + 4 <= s.count else { return nil }
            var v: UInt32 = 0
            for k in 0 ..< 4 {
                let c = s[at + k]
                let d: UInt32
                switch c {
                case 0x30 ... 0x39: d = UInt32(c - 0x30)
                case 0x41 ... 0x46: d = UInt32(c - 0x41 + 10)
                case 0x61 ... 0x66: d = UInt32(c - 0x61 + 10)
                default: return nil
                }
                v = v << 4 | d
            }
            return v
        }
        while i < s.count {
            let b = s[i]
            guard b == backslash else { out.append(b); i += 1; continue }
            guard i + 1 < s.count else { return nil }
            let e = s[i + 1]
            i += 2
            switch e {
            case UInt8(ascii: "n"): out.append(0x0A)
            case UInt8(ascii: "t"): out.append(0x09)
            case UInt8(ascii: "r"): out.append(0x0D)
            case UInt8(ascii: "b"): out.append(0x08)
            case UInt8(ascii: "f"): out.append(0x0C)
            case UInt8(ascii: "u"):
                guard var code = hex(i) else { return nil }
                i += 4
                if (0xD800 ..< 0xDC00).contains(code), i + 6 <= s.count, s[i] == backslash, s[i + 1] == UInt8(ascii: "u"), let low = hex(i + 2), (0xDC00 ..< 0xE000).contains(low) {
                    code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                    i += 6
                }
                // The replacement character. l10n-scan: off
                let scalar = Unicode.Scalar(code) ?? "\u{FFFD}"
                // l10n-scan: on
                out.append(contentsOf: Array(String(Character(scalar)).utf8))
            default: out.append(e) // \" \\ \/
            }
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// Reads a number. Anything else is skipped and gives nil.
    mutating func number() -> Double? {
        skipSpace()
        guard at < bytes.count else { return nil }
        switch bytes[at] {
        case Self.quote, Self.open, Self.openList, UInt8(ascii: "t"), UInt8(ascii: "f"), UInt8(ascii: "n"):
            skip()
            return nil
        default: break
        }
        let start = at
        scan: while at < bytes.count {
            switch bytes[at] {
            case 0x30 ... 0x39, UInt8(ascii: "-"), UInt8(ascii: "+"), UInt8(ascii: "."), UInt8(ascii: "e"), UInt8(ascii: "E"): at += 1
            default: break scan
            }
        }
        return at > start ? Self.parse(UnsafeBufferPointer(rebasing: bytes[start ..< at])) : nil
    }

    /// Integers without going through a string; other forms through strtod.
    private static func parse(_ s: UnsafeBufferPointer<UInt8>) -> Double? {
        var value: Int64 = 0, negative = false, i = 0
        if s.first == UInt8(ascii: "-") { negative = true; i = 1 }
        var plain = i < s.count
        while i < s.count {
            let c = s[i]
            guard c >= 0x30, c <= 0x39, value < Int64.max / 10 else { plain = false; break }
            value = value * 10 + Int64(c - 0x30)
            i += 1
        }
        if plain { return Double(negative ? -value : value) }
        return Double(String(decoding: s, as: UTF8.self))
    }

    mutating func int() -> Int64? { number().flatMap { $0.isFinite && abs($0) < 9e18 ? Int64($0) : nil } }

    mutating func bool() -> Bool? {
        switch skip() {
        case let .bool(b): b
        default: nil
        }
    }

    /// Steps over any value.
    @discardableResult
    mutating func skip() -> Value? {
        skipSpace()
        guard at < bytes.count else { return nil }
        switch bytes[at] {
        case Self.quote:
            guard rawString() != nil else { at = bytes.count; return nil }
            return .skipped
        case Self.open, Self.openList:
            var depth = 0
            while at < bytes.count {
                let b = bytes[at]
                if b == Self.quote {
                    guard rawString() != nil else { at = bytes.count; return nil }
                    continue
                }
                if b == Self.open || b == Self.openList { depth += 1 } else if b == Self.close || b == Self.closeList {
                    depth -= 1
                    if depth == 0 { at += 1; return .skipped }
                }
                at += 1
            }
            return nil
        case UInt8(ascii: "t"): return literal("true") ? .bool(true) : nil
        case UInt8(ascii: "f"): return literal("false") ? .bool(false) : nil
        case UInt8(ascii: "n"): return literal("null") ? .null : nil
        default: return number().map(Value.number)
        }
    }

    private mutating func literal(_ word: StaticString) -> Bool {
        let n = word.utf8CodeUnitCount
        guard at + n <= bytes.count else { at = bytes.count; return false }
        for i in 0 ..< n where bytes[at + i] != word.utf8Start[i] { return false }
        at += n
        return true
    }
}

/// Finds a short byte pattern in a buffer (memmem).
enum Bytes {
    static func contains(_ haystack: UnsafeBufferPointer<UInt8>, _ needle: StaticString) -> Bool {
        guard let base = haystack.baseAddress, haystack.count >= needle.utf8CodeUnitCount else { return false }
        return memmem(base, haystack.count, needle.utf8Start, needle.utf8CodeUnitCount) != nil
    }
}

/// ISO 8601 timestamps as the tools write them ("2026-12-17T22:05:01.123Z", with or without fraction or offset),
/// without a formatter: they are parsed for every message.
public enum Timestamp {
    public static func parse(_ s: String) -> Double? {
        var s = s
        return s.withUTF8 { Self.parse(bytes: $0) }
    }

    static func parse(bytes b: UnsafeBufferPointer<UInt8>) -> Double? {
        func digits(_ at: Int, _ n: Int) -> Int? {
            guard at + n <= b.count else { return nil }
            var v = 0
            for i in at ..< at + n {
                let c = b[i]
                guard c >= 0x30, c <= 0x39 else { return nil }
                v = v * 10 + Int(c - 0x30)
            }
            return v
        }
        guard let year = digits(0, 4), let month = digits(5, 2), let day = digits(8, 2), (1 ... 12).contains(month), (1 ... 31).contains(day) else { return nil }
        var seconds = Double(daysFromCivil(year, month, day)) * 86400
        guard b.count >= 19, let h = digits(11, 2), let m = digits(14, 2), let sec = digits(17, 2) else { return b.count == 10 ? seconds : nil }
        seconds += Double(h * 3600 + m * 60 + sec)
        var i = 19
        if i < b.count, b[i] == UInt8(ascii: ".") {
            i += 1
            var scale = 0.1
            while i < b.count, b[i] >= 0x30, b[i] <= 0x39 {
                seconds += Double(b[i] - 0x30) * scale
                scale /= 10
                i += 1
            }
        }
        if i < b.count, b[i] == UInt8(ascii: "+") || b[i] == UInt8(ascii: "-") {
            let sign: Double = b[i] == UInt8(ascii: "+") ? 1 : -1
            if let oh = digits(i + 1, 2) {
                let om = digits(i + 4, 2) ?? digits(i + 3, 2) ?? 0
                seconds -= sign * Double(oh * 3600 + om * 60)
            }
        }
        return seconds
    }

    /// Days since 1970-01-01 (Howard Hinnant's algorithm).
    static func daysFromCivil(_ y: Int, _ m: Int, _ d: Int) -> Int {
        let y = m <= 2 ? y - 1 : y
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }
}
