// A small VT byte scanner that sits between the PTY and the terminal engine.
// It never changes the stream: the caller forwards every byte unchanged and only
// reads the events (and writes the reply bytes back to the PTY).
//
// States follow the DEC/ECMA-48 parser closely enough to know where an OSC starts and
// ends, and where a BEL is a bell rather than a string terminator:
//   ground --ESC--> escape --]--> osc --BEL / ESC \--> dispatch
//                         --P X ^ _--> string (DCS/SOS/PM/APC, ignored until ST)
// CAN and SUB abort a sequence. Any ESC ends an OSC (the DEC parser dispatches on
// exit); `ESC \` is the normal ST. Overlong OSC bodies are not stored past the cap.

public struct SideChannelScanner: Sendable {
    /// OSC body bytes kept at most (ESC ] and the terminator are not counted).
    /// 4096 matches the OSC 7501 whole-sequence limit; nothing we read needs more.
    public static let maxStoredBody = ProgramStatus.maxSequenceBytes

    private enum State: Sendable {
        case ground, escape, osc, oscEscape, string, stringEscape
    }

    private var state: State = .ground
    private var body: [UInt8] = []
    private var bodyLength = 0 // all body bytes seen, stored or not
    /// Answer `OSC 7501 ; ?` with only `?` instead of listing states and kinds.
    public var minimalStatusReply: Bool

    public init(minimalStatusReply: Bool = false) {
        self.minimalStatusReply = minimalStatusReply
        body.reserveCapacity(256)
    }

    /// Scans one chunk. Sequences may be split anywhere across chunks.
    /// `replies` receives bytes that must be written back to the PTY, in order.
    public mutating func scan(
        _ buffer: UnsafeRawBufferPointer,
        events: inout [SideChannelEvent],
        replies: inout [UInt8]
    ) {
        guard let base = buffer.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
        let count = buffer.count
        var index = 0
        while index < count {
            let byte = base[index]
            switch state {
            case .ground:
                // Fast path: only ESC and BEL matter here.
                if byte == 0x1B {
                    state = .escape
                } else if byte == 0x07 {
                    events.append(.bell)
                }
                index += 1

            case .escape:
                index += 1
                switch byte {
                case 0x5D: // ]
                    state = .osc
                    body.removeAll(keepingCapacity: true)
                    bodyLength = 0
                case 0x50, 0x58, 0x5E, 0x5F: // P X ^ _
                    state = .string
                case 0x63: // c = RIS
                    state = .ground
                    events.append(.fullReset)
                case 0x1B:
                    state = .escape
                case 0x07:
                    events.append(.bell) // C0 executes inside an escape sequence
                case 0x18, 0x1A:
                    state = .ground
                default:
                    state = .ground // CSI, charset designations, etc.: the rest is harmless in ground
                }

            case .osc:
                index += 1
                switch byte {
                case 0x07:
                    dispatchOSC(terminator: .bel, terminatorLength: 1, events: &events, replies: &replies)
                    state = .ground
                case 0x1B:
                    state = .oscEscape
                case 0x18, 0x1A:
                    state = .ground // aborted, nothing dispatched
                case 0x00 ..< 0x20:
                    break // other C0 controls are ignored inside the string
                default:
                    bodyLength += 1
                    if body.count < Self.maxStoredBody { body.append(byte) }
                }

            case .oscEscape:
                if byte == 0x5C { // ESC \ = ST
                    index += 1
                    dispatchOSC(terminator: .st, terminatorLength: 2, events: &events, replies: &replies)
                    state = .ground
                } else {
                    // ESC + something else: the OSC ended at the ESC; reprocess this byte as an escape.
                    dispatchOSC(terminator: .st, terminatorLength: 1, events: &events, replies: &replies)
                    state = .escape
                }

            case .string:
                index += 1
                if byte == 0x1B {
                    state = .stringEscape
                } else if byte == 0x18 || byte == 0x1A {
                    state = .ground
                }

            case .stringEscape:
                if byte == 0x5C {
                    index += 1
                    state = .ground
                } else {
                    state = .escape // reprocess
                }
            }
        }
    }

    /// Convenience for tests and small inputs.
    public mutating func scan(_ bytes: [UInt8]) -> (events: [SideChannelEvent], replies: [UInt8]) {
        var events: [SideChannelEvent] = []
        var replies: [UInt8] = []
        bytes.withUnsafeBytes { scan($0, events: &events, replies: &replies) }
        return (events, replies)
    }

    // MARK: - Dispatch

