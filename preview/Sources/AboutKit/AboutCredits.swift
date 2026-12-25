import Foundation

/// Work by others that is in Zembil. Who holds it and under which licence is read from the licence files that came with it
/// (copied into `Licenses/`; the tests compare them with the packages and with `Package.resolved`).
public struct AboutCredit: Equatable, Sendable {
    public var name: String
    /// What it does here.
    public var role: String
    public var link: AboutLink
    /// File in `Licenses/`.
    public var file: String
    /// The line of the file that belongs to this work; nil: the first copyright line.
    public var marker: String?
    /// Identity in `Package.resolved` of the package that brings it, if it comes in one.
    public var package: String?

    /// Made at each call, so that what each work does is in the language of the moment (the tests pin one).
    /// The works' names, hosts and files stay as they are. l10n-scan: off
    public static var all: [AboutCredit] { [
        AboutCredit(name: "Ghostty", role: AboutKitStrings.engineRole,
                    link: AboutLink("ghostty.org", "https://ghostty.org", spoken: "Ghostty, ghostty.org"), file: "ghostty", package: "libghostty-spm"),
        AboutCredit(name: "libghostty-spm", role: AboutKitStrings.wrapperRole,
                    link: AboutLink("github.com/Lakr233/libghostty-spm", "https://github.com/Lakr233/libghostty-spm", spoken: "libghostty-spm, GitHub"),
                    file: "libghostty-spm", package: "libghostty-spm"),
        AboutCredit(name: "DisplayLink", role: AboutKitStrings.displayLinkRole,
                    link: AboutLink("github.com/Lakr233/DisplayLink", "https://github.com/Lakr233/DisplayLink", spoken: "DisplayLink, GitHub"),
                    file: "displaylink", package: "displaylink"),
        AboutCredit(name: "SwiftHighlight", role: AboutKitStrings.highlightRole,
                    link: AboutLink("github.com/CreatureSurvive/SwiftHighlight", "https://github.com/CreatureSurvive/SwiftHighlight", spoken: "SwiftHighlight, GitHub"),
                    file: "swifthighlight", package: "swifthighlight"),
        AboutCredit(name: "swift-cmark", role: AboutKitStrings.markdownRole,
                    link: AboutLink("github.com/swiftlang/swift-cmark", "https://github.com/swiftlang/swift-cmark", spoken: "swift-cmark, GitHub"),
                    file: "swift-cmark", package: "swift-cmark"),
        AboutCredit(name: "Sparkle", role: AboutKitStrings.updaterRole,
                    link: AboutLink("sparkle-project.org", "https://sparkle-project.org", spoken: "Sparkle, sparkle-project.org"),
                    file: "sparkle", package: "sparkle"),
        AboutCredit(name: "iTerm2-Color-Schemes", role: AboutKitStrings.themesRole,
                    link: AboutLink("github.com/mbadolato/iTerm2-Color-Schemes", "https://github.com/mbadolato/iTerm2-Color-Schemes", spoken: "iTerm2-Color-Schemes, GitHub"),
                    file: "themes"),
        AboutCredit(name: "SynthWave ’84", role: AboutKitStrings.themeRole("SynthWave ’84"),
                    link: AboutLink("github.com/robb0wen/synthwave-vscode", "https://github.com/robb0wen/synthwave-vscode", spoken: "SynthWave ’84, GitHub"),
                    file: "themes", marker: "SynthWave"),
    ] }
    // l10n-scan: on

    /// The licence text, or nil when the files are not in this build.
    public var text: String? { AboutLicences.text(file) }

    /// "MIT" and "© 2024 Mitchell Hashimoto, Ghostty contributors", from the file.
    public var notice: (licence: String, holder: String)? { text.flatMap { Self.notice(in: $0, marker: marker) } }

    /// What the page shows under this work: its own part of the licence file, as running text. A file that is one work's
    /// alone is shown whole, with what it says about the works inside it (cmark's has some under MIT).
    public var shownText: String? {
        let isShared = Self.all.count { $0.file == file } > 1
        return text.map { Self.reflow(isShared ? Self.section(of: $0, marker: marker) : $0) }
    }

