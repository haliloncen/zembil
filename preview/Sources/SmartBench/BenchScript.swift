// One scripted set of gestures and keys, sent as synthetic events to the bench's own window. What reached the program
// is written down step by step, so that today's view, the smart view switched off and switched on can be compared.
import AppKit
import CryptoKit
import Foundation
import GhosttyTerminalFixed

public struct BenchStep: Codable, Equatable, Sendable {
    public var name: String
    /// What the view sent to the program, escaped.
    public var bytes: String
    /// What the engine itself would have opened.
    public var engineOpens: [String]
    /// The visible text after the step, hashed; nil where a live program makes it change by itself.
    public var screen: String?
    /// What the smart view did instead (opened, showed, handed over). Empty for today's view.
    public var actions: [String]

    public init(name: String, bytes: String, engineOpens: [String], screen: String?, actions: [String]) {
        self.name = name
        self.bytes = bytes
        self.engineOpens = engineOpens
        self.screen = screen
        self.actions = actions
    }
}

public struct BenchRun: Codable, Equatable, Sendable {
    public var scenario: String
    public var variant: String
    public var columns: Int
    public var rows: Int
    public var mouseCaptured: Bool
    public var steps: [BenchStep]
}

/// Where gestures happen: a word on screen, found by its text.
public struct BenchPoint: Sendable {
    public var name: String
    public var needle: String
    public var offset: Int
    public init(_ name: String, _ needle: String, offset: Int = 2) {
        self.name = name
        self.needle = needle
        self.offset = offset
    }
}

@MainActor
public final class BenchDriver {
    public let host: BenchHost
    /// Live programs answer on their own time; replays never change after the feed.
    public var hashesScreens: Bool
    /// Collects what the smart view did during a step.
    public var takeActions: () -> [String] = { [] }
    /// After a ⌘-right-click: closes a menu that took the keys, as a person would with Escape. Today's view has none.
    public var closeMenus: () -> Void = {}
    private var steps: [BenchStep] = []
    private var last = NSPoint.zero
    private var time = 1000.0

    public init(host: BenchHost, hashesScreens: Bool) {
        self.host = host
        self.hashesScreens = hashesScreens
    }

    // MARK: Events

    private var window: NSWindow { host.window }

    private func stamp() -> TimeInterval { time += 0.4; return time }

    private func mouse(_ type: NSEvent.EventType, _ point: NSPoint, _ flags: NSEvent.ModifierFlags, clicks: Int = 1) {
        if type == .mouseMoved || type == .leftMouseDragged { last = point }
        let location = host.view.convert(point, to: nil)
        guard let event = NSEvent.mouseEvent(with: type, location: location, modifierFlags: flags, timestamp: stamp(), windowNumber: window.windowNumber,
                                             context: nil, eventNumber: 0, clickCount: type == .mouseMoved ? 0 : clicks, pressure: type == .leftMouseUp || type == .rightMouseUp ? 0 : 1)
        else { return }
        deliver(event)
    }

    /// As AppKit would deliver it in a key window. The window is never shown and never made key, so `sendEvent` would
    /// spend a first click on making it key: mouse events go to the view under the point instead, the way `sendEvent`
    /// picks it, and moves go where the tracking area sends them.
    private func deliver(_ event: NSEvent) {
        let target = window.contentView?.hitTest(window.contentView?.convert(event.locationInWindow, from: nil) ?? .zero) ?? host.view
        switch event.type {
        case .mouseMoved: host.view.mouseMoved(with: event)
        case .leftMouseDown: target.mouseDown(with: event)
        case .leftMouseUp: target.mouseUp(with: event)
        case .leftMouseDragged: target.mouseDragged(with: event)
        case .rightMouseDown: target.rightMouseDown(with: event)
        case .rightMouseUp: target.rightMouseUp(with: event)
        default: window.sendEvent(event)
        }
    }

    private func flags(_ flags: NSEvent.ModifierFlags) {
        guard let event = NSEvent.keyEvent(with: .flagsChanged, location: host.view.convert(last, to: nil), modifierFlags: flags, timestamp: stamp(),
                                           windowNumber: window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 0x37)
        else { return }
        deliver(event)
    }

