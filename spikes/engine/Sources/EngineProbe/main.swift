// Headless probe for Q2: our PTY + our side-channel scanner, no window, no terminal engine.
//
//   EngineProbe run --dir <cwd> --log <folder> [--minimal-reply] [--no-integration]
//                   [--scrub-prefix P]... [--answer-da]
//       Spawns the login zsh on a 120x40 PTY. Logs to <folder>:
//         events.jsonl  scanner events with timestamps (seconds since start)
//         out.raw       every byte the PTY produced (what a surface would get, unchanged)
//         screen.txt    the same output with escape sequences removed (to read prompts)
//         input.log     every byte we wrote to the PTY (keystrokes and replies), hex + text
//       Takes commands, one per line, from <folder>/ctl.fifo:
//         send <text>   writes <text> with C escapes (\r \n \t \e \xHH \\) as keystrokes
//         quit          hangs up the shell and exits
//   EngineProbe pixel <png> <x> <y>   prints the RGBA of one pixel (image pixel coordinates)

import CoreGraphics
import Foundation
import ImageIO
import PtyKit
import SideChannel

setvbuf(stdout, nil, _IOLBF, 0)
let args = Array(CommandLine.arguments.dropFirst())

func value(after flag: String) -> String? {
    guard let index = args.firstIndex(of: flag), index + 1 < args.count else { return nil }
    return args[index + 1]
}

func values(after flag: String) -> [String] {
    args.indices.filter { args[$0] == flag && $0 + 1 < args.count }.map { args[$0 + 1] }
}

// MARK: - pixel

