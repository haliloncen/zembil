// What the side-channel scanner reports. Everything here comes from the program
// running in the terminal and is untrusted: strings are already stripped of control
// characters and bidirectional formatting characters.

/// How an OSC sequence ended. Replies use the same terminator as the query.
public enum OSCTerminator: Sendable, Equatable {
    /// `ESC \`
    case st
    /// `BEL` (0x07)
    case bel

    public var bytes: [UInt8] {
        switch self {
        case .st: [0x1B, 0x5C]
        case .bel: [0x07]
        }
    }
}

/// OSC 133 semantic prompt marks (FinalTerm).
public enum SemanticPromptMark: Sendable, Equatable {
    /// `A`: a new prompt starts. Drops working and blocked 7501 records.
    case promptStart
    /// `B`: the prompt ended, user input starts.
    case inputStart
    /// `C[;cmdline_url=<percent-encoded>]`: the command was submitted, its output starts.
    /// `commandLine` is what our zsh integration reports, sanitised; nil when the shell does not say.
    case commandStart(commandLine: String?)
    /// `D[;exit]`: the command finished; `exitCode` is nil when not reported.
    case commandEnd(exitCode: Int?)
    /// Any other mark letter (`L`, `N`, `P`, `I`, ...), kept for diagnostics.
    case other(String)
}

/// OSC 9;4 progress states (ConEmu numbering).
public enum ProgressState: Int, Sendable, Equatable {
    case remove = 0
    case set = 1
    case error = 2
    case indeterminate = 3
    case pause = 4
}

public enum SideChannelEvent: Sendable, Equatable {
    /// A valid OSC 7501 report.
    case programStatus(ProgramStatusReport)
    /// `OSC 7501 ; ?` — the scanner has already produced the reply bytes.
    case programStatusQuery(OSCTerminator)
    /// An OSC 7501 report the spec says to discard whole.
    case programStatusRejected(ProgramStatusRejection)
    /// OSC 133.
    case semanticPrompt(SemanticPromptMark)
    /// OSC 7 (file URL, percent-decoded, control characters stripped).
    case workingDirectory(host: String?, path: String)
    /// OSC 9;4.
    case progress(ProgressState, percent: Int?)
    /// OSC 9 (body only) or OSC 777;notify;title;body.
    case notification(title: String?, body: String)
    /// OSC 0 or OSC 2.
    case title(String)
    /// BEL outside any OSC or DCS/APC/PM/SOS string.
    case bell
    /// RIS (`ESC c`): full reset, removes every 7501 record.
    case fullReset
}

/// Untrusted text cleanup for anything shown outside the terminal grid.
public enum SideChannelText {
    /// True for C0, DEL and C1 controls (U+0000–U+001F, U+007F, U+0080–U+009F).
    public static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value < 0x20 || (scalar.value >= 0x7F && scalar.value <= 0x9F)
    }

    /// True for bidirectional formatting characters (embeddings, overrides, isolates, marks).
    public static func isBidiFormatting(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x061C, 0x200E, 0x200F, 0x202A ... 0x202E, 0x2066 ... 0x2069: true
        default: false
        }
    }

    /// Decodes UTF-8 (invalid sequences become U+FFFD) and drops controls and bidi formatting.
    public static func sanitize<Bytes: Sequence<UInt8>>(_ bytes: Bytes) -> String {
        sanitize(String(decoding: Array(bytes), as: UTF8.self))
    }

    public static func sanitize(_ string: String) -> String {
        var out = String.UnicodeScalarView()
        for scalar in string.unicodeScalars where !isControl(scalar) && !isBidiFormatting(scalar) {
            out.append(scalar)
        }
        return String(out)
    }
}