    public struct Key: Sendable {
        var characters: String, ignoring: String, code: UInt16
        public static let up = Key(characters: "\u{F700}", ignoring: "\u{F700}", code: 126)
        public static let down = Key(characters: "\u{F701}", ignoring: "\u{F701}", code: 125)
        public static let space = Key(characters: " ", ignoring: " ", code: 49)
        public static let escape = Key(characters: "\u{1B}", ignoring: "\u{1B}", code: 53)
        public static let enter = Key(characters: "\r", ignoring: "\r", code: 36)
        public static func letter(_ c: Character, code: UInt16) -> Key { Key(characters: String(c), ignoring: String(c), code: code) }
    }

    private func key(_ key: Key, _ flags: NSEvent.ModifierFlags = []) {
        // A ⌘ key types nothing: AppKit gives an empty or same character; charactersIgnoringModifiers is the letter.
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: stamp(), windowNumber: window.windowNumber, context: nil,
                                               characters: key.characters, charactersIgnoringModifiers: key.ignoring, isARepeat: false, keyCode: key.code)
            else { continue }
            if type == .keyDown, flags.contains(.command) {
                // ⌘ keys go the way AppKit sends them: key equivalents first, then keyDown if nobody took them.
                if !window.performKeyEquivalent(with: event) { window.sendEvent(event) }
            } else {
                window.sendEvent(event)
            }
        }
    }

    // MARK: Steps

    private func record(_ name: String) {
        host.settle(quiet: host.pty == nil ? 0.012 : 0.08, limit: 2)
        let bytes = host.toProgram.take()
        let opens = host.delegate.opens
        host.delegate.opens = []
        let screen = hashesScreens ? Self.hash(host.screen()) : nil
        steps.append(BenchStep(name: name, bytes: Self.escaped(bytes), engineOpens: opens, screen: screen, actions: takeActions()))
    }

    /// Nothing from before the script counts.
    public func reset() {
        host.settle(quiet: host.pty == nil ? 0.02 : 0.2, limit: 4)
        _ = host.toProgram.take()
        host.delegate.opens = []
        _ = takeActions()
        steps = []
    }

    /// How long the hover rests of the `rests` script last: longer than the smart view's wait before it looks.
    public static let restSeconds = 0.5

    /// `rests`: the same script with two rests of the pointer, without ⌘, over each point: after the plain move (`rest`)
    /// and before ⌘ goes down (`rest-cmd`). A rest is no event, only time; every other step is the plain script's.
    /// `optionClick`: ⌥⌘-click on each point after ⌘⇧-click (`cmd-option-click`), for the folder scenarios only; the
    /// baseline's script has none.
    public func run(points: [BenchPoint], blank: TerminalCell, scenario: String, variant: String, rests: Bool = false, optionClick: Bool = false) -> BenchRun {
        let captured = host.view.isMouseCaptured
        let b = host.center(blank)
        for point in points {
            guard let cell = host.find(point.needle, offset: point.offset) else {
                steps.append(BenchStep(name: "\(point.name).missing", bytes: "", engineOpens: [], screen: nil, actions: []))
                continue
            }
            let p = host.center(cell)
            let beside = host.center(TerminalCell(column: min(host.grid.columns - 1, cell.column + 6), row: cell.row))
            let n = point.name
            mouse(.mouseMoved, b, []); record("\(n).start")
            mouse(.mouseMoved, p, []); record("\(n).move")
            if rests { host.pump(Self.restSeconds); record("\(n).rest") }
            mouse(.leftMouseDown, p, []); mouse(.leftMouseUp, p, []); record("\(n).click")
            mouse(.leftMouseDown, p, [], clicks: 1); mouse(.leftMouseUp, p, [], clicks: 1)
            mouse(.leftMouseDown, p, [], clicks: 2); mouse(.leftMouseUp, p, [], clicks: 2); record("\(n).double-click")
            mouse(.leftMouseDown, p, []); mouse(.leftMouseDragged, beside, []); mouse(.leftMouseUp, beside, []); record("\(n).drag")
            clear(b, "\(n).clear")
            rightClick(p, [], "\(n).right-click")
            wheel(p); record("\(n).wheel")
            mouse(.mouseMoved, p, [.command]); record("\(n).cmd-move")
            mouse(.mouseMoved, p, [])
            if rests { host.pump(Self.restSeconds); record("\(n).rest-cmd") }
            flags(.command); record("\(n).cmd-press")
            flags([]); record("\(n).cmd-release")
            mouse(.mouseMoved, p, [.command]); mouse(.leftMouseDown, p, [.command]); mouse(.leftMouseUp, p, [.command]); record("\(n).cmd-click")
            mouse(.leftMouseDown, p, [.command], clicks: 1); mouse(.leftMouseUp, p, [.command], clicks: 1)
            mouse(.leftMouseDown, p, [.command], clicks: 2); mouse(.leftMouseUp, p, [.command], clicks: 2); record("\(n).cmd-double-click")
            mouse(.leftMouseDown, p, [.command]); mouse(.leftMouseDragged, beside, [.command]); mouse(.leftMouseUp, beside, [.command]); record("\(n).cmd-drag")
            clear(b, "\(n).clear-2")
            mouse(.mouseMoved, p, [.command, .shift]); mouse(.leftMouseDown, p, [.command, .shift]); mouse(.leftMouseUp, p, [.command, .shift]); record("\(n).cmd-shift-click")
            clear(b, "\(n).clear-3")
            if optionClick {
                let both: NSEvent.ModifierFlags = [.command, .option]
                mouse(.mouseMoved, p, both); mouse(.leftMouseDown, p, both); mouse(.leftMouseUp, p, both); record("\(n).cmd-option-click")
                clear(b, "\(n).clear-4")
            }
            rightClick(p, [.command], "\(n).cmd-right-click")
            closeMenus()
            mouse(.mouseMoved, p, []); flags(.command); key(.letter("o", code: 31), .command); flags([]); record("\(n).cmd-o")
            mouse(.mouseMoved, b, []); flags([]); record("\(n).leave")
        }
        // Keys once: the ones Claude's dialogs and every program use, and three ⌘ letters.
        key(.up); record("key.up")
        key(.down); record("key.down")
        key(.space); record("key.space")
        key(.escape); record("key.escape")
        key(.letter("j", code: 38)); record("key.j")
        key(.enter); record("key.enter")
        // ⌘Y's list is found off the main thread: give it time to come back.
        key(.letter("y", code: 16), .command); host.pump(0.4); record("key.cmd-y")
        key(.letter("c", code: 8), .command); record("key.cmd-c")
        return BenchRun(scenario: scenario, variant: variant, columns: host.grid.columns, rows: host.grid.rows, mouseCaptured: captured, steps: steps)
    }

    /// A plain click on blank cells: takes a selection away. A program with the mouse gets it like any click.
    private func clear(_ b: NSPoint, _ name: String) {
        mouse(.mouseMoved, b, []); mouse(.leftMouseDown, b, []); mouse(.leftMouseUp, b, []); record(name)
    }

    /// Never while there is a selection: today's view would put up the system's Copy menu, which waits for a person.
    private func rightClick(_ p: NSPoint, _ flags: NSEvent.ModifierFlags, _ name: String) {
        guard !host.view.hasTextSelection else {
            steps.append(BenchStep(name: name + ".skipped-selection", bytes: "", engineOpens: [], screen: nil, actions: takeActions()))
            return
        }
        mouse(.mouseMoved, p, flags)
        mouse(.rightMouseDown, p, flags)
        mouse(.rightMouseUp, p, flags)
        record(name)
    }

    private func wheel(_ p: NSPoint) {
        mouse(.mouseMoved, p, [])
        for delta in [-3, 3] {
            guard let cg = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: Int32(delta), wheel2: 0, wheel3: 0) else { continue }
            cg.flags = [] // without this it carries the keys held on the real keyboard, and Shift turns the wheel sideways
            cg.location = window.convertPoint(toScreen: host.view.convert(p, to: nil))
            if let event = NSEvent(cgEvent: cg) { host.view.scrollWheel(with: event) } // made, never posted
            host.pump(0.01)
        }
    }

    // MARK: Text

    public static func escaped(_ bytes: [UInt8]) -> String {
        var out = ""
        for b in bytes {
            switch b {
            case 0x1B: out += "ESC"
            case 0x20 ... 0x7E: out.unicodeScalars.append(Unicode.Scalar(b))
            default: out += String(format: "\\x%02x", b)
            }
        }
        return out
    }

    static func hash(_ rows: [String]) -> String {
        let digest = SHA256.hash(data: Data(rows.joined(separator: "\n").utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}