    /// A line of dashes parts the works of a file that holds several.
    static func isSeparator<S: StringProtocol>(_ line: S) -> Bool {
        let t = line.trimmingCharacters(in: .whitespaces)
        return t.count >= 3 && t.allSatisfy { $0 == "-" }
    }

    /// The part of a licence file that belongs to one work. A file that holds several parts them with a line of dashes:
    /// a work with a marker gets the part that names it, the other one the first part. A file of one work is all its own.
    public static func section(of text: String, marker: String?) -> String {
        var parts: [[Substring]] = [[]]
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if isSeparator(line) { parts.append([]) } else { parts[parts.count - 1].append(line) }
        }
        let own = marker.flatMap { m in parts.first { $0.contains { $0.contains(m) } } } ?? parts[0]
        return own.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The licence's paragraphs as running text: the files break lines at 80 columns, the page wraps by its own width.
    /// A line of dashes stays a paragraph of its own.
    public static func reflow(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: "\n\n")
            .flatMap { paragraph -> [String] in
                var out: [[String]] = [[]]
                for line in paragraph.split(separator: "\n").map({ $0.trimmingCharacters(in: .whitespaces) }) {
                    if isSeparator(line) { out += [[line], []] } else { out[out.count - 1].append(line) }
                }
                return out.filter { !$0.isEmpty }.map { $0.joined(separator: " ") }
            }
            .joined(separator: "\n\n")
    }

    /// Reads one work's licence name and copyright line from a licence file.
    public static func notice(in text: String, marker: String?) -> (licence: String, holder: String)? {
        let lines = text.components(separatedBy: .newlines)
        let start = marker.flatMap { m in lines.firstIndex { $0.contains(m) } } ?? lines.firstIndex { $0.contains("Copyright (c)") }
        guard let start else { return nil }
        // A file that holds one work names its licence on the first line; a list names it on the work's own line.
        let named = marker == nil ? lines.prefix(start + 1).joined(separator: "\n") : lines[start]
        // Licence names, as the files and the page write them. l10n-scan: off
        // A file of one work may only quote the grant (Sparkle's names its holders first, then the grant). The first counts:
        // what comes after it belongs to works inside this one.
        let mit = marker == nil ? text.range(of: "Permission is hereby granted, free of charge, to any person obtaining a copy")?.lowerBound : nil
        let bsd = marker == nil ? text.range(of: "Redistribution and use in source and binary forms")?.lowerBound : nil
        let isBSD = bsd.map { b in mit.map { b < $0 } ?? true } ?? false
        let licence = isBSD ? "BSD 2-Clause" : named.contains("MIT License") || mit != nil ? "MIT" : named.contains("Apache License") ? "Apache 2.0" : nil
        // l10n-scan: on
        guard let licence, let range = lines[start].range(of: "Copyright (c)") else { return nil }
        var holder = lines[start][range.upperBound...].trimmingCharacters(in: .whitespaces)
        if holder.hasSuffix(".") { holder.removeLast() }
        return holder.isEmpty ? nil : (licence, "© " + holder)
    }
}

/// The licence files of the credits, from this module's resources.
public enum AboutLicences {
    private final class Marker {}

    public static func text(_ file: String) -> String? {
        // l10n-scan: off
        guard let url = bundle?.url(forResource: file, withExtension: "txt", subdirectory: "Licenses") else { return nil }
        // l10n-scan: on
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /// Looked up without `Bundle.module`, which stops the app when the bundle is missing. In the app the bundle lies in
    /// Contents/Resources, in a build next to the executable.
    static let bundle: Bundle? = {
        // l10n-scan: off
        let name = "preview_AboutKit.bundle"
        // l10n-scan: on
        // Whatever holds this code: the app, or in the tests the xctest bundle, next to which the build puts ours.
        let own = Bundle(for: Marker.self)
        let places = [Bundle.main.resourceURL, Bundle.main.bundleURL, Bundle.main.executableURL?.deletingLastPathComponent(),
                      own.resourceURL, own.bundleURL.deletingLastPathComponent()]
        for place in places.compactMap({ $0 }) {
            if let b = Bundle(url: place.appendingPathComponent(name)) { return b }
        }
        return nil
    }()
}