if args.first == "pixel" {
    guard args.count == 4, let x = Int(args[2]), let y = Int(args[3]),
          let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
        print("usage: EngineProbe pixel <png> <x> <y>")
        exit(64)
    }
    // Redraw into sRGB RGBA8 so the numbers do not depend on the PNG's layout.
    var pixel = [UInt8](repeating: 0, count: 4)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    pixel.withUnsafeMutableBytes { raw in
        let context = CGContext(
            data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.draw(image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
    }
    let embedded = (image.colorSpace?.name as String?) ?? "unknown"
    print("pixel \(x),\(y) of \(image.width)x\(image.height) (\(embedded) -> sRGB): r=\(pixel[0]) g=\(pixel[1]) b=\(pixel[2]) a=\(pixel[3])")
    exit(0)
}

// MARK: - run

guard args.first == "run", let cwd = value(after: "--dir"), let logPath = value(after: "--log") else {
    print("usage: EngineProbe run --dir <cwd> --log <folder> [--minimal-reply] [--no-integration] [--scrub-prefix P]... [--answer-da]")
    exit(64)
}
let logDir = URL(fileURLWithPath: logPath)
try FileManager.default.createDirectory(at: logDir, withIntermediateDirectories: true)

final class Log: @unchecked Sendable {
    let handle: FileHandle
    init(_ url: URL) {
        FileManager.default.createFile(atPath: url.path, contents: nil)
        handle = try! FileHandle(forWritingTo: url)
    }

    func write(_ bytes: [UInt8]) { handle.write(Data(bytes)) }
    func write(_ text: String) { handle.write(Data(text.utf8)) }
}

let eventsLog = Log(logDir.appendingPathComponent("events.jsonl"))
let rawLog = Log(logDir.appendingPathComponent("out.raw"))
let screenLog = Log(logDir.appendingPathComponent("screen.txt"))
let inputLog = Log(logDir.appendingPathComponent("input.log"))
let started = ContinuousClock.now

@Sendable func seconds() -> String {
    let elapsed = ContinuousClock.now - started
    let value = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
    return String(format: "%.3f", value)
}

@Sendable func jsonString(_ text: String) -> String {
    let data = try! JSONSerialization.data(withJSONObject: [text], options: [.withoutEscapingSlashes])
    return String(String(decoding: data, as: UTF8.self).dropFirst().dropLast())
}

@Sendable func describe(_ event: SideChannelEvent) -> String {
    switch event {
    case let .programStatus(report):
        var parts = ["state=\(report.state.rawValue)"]
        if let id = report.id { parts.append("id=\(id)") }
        if let kind = report.kind { parts.append("kind=\(kind.rawValue)") }
        if let progress = report.progress { parts.append("progress=\(progress)") }
        if let app = report.app { parts.append("app=\(app)") }
        if let title = report.title { parts.append("title=\(title)") }
        if let message = report.message { parts.append("msg=\(message)") }
        return "7501 " + parts.joined(separator: " ")
    case let .programStatusQuery(terminator): return "7501 query (\(terminator == .st ? "ST" : "BEL")) -> replied"
    case let .programStatusRejected(reason): return "7501 rejected \(reason.rawValue)"
    case let .semanticPrompt(mark): return "133 \(mark)"
    case let .workingDirectory(host, path): return "7 host=\(host ?? "-") path=\(path)"
    case let .progress(state, percent): return "9;4 \(state) \(percent.map(String.init) ?? "-")"
    case let .notification(title, body): return "notify title=\(title ?? "-") body=\(body)"
    case let .title(title): return "title \(title)"
    case .bell: return "BEL"
    case .fullReset: return "RIS"
    }
}

@Sendable func logEvent(_ text: String) {
    let line = "{\"t\":\(seconds()),\"event\":\(jsonString(text))}\n"
    eventsLog.write(line)
    print("[\(seconds())] \(text)")
}

@Sendable func logInput(_ bytes: [UInt8], why: String) {
    let hex = bytes.map { String(format: "%02x", $0) }.joined(separator: " ")
    let text = String(decoding: bytes, as: UTF8.self).unicodeScalars
        .map { $0.value < 0x20 || $0.value == 0x7F ? "^" + String(UnicodeScalar(($0.value + 0x40) & 0x7F)!) : String($0) }
        .joined()
    inputLog.write("[\(seconds())] \(why): \(hex)  |\(text)|\n")
}

/// Removes escape sequences for a readable transcript (not a terminal emulator).
struct Stripper {
    enum State { case ground, escape, csi, osc, oscEscape, string }
    var state = State.ground
    mutating func strip(_ bytes: UnsafeRawBufferPointer) -> [UInt8] {
        var out: [UInt8] = []
        for byte in bytes {
            switch state {
            case .ground:
                if byte == 0x1B { state = .escape } else if byte == 0x0D { out.append(0x0A) } else if byte >= 0x20 || byte == 0x0A || byte == 0x09 { out.append(byte) }
            case .escape:
                switch byte {
                case 0x5B: state = .csi
                case 0x5D: state = .osc
                case 0x50, 0x58, 0x5E, 0x5F: state = .string
                default: state = .ground
                }
            case .csi:
                if byte >= 0x40, byte <= 0x7E { state = .ground }
            case .osc:
                if byte == 0x07 { state = .ground } else if byte == 0x1B { state = .oscEscape }
            case .oscEscape, .string:
                if byte == 0x1B { state = .oscEscape } else if state == .oscEscape { state = .ground }
            }
        }
        return out
    }
}

/// Spots terminal queries in the output (CSI ... c/n/q/u/p) to log what the program asks for.
struct QueryWatcher {
    var collecting = false
    var sawEscape = false
    var sequence: [UInt8] = []
    mutating func feed(_ bytes: UnsafeRawBufferPointer, found: (String) -> Void) {
        for byte in bytes {
            if collecting {
                sequence.append(byte)
                if byte >= 0x40, byte <= 0x7E {
                    collecting = false
                    let text = String(decoding: sequence, as: UTF8.self)
                    let final = Character(UnicodeScalar(byte))
                    let isQuery = (final == "c") || (final == "n" && (text == "6n" || text == "5n" || text == "?6n"))
                        || (final == "q" && text.hasPrefix(">")) || (final == "u" && text == "?u")
                        || (final == "p" && text.contains("$")) || (final == "t" && text == "14t") || (final == "t" && text == "16t")
                    if isQuery { found("CSI " + text) }
                    sequence.removeAll()
                } else if sequence.count > 32 {
                    collecting = false
                    sequence.removeAll()
                }
            } else if sawEscape {
                sawEscape = false
                if byte == 0x5B { collecting = true } else if byte == 0x1B { sawEscape = true }
            } else if byte == 0x1B {
                sawEscape = true
            }
        }
    }
}

// Environment: our scrubbed environment, plus probe-only extra prefixes (e.g. CLAUDE_, LC_).
var base = ProcessInfo.processInfo.environment
let extraPrefixes = values(after: "--scrub-prefix")
base = base.filter { name, _ in !extraPrefixes.contains(where: { name.hasPrefix($0) }) }
let integration: String? = args.contains("--no-integration") ? nil : try ZshIntegration.install(in: ZshIntegration.defaultDirectory)
let launch = ShellLaunch.loginZsh(workingDirectory: cwd, baseEnvironment: base, integrationDirectory: integration)
logEvent("spawn \(launch.arguments.joined(separator: " ")) cwd=\(launch.workingDirectory)")
logEvent("env TERM=\(launch.environment["TERM"] ?? "-") COLORTERM=\(launch.environment["COLORTERM"] ?? "-") TERM_PROGRAM=\(launch.environment["TERM_PROGRAM"] ?? "-") LANG=\(launch.environment["LANG"] ?? "-") ZDOTDIR=\(launch.environment["ZDOTDIR"] ?? "-") claudeVars=\(launch.environment.keys.filter { $0.hasPrefix("CLAUDE") }.sorted())")

let pty = try PTYProcess.spawn(launch, size: PTYSize(columns: 120, rows: 40, widthPixels: 1200, heightPixels: 800), label: "probe")
let answerDA = args.contains("--answer-da")
final class ProbeState: @unchecked Sendable {
    var scanner: SideChannelScanner
    var stripper = Stripper()
    var watcher = QueryWatcher()
    init(minimal: Bool) { scanner = SideChannelScanner(minimalStatusReply: minimal) }
}

let state = ProbeState(minimal: args.contains("--minimal-reply"))
pty.onOutput = { buffer in
    rawLog.write(Array(buffer))
    screenLog.write(state.stripper.strip(buffer))
    var events: [SideChannelEvent] = []
    var replies: [UInt8] = []
    state.scanner.scan(buffer, events: &events, replies: &replies)
    if !replies.isEmpty {
        logInput(replies, why: "reply")
        pty.writeOnQueue(replies)
    }
    for event in events { logEvent(describe(event)) }
    state.watcher.feed(buffer) { query in
        logEvent("query \(query)")
        if answerDA, query == "CSI c" || query == "CSI 0c" {
            let reply: [UInt8] = Array("\u{1B}[?62;22c".utf8)
            logInput(reply, why: "DA1 reply")
            pty.writeOnQueue(reply)
        }
    }
}
pty.onExit = { status, runtime in
    logEvent("exit status=\(PTYProcess.exitCode(from: status)) runtime=\(runtime)")
    exit(0)
}
pty.start()

// Command FIFO.
let fifoPath = logDir.appendingPathComponent("ctl.fifo").path
unlink(fifoPath)
mkfifo(fifoPath, 0o600)

@Sendable func unescape(_ text: String) -> [UInt8] {
    var out: [UInt8] = []
    let bytes = Array(text.utf8)
    var index = 0
    while index < bytes.count {
        let byte = bytes[index]
        if byte == 0x5C, index + 1 < bytes.count {
            let next = bytes[index + 1]
            index += 2
            switch next {
            case 0x72: out.append(0x0D) // \r
            case 0x6E: out.append(0x0A) // \n
            case 0x74: out.append(0x09) // \t
            case 0x65: out.append(0x1B) // \e
            case 0x5C: out.append(0x5C)
            case 0x78 where index + 1 < bytes.count: // \xHH
                if let value = UInt8(String(decoding: bytes[index ... index + 1], as: UTF8.self), radix: 16) {
                    out.append(value)
                }
                index += 2
            default: out.append(next)
            }
        } else {
            out.append(byte)
            index += 1
        }
    }
    return out
}

Thread.detachNewThread {
    while true {
        guard let handle = FileHandle(forReadingAtPath: fifoPath) else { sleep(1); continue }
        let data = handle.readDataToEndOfFile()
        try? handle.close()
        for line in String(decoding: data, as: UTF8.self).split(separator: "\n") {
            if line == "quit" {
                logEvent("ctl quit")
                pty.hangUp()
                DispatchQueue.global().asyncAfter(deadline: .now() + 3) { exit(0) }
            } else if line.hasPrefix("send ") {
                let bytes = unescape(String(line.dropFirst(5)))
                pty.queue.async {
                    logInput(bytes, why: "keys")
                    pty.writeOnQueue(bytes)
                }
            }
        }
    }
}

dispatchMain()
