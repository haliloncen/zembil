// The smart view on the bench: the same script, the same programs, with SmartTerminalView switched off and on. Nothing
// leaves the process: the opener writes lines, the card is a recorder, the cursor is a name.
import AppKit
import Foundation
import GhosttyTerminalFixed
import SmartKit

/// Stands in for the card: writes down what it was asked.
@MainActor
public final class BenchPresenter: SmartPresenter, SmartPresenterState {
    public var calls: [String] = []
    public var isShowingCard = false
    public var isShowingUnsaved: Bool { false }
    public init() {}

    public func show(target: SmartTarget, from _: CGRect, in _: NSView, keysToCard: Bool) {
        calls.append("shown \(BenchRig.short(target.url.path))\(target.line.map { ":\($0)" } ?? "") keys=\(keysToCard)")
        isShowingCard = true
    }

    public func switchTo(target: SmartTarget) { calls.append("switched \(BenchRig.short(target.url.path))") }
    public func showList(targets: [SmartTarget]) { calls.append("listed \(targets.count)") }
    public func close() { isShowingCard = false }
}

@MainActor
public final class BenchRig {
    public let view: SmartTerminalView
    public let opener = RecordingOpener()
    public let presenter = BenchPresenter()
    public let router: SmartRouter
    private var lines: [String] = []
    public private(set) var cursors: [String] = []
    nonisolated(unsafe) static var workspace = ""

    /// Paths in the record are relative to the bench folder, so that runs from different folders compare.
    nonisolated static func short(_ path: String) -> String {
        guard !workspace.isEmpty, path.hasPrefix(workspace + "/") else { return path }
        return String(path.dropFirst(workspace.count + 1))
    }

    /// Tips in memory, as in an agent run.
    public let tips = HintTipBook()

    /// `hints`: "Hints on hover" as the settings set it. The bench's window is never key, so the view is told that hints
    /// may show (in the app: the panel is down and key).
    /// `folders`: what ⌘-click does with a folder; the card, as the bench's scenarios were recorded.
    public init(host: BenchHost, program: SmartScope.Program, workspace: String, enabled: Bool, hints: SmartHoverHints = .off,
                folders: SmartFolderAction = .card) {
        Self.workspace = workspace
        view = host.view as! SmartTerminalView
        router = SmartRouter(opener: opener)
        router.folderAction = folders
        router.presenter = presenter
        router.onAction = { [weak self] line in self?.lines.append(line) }
        view.router = router
        view.paneID = "bench"
        view.isSmartEnabled = enabled
        view.hoverHints = hints
        view.tipBook = tips
        if hints != .off { view.hoverAllowed = { true } }
        // The bench's keys are its synthetic events; whatever the real keyboard holds must not reach it.
        view.currentModifiers = { [] }
        view.lookSeconds = 5
        view.scope = { SmartScope(program: program, folders: [workspace]) }
        // Every pointer change is an action too: without ⌘ there must be none, as in today's view.
        view.setCursor = { [weak self] cursor in
            self?.cursors.append(Self.name(cursor))
            self?.lines.append("cursor \(Self.name(cursor))")
        }
        host.delegate.onHoverLink = { [weak view] in view?.engineHoverLinkDidChange($0) }
        host.delegate.onShape = { [weak view] in view?.engineShapeDidChange($0) }
        if enabled {
            // As the app wires it: the engine's own opening goes through the same rules. Recorded first by the delegate.
            host.delegate.onOpen = { [weak self] url, _ in
                guard let self else { return false }
                _ = self.router.engineWantsToOpen(url, in: self.view)
                return false
            }
        }
    }

    /// What the smart view did since the last call: the mark on screen, the router's actions, the card's calls.
    public func take() -> [String] {
        var out: [String] = []
        if let found = view.found { out.append("marked \(Self.describe(found))") }
        if let hinted = view.hinted { out.append("hinted \(Self.describe(hinted))") }
        if let tip = view.tipShown { out.append("tip \(tip)") }
        out += lines.map { line in
            line.split(separator: " ", maxSplits: 1).map { String($0) }.enumerated().map { $0.offset == 1 ? Self.shortAll($0.element) : $0.element }.joined(separator: " ")
        }
        out += presenter.calls
        lines = []
        presenter.calls = []
        _ = opener.take()
        return out
    }

