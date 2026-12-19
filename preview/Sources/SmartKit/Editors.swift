// Editors that can open a file at a line, and how each is told to. Sources: each editor's own documentation
// (the smart-view spike's table). Visual Studio Code is the default.
import AppKit

public struct Editor: Equatable, Sendable, Identifiable {
    public enum Jump: Equatable, Sendable {
        /// A URL handed to Launch Services. `{path}` percent-encoded, `{line}`, `{column}`.
        case url(String)
        /// A tool inside the app bundle, run directly (no PATH, no shell).
        case bundleTool(String, [String])
        /// A tool outside the bundle.
        case tool(String, [String])
        /// No line: the file is opened with the app.
        case none
    }

    public var id: String { bundleIDs[0] }
    public var name: String
    public var bundleIDs: [String]
    public var jump: Jump
    /// Tried when the first form cannot be used.
    public var fallback: Jump = .none
}

public enum EditorCatalog {
    // l10n-scan: off (editors' names, bundle ids, URL schemes and command lines stay as they are)
    public static let defaultID = "com.microsoft.VSCode"

    public static let known: [Editor] = [
        Editor(name: "Visual Studio Code", bundleIDs: ["com.microsoft.VSCode"], jump: .url("vscode://file{path}:{line}:{column}"),
               fallback: .bundleTool("Contents/Resources/app/bin/code", ["-g", "{plain}:{line}:{column}"])),
        Editor(name: "Cursor", bundleIDs: ["com.todesktop.230313mzl4w4u92"], jump: .url("cursor://file{path}:{line}:{column}"),
               fallback: .bundleTool("Contents/Resources/app/bin/cursor", ["-g", "{plain}:{line}:{column}"])),
        Editor(name: "Zed", bundleIDs: ["dev.zed.Zed", "dev.zed.Zed-Preview"], jump: .bundleTool("Contents/MacOS/cli", ["{plain}:{line}:{column}"])),
        Editor(name: "Sublime Text", bundleIDs: ["com.sublimetext.4", "com.sublimetext.3"], jump: .bundleTool("Contents/SharedSupport/bin/subl", ["{plain}:{line}:{column}"])),
        Editor(name: "Nova", bundleIDs: ["com.panic.Nova"], jump: .url("nova://open?path={path}&line={line}:{column}")),
        Editor(name: "BBEdit", bundleIDs: ["com.barebones.bbedit"], jump: .url("x-bbedit://open?url=file://{path}&line={line}&column={column}")),
        Editor(name: "Xcode", bundleIDs: ["com.apple.dt.Xcode"], jump: .tool("/usr/bin/xed", ["--line", "{line}", "{plain}"])),
        Editor(name: "TextEdit", bundleIDs: ["com.apple.TextEdit"], jump: .none),
    ]
    // l10n-scan: on

    public static func editor(_ id: String) -> Editor? { known.first { $0.bundleIDs.contains(id) } }

    /// What would be done for a file, in order: the editor's way to a line, then its fallback, then opening with the app.
    public enum Step: Equatable, Sendable {
        case url(URL)
        case run(String, [String])
        case openWith(bundleID: String)
    }

    public static func plan(_ file: URL, line: Int?, column: Int?, editor: Editor, app: URL?) -> [Step] {
        let path = file.standardizedFileURL.path
        let encoded = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        func fill(_ template: String, url: Bool) -> String {
            var text = template
            // No line: drop the ":{line}:{column}" part instead of sending zeros.
            if line == nil { text = text.replacingOccurrences(of: ":{line}:{column}", with: "").replacingOccurrences(of: "&line={line}&column={column}", with: "").replacingOccurrences(of: "&line={line}:{column}", with: "") }
            if column == nil { text = text.replacingOccurrences(of: ":{column}", with: "").replacingOccurrences(of: "&column={column}", with: "") }
            return text.replacingOccurrences(of: "{path}", with: url ? encoded : path).replacingOccurrences(of: "{plain}", with: path)
                .replacingOccurrences(of: "{line}", with: line.map(String.init) ?? "").replacingOccurrences(of: "{column}", with: column.map(String.init) ?? "")
        }
        func step(_ jump: Editor.Jump) -> Step? {
            switch jump {
            case let .url(template): return URL(string: fill(template, url: true)).map(Step.url)
            case let .bundleTool(tool, arguments):
                guard let app else { return nil }
                if line == nil, arguments.contains(where: { $0.contains("{line}") }), arguments.first == "-g" { return .run(app.appending(path: tool).path, [path]) }
                return .run(app.appending(path: tool).path, arguments.map { fill($0, url: false) })
            case let .tool(tool, arguments):
                if line == nil { return .run(tool, [path]) }
                return .run(tool, arguments.map { fill($0, url: false) })
            case .none: return nil
            }
        }
        return [step(editor.jump), step(editor.fallback), .openWith(bundleID: editor.id)].compactMap { $0 }
    }

    /// The editor ⌘O uses: the chosen one when it is installed, else the first installed one; nil when none is.
    @MainActor public static func effective(_ id: String, opener: any SmartOpener) -> (Editor, URL)? {
        if let chosen = editor(id), let app = chosen.bundleIDs.lazy.compactMap({ opener.application(bundleID: $0) }).first { return (chosen, app) }
        return installed(opener).first
    }

    /// The same choice among a list the settings view already has.
    public static func effective(_ id: String, among installed: [(Editor, URL)]) -> Editor? {
        installed.first { $0.0.bundleIDs.contains(id) }?.0 ?? installed.first?.0
    }

    /// Installed ones, by bundle id through Launch Services. Nothing is launched.
    @MainActor public static func installed(_ opener: any SmartOpener) -> [(Editor, URL)] {
        known.compactMap { editor in editor.bundleIDs.lazy.compactMap { opener.application(bundleID: $0) }.first.map { (editor, $0) } }
    }
}
