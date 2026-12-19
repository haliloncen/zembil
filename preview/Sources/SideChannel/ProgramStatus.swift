// OSC 7501, the Program Status Protocol, revision 0.4 (2026-10-10).
// Spec: https://www.superlogical.com/rex/docs/build/program-status
// Written from the spec text; parsing, limits and lifetimes follow its MUST rules.

import Foundation

public struct ProgramStatusReport: Sendable, Equatable {
    public enum State: String, Sendable, CaseIterable {
        case idle, working, done, blocked, error, clear
    }

    public enum Kind: String, Sendable, CaseIterable {
        case permission, question, auth
    }

    public var state: State
    /// `nil` addresses the root record.
    public var id: String?
    /// Only with `blocked`.
    public var kind: Kind?
    /// 0...100, only with `working` or `blocked`; `nil` means indeterminate.
    public var progress: Int?
    public var app: String?
    /// Decoded, checked for controls, bidi formatting removed.
    public var title: String?
    /// Decoded, checked for controls, bidi formatting removed.
    public var message: String?

    public init(
        state: State,
        id: String? = nil,
        kind: Kind? = nil,
        progress: Int? = nil,
        app: String? = nil,
        title: String? = nil,
        message: String? = nil
    ) {
        self.state = state
        self.id = id
        self.kind = kind
        self.progress = progress
        self.app = app
        self.title = title
        self.message = message
    }
}

/// Why a report was discarded whole (nothing from it is applied).
public enum ProgramStatusRejection: String, Sendable, Equatable, Error {
    case sequenceTooLong
    case keyTooLong
    case missingState
    case unknownState
    case invalidID
    case idTooLong
    case appTooLong
    case titleTooLong
    case messageTooLong
    case invalidBase64
    case invalidUTF8
    case controlCharacter
}

public enum ProgramStatus {
    public static let oscCode = 7501
    /// Whole sequence, OSC through ST.
    public static let maxSequenceBytes = 4096
    static let maxKeyBytes = 16
    static let maxMessageEncoded = 2732
    static let maxMessageDecoded = 2048
    static let maxTitleEncoded = 256
    static let maxTitleDecoded = 192
    static let maxAppBytes = 32
    static let maxIDBytes = 128
    static let maxIDSegmentBytes = 32
    static let maxIDDepth = 8

    /// The feature-detection reply. `minimal` sends only `?`; the full form lists the
    /// states and kinds we accept (rev 0.4 allows both; omitted lists mean the same values).
    public static func queryReply(terminator: OSCTerminator, minimal: Bool = false) -> [UInt8] {
        // Escape sequence text, read by programs. l10n-scan: off
        let body = minimal
            ? "7501;?"
            : "7501;?:states=idle,working,done,blocked,error:kinds=permission,question,auth"
        // l10n-scan: on
        return [0x1B, 0x5D] + Array(body.utf8) + terminator.bytes
    }