    nonisolated static func shortAll(_ text: String) -> String {
        workspace.isEmpty ? text : text.replacingOccurrences(of: workspace.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? workspace, with: "$WS")
            .replacingOccurrences(of: workspace, with: "$WS")
    }

    static func describe(_ found: SmartFound) -> String {
        switch found.kind {
        case let .web(address): address
        case let .path(path): short(path.path) + (path.line.map { ":\($0)" } ?? "")
        }
    }

    static func name(_ cursor: NSCursor) -> String {
        switch cursor {
        case .pointingHand: "hand"
        case .iBeam: "text"
        case .arrow: "arrow"
        case .operationNotAllowed: "not-allowed"
        default: "other"
        }
    }

    public static func program(for scenario: BenchScenario) -> SmartScope.Program {
        switch scenario.name {
        case let name where name.hasPrefix("claude"): .claude
        case "vim", "less", "htop": .other(scenario.name)
        case let name where name.hasPrefix("less"): .other("less")
        default: .shell
        }
    }
}

extension Bench {
    /// The scenario with the smart view, off or on.
    public static func runSmart(_ scenario: BenchScenario, enabled: Bool, workspace: String, hints: SmartHoverHints = .off, rests: Bool = false,
                                folders: SmartFolderAction = .card) throws -> BenchRun
    {
        let variant = (enabled ? "on" : "off") + (hints == .off ? "" : "-hints-\(hints.rawValue)") + (folders == .card ? "" : "-folders-\(folders.rawValue)")
        return try run(scenario, variant: variant, workspace: workspace, rests: rests, makeView: { SmartTerminalView(frame: $0) }, prepare: { host, driver in
            let made = BenchRig(host: host, program: BenchRig.program(for: scenario), workspace: workspace, enabled: enabled, hints: hints, folders: folders)
            driver.takeActions = { made.take() }
            // Our menu keeps the keys while it is open; the person closes it with Escape before going on.
            driver.closeMenus = { made.router.dismissPopups() }
        })
    }

    /// Gestures that the smart view takes whole on a verified target.
    public static let takenGestures: Set<String> = ["cmd-click", "cmd-double-click", "cmd-drag", "cmd-right-click", "cmd-o"]

    /// The rule of the bench for the smart view switched on: everything equals today's view, except the ⌘ gestures on a
    /// verified target (`targets`, by point name), which must reach the program not at all, and ⌘Y, which is ours.
    /// `alsoTaken`: whole steps that are taken as well (⌥⌘-click on a folder in Finder mode, `folder.cmd-option-click`).
    public static func smartDifferences(_ base: BenchRun, _ on: BenchRun, targets: Set<String>, alsoTaken: Set<String> = []) -> [String] {
        var out: [String] = []
        let differences = differences(base, on) { a, b in
            let parts = a.name.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { return false }
            let (point, gesture) = (parts[0], parts[1])
            if point == "key", gesture == "cmd-y" {
                if !b.bytes.isEmpty { out.append("\(a.name): ⌘Y reached the program as '\(b.bytes)'") }
                return true
            }
            guard targets.contains(point) && takenGestures.contains(gesture) || alsoTaken.contains(a.name) else { return false }
            // ⌘O is ours only for files; on a web link it goes on to the program as before.
            if gesture == "cmd-o", !b.actions.contains(where: { $0.hasPrefix("editor") }) { return false }
            // Taken whole: not one byte of the press or release reached the program, and the engine opened nothing by
            // itself. The pointer's moves before it are not part of the gesture and go on as before.
            let moves = /ESC\[<35;\d+;\d+M/
            let rest = b.bytes.replacing(moves, with: "")
            if !rest.isEmpty { out.append("\(a.name): half a gesture reached the program: '\(b.bytes)'") }
            if b.bytes.matches(of: moves).map({ String($0.output) }) != a.bytes.matches(of: moves).map({ String($0.output) }) {
                out.append("\(a.name): moves differ '\(a.bytes)' vs '\(b.bytes)'")
            }
            if !b.engineOpens.isEmpty { out.append("\(a.name): the engine opened \(b.engineOpens)") }
            if let x = a.screen, let y = b.screen, x != y { out.append("\(a.name): screen \(x) vs \(y)") }
            return true
        }
        return out + differences
    }
}