    private mutating func dispatchOSC(
        terminator: OSCTerminator,
        terminatorLength: Int,
        events: inout [SideChannelEvent],
        replies: inout [UInt8]
    ) {
        let overflow = bodyLength > body.count
        // Ps: decimal digits up to ";" or the end.
        var cursor = 0
        var code = 0
        while cursor < body.count, cursor < 7, body[cursor] >= 0x30, body[cursor] <= 0x39 {
            code = code * 10 + Int(body[cursor] - 0x30)
            cursor += 1
        }
        guard cursor > 0 else { return } // not a numbered OSC
        let hasPayload = cursor < body.count && body[cursor] == 0x3B
        guard hasPayload || cursor == body.count else { return } // digits followed by junk
        let payload: ArraySlice<UInt8> = hasPayload ? body[(cursor + 1)...] : body[body.count...]
        let sequenceLength = 2 + bodyLength + terminatorLength

        switch code {
        case ProgramStatus.oscCode:
            if overflow {
                events.append(.programStatusRejected(.sequenceTooLong))
                return
            }
            if payload.count == 1, payload.first == 0x3F { // ?
                events.append(.programStatusQuery(terminator))
                replies += ProgramStatus.queryReply(terminator: terminator, minimal: minimalStatusReply)
                return
            }
            switch ProgramStatus.parse(payload: payload, sequenceLength: sequenceLength) {
            case let .success(report): events.append(.programStatus(report))
            case let .failure(reason): events.append(.programStatusRejected(reason))
            }

        case 133:
            guard !overflow, let first = payload.first else { return }
            let fields = payload.split(separator: 0x3B, omittingEmptySubsequences: false)
            switch first {
            case 0x41: events.append(.semanticPrompt(.promptStart))
            case 0x42: events.append(.semanticPrompt(.inputStart))
            case 0x43:
                // A field name of the shell integration's escape sequence. l10n-scan: off
                let key = Array("cmdline_url=".utf8)
                // l10n-scan: on
                let line = fields.dropFirst().first { $0.starts(with: key) }
                    .map { SideChannelText.sanitize(Self.percentDecode(Substring(decoding: $0.dropFirst(key.count), as: UTF8.self))) }
                events.append(.semanticPrompt(.commandStart(commandLine: line?.isEmpty == true ? nil : line)))
            case 0x44:
                var exitCode: Int?
                if fields.count > 1 {
                    let raw = String(decoding: fields[fields.startIndex + 1], as: UTF8.self)
                    exitCode = Int(raw)
                }
                events.append(.semanticPrompt(.commandEnd(exitCode: exitCode)))
            default:
                events.append(.semanticPrompt(.other(SideChannelText.sanitize(fields.first ?? []))))
            }

        case 7:
            guard !overflow, let location = Self.parseWorkingDirectory(payload) else { return }
            events.append(.workingDirectory(host: location.host, path: location.path))

        case 9:
            guard !overflow else { return }
            if payload.first == 0x34, payload.count == 1 || payload.dropFirst().first == 0x3B {
                // 9;4;state;progress
                let fields = payload.split(separator: 0x3B, omittingEmptySubsequences: false)
                let stateValue = fields.count > 1 ? Int(String(decoding: fields[fields.startIndex + 1], as: UTF8.self)) : 0
                guard let stateValue, let progressState = ProgressState(rawValue: stateValue) else { return }
                var percent: Int?
                if fields.count > 2, let value = Int(String(decoding: fields[fields.startIndex + 2], as: UTF8.self)) {
                    percent = min(100, max(0, value))
                }
                events.append(.progress(progressState, percent: percent))
            } else {
                events.append(.notification(title: nil, body: SideChannelText.sanitize(payload)))
            }

        case 777:
            guard !overflow else { return }
            // 777;notify;title;body (the body may itself contain ";")
            let fields = payload.split(separator: 0x3B, maxSplits: 2, omittingEmptySubsequences: false)
            guard fields.count >= 2, Array(fields[fields.startIndex]) == Array("notify".utf8) else { return }
            let title = SideChannelText.sanitize(fields[fields.startIndex + 1])
            let body = fields.count > 2 ? SideChannelText.sanitize(fields[fields.startIndex + 2]) : ""
            events.append(.notification(title: title.isEmpty ? nil : title, body: body))

        case 0, 2:
            events.append(.title(SideChannelText.sanitize(payload)))

        default:
            break
        }
    }

    /// `file://host/path` (percent-encoded) or a bare absolute path.
    static func parseWorkingDirectory(_ payload: ArraySlice<UInt8>) -> (host: String?, path: String)? {
        let text = String(decoding: payload, as: UTF8.self)
        var host: String?
        var encodedPath: Substring
        if let schemeEnd = text.range(of: "://") {
            let afterScheme = text[schemeEnd.upperBound...]
            if let slash = afterScheme.firstIndex(of: "/") {
                host = String(afterScheme[..<slash])
                encodedPath = afterScheme[slash...]
            } else {
                return nil
            }
        } else if text.hasPrefix("/") {
            encodedPath = Substring(text)
        } else {
            return nil
        }
        let path = SideChannelText.sanitize(percentDecode(encodedPath))
        guard !path.isEmpty else { return nil }
        let cleanHost = host.map(SideChannelText.sanitize)
        return (cleanHost?.isEmpty == true ? nil : cleanHost, path)
    }

    static func percentDecode(_ text: Substring) -> [UInt8] {
        let bytes = Array(text.utf8)
        var out: [UInt8] = []
        out.reserveCapacity(bytes.count)
        var index = 0
        while index < bytes.count {
            if bytes[index] == 0x25, index + 2 < bytes.count,
               let high = hexValue(bytes[index + 1]), let low = hexValue(bytes[index + 2])
            {
                out.append(high << 4 | low)
                index += 3
            } else {
                out.append(bytes[index]) // a stray "%" stays as it is
                index += 1
            }
        }
        return out
    }

    private static func hexValue(_ byte: UInt8) -> UInt8? {
        switch byte {
        case 0x30 ... 0x39: byte - 0x30
        case 0x41 ... 0x46: byte - 0x41 + 10
        case 0x61 ... 0x66: byte - 0x61 + 10
        default: nil
        }
    }
}