    /// Parses the part after `7501;`. `sequenceLength` is the whole sequence in bytes
    /// (ESC ] through the terminator) for the 4096-byte limit.
    public static func parse(
        payload: ArraySlice<UInt8>,
        sequenceLength: Int
    ) -> Result<ProgramStatusReport, ProgramStatusRejection> {
        guard sequenceLength <= maxSequenceBytes else { return .failure(.sequenceTooLong) }

        // pairs := pair (":" pair)* ; pair := key "=" value. Last value wins.
        var values: [String: ArraySlice<UInt8>] = [:]
        for rawPair in payload.split(separator: 0x3A, omittingEmptySubsequences: false) {
            guard let equals = rawPair.firstIndex(of: 0x3D) else { continue } // no "=": skipped
            let key = trimSpaces(rawPair[rawPair.startIndex ..< equals])
            let value = trimSpaces(rawPair[rawPair.index(after: equals)...])
            guard !key.isEmpty, key.allSatisfy(isKeyByte) else { continue } // malformed: skipped
            guard key.count <= maxKeyBytes else { return .failure(.keyTooLong) }
            guard value.allSatisfy(isValueByte) else { continue } // byte outside value set: skipped
            values[String(decoding: key, as: UTF8.self)] = value
        }

        // Check every pair before building anything.
        guard let stateBytes = values["state"] else { return .failure(.missingState) }
        guard let state = ProgramStatusReport.State(rawValue: String(decoding: stateBytes, as: UTF8.self)) else {
            return .failure(.unknownState)
        }

        var id: String?
        if let raw = values["id"] {
            guard raw.count <= maxIDBytes else { return .failure(.idTooLong) }
            let segments = raw.split(separator: 0x2F, omittingEmptySubsequences: false)
            guard segments.count <= maxIDDepth else { return .failure(.idTooLong) }
            for segment in segments {
                guard segment.count <= maxIDSegmentBytes else { return .failure(.idTooLong) }
                guard !segment.isEmpty, segment.allSatisfy(isIDByte) else { return .failure(.invalidID) }
            }
            id = String(decoding: raw, as: UTF8.self)
        }

        var kind: ProgramStatusReport.Kind?
        if state == .blocked, let raw = values["kind"] {
            kind = ProgramStatusReport.Kind(rawValue: String(decoding: raw, as: UTF8.self)) // unknown: absent
        }

        var progress: Int?
        if state == .working || state == .blocked, let raw = values["progress"],
           !raw.isEmpty, raw.count <= 3, raw.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }),
           let number = Int(String(decoding: raw, as: UTF8.self)), (0 ... 100).contains(number)
        {
            progress = number
        }

        var app: String?
        if let raw = values["app"] {
            guard raw.count <= maxAppBytes else { return .failure(.appTooLong) }
            if !raw.isEmpty, raw.allSatisfy(isIDByte) { app = String(decoding: raw, as: UTF8.self) }
        }

        var title: String?
        if let raw = values["title"] {
            guard raw.count <= maxTitleEncoded else { return .failure(.titleTooLong) }
            switch decodeText(raw, maxDecoded: maxTitleDecoded, tooLong: .titleTooLong) {
            case let .success(text): title = text
            case let .failure(reason): return .failure(reason)
            }
        }

        var message: String?
        if let raw = values["msg"] {
            guard raw.count <= maxMessageEncoded else { return .failure(.messageTooLong) }
            switch decodeText(raw, maxDecoded: maxMessageDecoded, tooLong: .messageTooLong) {
            case let .success(text): message = text
            case let .failure(reason): return .failure(reason)
            }
        }

        return .success(ProgramStatusReport(
            state: state, id: id, kind: kind, progress: progress, app: app, title: title, message: message
        ))
    }

    // MARK: - Helpers

    private static func trimSpaces(_ bytes: ArraySlice<UInt8>) -> ArraySlice<UInt8> {
        var slice = bytes
        while let first = slice.first, first == 0x20 || first == 0x09 { slice = slice.dropFirst() }
        while let last = slice.last, last == 0x20 || last == 0x09 { slice = slice.dropLast() }
        return slice
    }

    /// key := [a-z]+
    private static func isKeyByte(_ byte: UInt8) -> Bool { byte >= 0x61 && byte <= 0x7A }

    /// value := [A-Za-z0-9_.,+/=-]*
    private static func isValueByte(_ byte: UInt8) -> Bool {
        isAlphanumeric(byte) || [0x5F, 0x2E, 0x2C, 0x2B, 0x2F, 0x3D, 0x2D].contains(byte)
    }

    /// segment and app := [A-Za-z0-9_.+-]
    private static func isIDByte(_ byte: UInt8) -> Bool {
        isAlphanumeric(byte) || byte == 0x5F || byte == 0x2E || byte == 0x2B || byte == 0x2D
    }

    private static func isAlphanumeric(_ byte: UInt8) -> Bool {
        (byte >= 0x30 && byte <= 0x39) || (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
    }

    /// Standard base64 with optional padding, UTF-8, no control characters.
    private static func decodeText(
        _ encoded: ArraySlice<UInt8>,
        maxDecoded: Int,
        tooLong: ProgramStatusRejection
    ) -> Result<String, ProgramStatusRejection> {
        var text = String(decoding: encoded, as: UTF8.self)
        switch text.utf8.count % 4 {
        case 0: break
        case 2: text += "=="
        case 3: text += "="
        default: return .failure(.invalidBase64)
        }
        guard let data = Data(base64Encoded: text) else { return .failure(.invalidBase64) }
        guard data.count <= maxDecoded else { return .failure(tooLong) }
        guard let decoded = String(data: data, encoding: .utf8) else { return .failure(.invalidUTF8) }
        guard !decoded.unicodeScalars.contains(where: SideChannelText.isControl) else {
            return .failure(.controlCharacter)
        }
        // Accepted; disarm direction overrides before anyone shows it.
        return .success(SideChannelText.sanitize(decoded))
    }
}

/// The per-terminal record set with the spec's lifetimes. One per tab.
public struct ProgramStatusStore: Sendable {
    public struct Record: Sendable, Equatable {
        public var report: ProgramStatusReport
        public var updated: UInt64
    }

    public static let capacity = 256
    public private(set) var records: [String: Record] = [:] // "" is the root record
    /// Set by the first valid report; a terminal should stop mapping OSC 9;4 to the root then.
    public private(set) var hasReceivedReport = false
    private var clock: UInt64 = 0

    public init() {}

    public var root: ProgramStatusReport? { records[""]?.report }

    /// Applies a valid report: `clear` removes the record and its children (all with no id);
    /// anything else replaces its record whole. Evicts the least recently updated record at capacity.
    public mutating func apply(_ report: ProgramStatusReport) {
        hasReceivedReport = true
        let key = report.id ?? ""
        if report.state == .clear {
            if report.id == nil {
                records.removeAll()
            } else {
                records = records.filter { $0.key != key && !$0.key.hasPrefix(key + "/") }
            }
            return
        }
        clock += 1
        if records[key] == nil, records.count >= Self.capacity,
           let oldest = records.min(by: { $0.value.updated < $1.value.updated })?.key
        {
            records.removeValue(forKey: oldest)
        }
        records[key] = Record(report: report, updated: clock)
    }

    /// OSC 133 A: drop working and blocked (idle kept; the spec makes dropping it optional).
    public mutating func promptStarted() { dropTransient() }

    /// The attached process exited: same rule as a new prompt.
    public mutating func processExited() { dropTransient() }

    /// RIS.
    public mutating func fullReset() {
        records.removeAll()
        hasReceivedReport = false
    }

    /// `app` with inheritance from the nearest ancestor that has one.
    public func effectiveApp(for id: String?) -> String? {
        var key = id ?? ""
        while true {
            if let app = records[key]?.report.app { return app }
            if key.isEmpty { return nil }
            if let slash = key.lastIndex(of: "/") { key = String(key[..<slash]) } else { key = "" }
        }
    }

    private mutating func dropTransient() {
        records = records.filter { $0.value.report.state != .working && $0.value.report.state != .blocked }
    }
}
