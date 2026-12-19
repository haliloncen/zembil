import Foundation
import UniformTypeIdentifiers

/// What may happen when the user clicks something the terminal printed. The printed text is not trusted: a program, a web
/// page shown with `curl`, or a file being `cat`ed can print any OSC 8 link with any visible text.
/// After Ghostty's `UntrustedURL` (MIT, macos/Sources/Helpers/UntrustedURL.swift, 2026-10-13), extended for what a
/// terminal next to an agent needs: preview inside the panel for files, and look-alike checks for OSC 8. Svg, html and
/// htm count as code too: opened in a browser they run their own script.
public enum LinkPolicy {
    public enum Decision: Equatable, Sendable {
        /// Open without asking: a web page, a mail.
        case open(URL)
        /// A file or folder of this Mac: our own preview, never the app the type is bound to.
        case preview(URL)
        /// Show the real target and its handler, open only after a yes.
        case ask(URL, Reason)
        case refuse(Reason)
    }

    public enum Reason: Equatable, Sendable {
        case customScheme(String)
        /// The link's visible text names another address than the one it opens (OSC 8).
        case textShowsOtherHost(shown: String, real: String)
        /// Letters from another script in the host, or punycode: shown in its xn-- form.
        case lookAlikeHost(String)
        case credentialsInURL
        case invisibleCharacters
        case malformed
        case remoteFile
        case runsCode
        case missing
        case dangerousScheme(String)
    }

    /// Web and mail. Everything else either previews, asks or is refused.
    static let direct: Set<String> = ["http", "https", "mailto"]
    /// Never, not even after a question: they run code or open shells in the handler.
    static let never: Set<String> = ["javascript", "vbscript", "data", "blob", "jar", "ms-msdt", "search-ms", "x-man-page", "applescript", "ssh", "telnet", "vnc", "smb", "afp", "nfs", "ftp"]

    public static func decide(_ target: String, shownText: String? = nil) -> Decision {
        guard !target.isEmpty, !target.unicodeScalars.contains(where: isInvisible) else { return .refuse(target.isEmpty ? .malformed : .invisibleCharacters) }
        guard let url = URL(string: target), let scheme = url.scheme?.lowercased(), !scheme.isEmpty else { return .refuse(.malformed) }
        if never.contains(scheme) { return .refuse(.dangerousScheme(scheme)) }
        switch scheme {
        case "http", "https":
            guard let host = url.host(percentEncoded: false), !host.isEmpty else { return .refuse(.malformed) }
            if url.user != nil || url.password != nil { return .ask(url, .credentialsInURL) }
            if let shown = shownText, let other = otherHost(in: shown), !sameSite(other, host) { return .ask(url, .textShowsOtherHost(shown: other, real: host)) }
            if !host.unicodeScalars.allSatisfy(\.isASCII) || host.split(separator: ".").contains(where: { $0.lowercased().hasPrefix("xn--") }) {
                return .ask(url, .lookAlikeHost(url.host(percentEncoded: true) ?? host))
            }
            return .open(url)
        case "mailto":
            guard let c = URLComponents(url: url, resolvingAgainstBaseURL: false), !c.path.isEmpty else { return .refuse(.malformed) }
            return .open(url)
        case "file":
            guard url.query == nil, url.fragment == nil else { return .refuse(.malformed) }
            if let host = url.host(), !host.isEmpty, host.caseInsensitiveCompare("localhost") != .orderedSame { return .refuse(.remoteFile) }
            return file(url)
        default:
            return .ask(url, .customScheme(scheme))
        }
    }

    /// A printed path (not a URL). Paths never open their default app by a click: a `.command`, `.app` or `.terminal`
    /// would run. They preview; opening elsewhere is a second, named action.
    public static func file(_ url: URL) -> Decision {
        let real = url.standardizedFileURL.resolvingSymlinksInPath()
        guard let v = try? real.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isExecutableKey, .contentTypeKey, .isPackageKey]) else { return .refuse(.missing) }
        guard v.isDirectory == true || v.isRegularFile == true else { return .refuse(.malformed) }
        return .preview(real)
    }

    /// Whether handing this file to Launch Services (default app, "Aç") could run code. The preview is always allowed.
    public static func runsCode(_ url: URL) -> Bool {
        let real = url.standardizedFileURL.resolvingSymlinksInPath()
        if runExtensions.contains(real.pathExtension.lowercased()) { return true }
        guard let v = try? real.resourceValues(forKeys: [.isDirectoryKey, .isExecutableKey, .contentTypeKey, .isPackageKey]) else { return true }
        if let t = v.contentType, [UTType.application, .applicationBundle, .executable, .script, .shellScript, .package, UTType("com.apple.installer-package-archive") ?? .package].contains(where: t.conforms(to:)) { return true }
        if v.isPackage == true { return true }
        return v.isDirectory != true && v.isExecutable == true
    }

    static let runExtensions: Set<String> = [
        "action", "app", "applescript", "class", "command", "desktop", "inetloc", "jar", "mobileconfig", "mpkg", "pkg", "scpt", "scptd",
        "terminal", "tool", "url", "webloc", "workflow", "fileloc", "prefpane", "qlgenerator", "saver", "kext", "osax", "dmg", "shortcut",
        "svg", "html", "htm", "xhtml", "sh", "zsh", "bash", "py", "rb", "pl",
    ]

    /// C0/C1 controls, bidi and zero-width marks, separators: they make the shown and the opened text differ.
    static func isInvisible(_ s: Unicode.Scalar) -> Bool {
        switch s.value {
        case 0x00 ... 0x1F, 0x7F ... 0x9F, 0x061C, 0x200B ... 0x200F, 0x202A ... 0x202E, 0x2066 ... 0x2069, 0x2028, 0x2029, 0x2060, 0xFEFF: true
        default: false
        }
    }

    /// The host in a link's visible text, when the text looks like an address ("github.com/x", "https://a.b").
    static func otherHost(in text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespaces)
        let candidate = t.contains("://") ? t : "https://" + t
        guard !t.contains(" "), t.contains("."), let host = URL(string: candidate)?.host(percentEncoded: false), host.contains("."),
              host.split(separator: ".").last.map({ $0.count >= 2 && $0.allSatisfy(\.isLetter) }) == true else { return nil }
        return host.lowercased()
    }

    /// www.example.com and example.com are the same site; docs.example.com and example.com too.
    static func sameSite(_ a: String, _ b: String) -> Bool {
        let a = a.lowercased().split(separator: "."), b = b.lowercased().split(separator: ".")
        return a.suffix(2) == b.suffix(2)
    }
}
