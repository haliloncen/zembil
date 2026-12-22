// Everything that leaves Zembil goes through one door, so that tests and the bench can write it down instead.
import AppKit

@MainActor
public protocol SmartOpener: AnyObject {
    /// A web page; in the background, the panel stays where it is.
    func openWeb(_ url: URL)
    /// A URL for another app (vscode:, mailto:, a confirmed scheme); that app comes forward.
    @discardableResult func openURL(_ url: URL) -> Bool
    /// A file with one app, by bundle id (Preview for images and PDF).
    @discardableResult func open(_ file: URL, withBundleID bundleID: String) -> Bool
    /// An HTML file in the browser, in the background; false when there is none.
    @discardableResult func openInBrowser(_ file: URL) -> Bool
    /// Selects the item in Finder. Nothing is opened or run.
    func reveal(_ url: URL)
    /// A folder in Finder.
    func openFolder(_ url: URL)
    /// A tool directly, no shell, no PATH (`code -g`, `xed -l`).
    @discardableResult func run(_ executable: String, _ arguments: [String]) -> Bool
    func copy(_ text: String)
    /// Which app would open this URL.
    func application(for url: URL) -> URL?
    func application(bundleID: String) -> URL?
}

/// The real door: NSWorkspace and Process.
@MainActor
public final class WorkspaceOpener: SmartOpener {
    public init() {}

    public func openWeb(_ url: URL) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        NSWorkspace.shared.open(url, configuration: configuration)
    }

    public func openURL(_ url: URL) -> Bool {
        guard NSWorkspace.shared.urlForApplication(toOpen: url) != nil else { return false }
        NSWorkspace.shared.open(url, configuration: NSWorkspace.OpenConfiguration())
        return true
    }

    public func open(_ file: URL, withBundleID bundleID: String) -> Bool {
        guard let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return false }
        NSWorkspace.shared.open([file], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
        return true
    }

    public func openInBrowser(_ file: URL) -> Bool {
        // Whoever opens web addresses: the app HTML files are bound to may be an editor.
        // l10n-scan: off (an address to ask about, never loaded)
        guard let web = URL(string: "https://example.com"), let browser = application(for: web) else { return false }
        // l10n-scan: on
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        NSWorkspace.shared.open([file], withApplicationAt: browser, configuration: configuration)
        return true
    }

    public func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    public func openFolder(_ url: URL) {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), isFolder.boolValue, !LinkPolicy.runsCode(url) else { return reveal(url) }
        // A linked folder (/tmp, a linked project): the folder it points to, so that Finder opens it rather than the link.
        NSWorkspace.shared.open(FileProbe.pointee(of: url))
    }

    public func run(_ executable: String, _ arguments: [String]) -> Bool {
        guard FileManager.default.isExecutableFile(atPath: executable) else { return false }
        let process = Process()
        process.executableURL = URL(filePath: executable)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        return (try? process.run()) != nil
    }

    public func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    public func application(for url: URL) -> URL? { NSWorkspace.shared.urlForApplication(toOpen: url) }
    public func application(bundleID: String) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }
}

/// The door for tests and the bench: every call becomes a line, nothing leaves the process.
@MainActor
public final class RecordingOpener: SmartOpener {
    public private(set) var lines: [String] = []
    /// Apps the bench pretends are installed, by bundle id.
    public var apps: [String: URL]
    public var hasBrowser = true
    /// What `application(for:)` answers, by scheme.
    public var handlers: [String: URL]

    public init(apps: [String: URL] = ["com.microsoft.VSCode": URL(filePath: "/Applications/Visual Studio Code.app"), "com.apple.Preview": URL(filePath: "/System/Applications/Preview.app")],
                handlers: [String: URL] = ["vscode": URL(filePath: "/Applications/Visual Studio Code.app")])
    {
        self.apps = apps
        self.handlers = handlers
    }

    public func take() -> [String] { defer { lines = [] }; return lines }

    public func openWeb(_ url: URL) { lines.append("web \(url.absoluteString)") }
    public func openURL(_ url: URL) -> Bool {
        guard handlers[url.scheme ?? ""] != nil else { lines.append("url-unhandled \(url.absoluteString)"); return false }
        lines.append("url \(url.absoluteString)")
        return true
    }

    public func open(_ file: URL, withBundleID bundleID: String) -> Bool {
        guard apps[bundleID] != nil else { return false }
        lines.append("open \(bundleID) \(file.path)")
        return true
    }

    public func openInBrowser(_ file: URL) -> Bool {
        if hasBrowser { lines.append("browser \(file.path)") }
        return hasBrowser
    }

    public func reveal(_ url: URL) { lines.append("reveal \(url.path)") }
    public func openFolder(_ url: URL) { lines.append("folder \(url.path)") }
    public func run(_ executable: String, _ arguments: [String]) -> Bool { lines.append("run \(executable) \(arguments.joined(separator: " "))"); return true }
    public func copy(_ text: String) { lines.append("copy \(text)") }
    public func application(for url: URL) -> URL? { handlers[url.scheme ?? ""] }
    public func application(bundleID: String) -> URL? { apps[bundleID] }
}
