import Foundation

/// What an HTML file's own text says about the internet, read before the page runs.
enum PageSource {
    /// It loads something from another computer: a script, a picture or a frame (`src`), a style sheet, an import, a `url()`.
    /// A link one can follow is no such thing, nor is an address in a comment.
    static func refersToInternet(_ html: String) -> Bool {
        let text = plain(html)
        return patterns.contains { $0.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil } || sheet(text)
    }

    /// `//host/x`, which a page read from a file looks for on this Mac: the same with `https:` in front, as from a server.
    /// Nil when the page has none.
    static func withSchemes(_ html: String) -> String? {
        let whole = NSRange(html.startIndex..., in: html)
        guard relative.firstMatch(in: html, range: whole) != nil else { return nil }
        return relative.stringByReplacingMatches(in: html, range: whole, withTemplate: "$1https://")
    }

    // l10n-scan: off (patterns, not UI)
    private static let net = "(?:(?:https?|wss?):)?//[^/\\s]"
    /// Up to the quote of `import "x"`, `import("x")` and `import a, { b } from "x"`; no key, name or value that is only
    /// called import, as minified scripts have them.
    private static let module = #"\bimport\b(?:\s*\(|[^"'`;(){}:=]{0,200}(?:\{[^"'`;(){}:=]{0,400}\}\s*)?\bfrom\b)?\s*["'`]"#

    private static let patterns: [NSRegularExpression] = [
        // src, srcset, a film's poster, an object's data; the later addresses of a srcset too.
        #"\b(?:src|poster|data)\s*=\s*["']?\s*"# + net,
        #"\bsrcset\s*=\s*["'][^"'>]*?"# + net,
        // Pictures and symbols in an SVG, scripts named by href.
        #"<(?:image|use|script|feImage)\b[^>]*?\bhref\s*=\s*["']?\s*"# + net,
        // Style sheets.
        #"@import\s+["']\s*"# + net,
        #"\burl\(\s*["']?\s*"# + net,
        // Modules: import … from, import(…), an import map.
        module + net,
        #"<script\b[^>]*\bimportmap\b[^>]*>[^<]*?["']"# + net,
        // Asked for by a script at once, by its full address.
        #"\b(?:fetch|importScripts|WebSocket|EventSource)\(\s*["'`]"# + net,
    ].map(regex)

    private static let relative = regex(#"((?:\b(?:src|poster|data|href)\s*=\s*["']?|@import\s+["']|\burl\(\s*["']?|"# + module + #")\s*)//(?=[^/\s])"#)
    private static let link = regex(#"<link\b[^>]*>"#), comment = regex(#"<!--.*?-->"#)
    private static let loads = regex(#"\brel\s*=\s*["']?[^"'>]*\b(?:stylesheet|icon|preload|modulepreload|manifest)\b"#)
    private static let address = regex(#"\bhref\s*=\s*["']?\s*"# + net)

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // Written here, tried by every test of this file.
        try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators])
    }
    // l10n-scan: on

    /// `<link>` loads something only by some of its kinds: `rel=canonical` names an address and loads nothing.
    private static func sheet(_ text: String) -> Bool {
        link.matches(in: text, range: NSRange(text.startIndex..., in: text)).contains { m in
            loads.firstMatch(in: text, range: m.range) != nil && address.firstMatch(in: text, range: m.range) != nil
        }
    }

    private static func plain(_ html: String) -> String {
        guard html.contains("<!--") else { return html }
        return comment.stringByReplacingMatches(in: html, range: NSRange(html.startIndex..., in: html), withTemplate: "")
    }
}

/// Where a step out of a page in the card leads. The card shows one file: a page never goes anywhere by itself, and what a
/// person clicks opens where its kind belongs.
enum PageStep: Equatable, Sendable {
    /// In place: the page itself, one of its anchors, a frame's content.
    case stay
    case nothing
    /// Another file on this Mac, in the card.
    case show(URL)
    case browser(URL)

    /// `clicked`: a real click or key press on a link with this very address came just before. A script's `click()` looks
    /// like a click to WebKit (`navigationType`), so that alone is no proof.
    static func to(_ url: URL, from page: URL, clicked: Bool, inFrame: Bool, network: Bool) -> PageStep {
        // l10n-scan: off (schemes, not UI)
        switch url.scheme?.lowercased() {
        case "http", "https":
            if clicked { return .browser(url) }
            return inFrame && network ? .stay : .nothing
        case "file":
            // `//host/x` in a page read from a file is `file://host/x`: another computer, not this Mac.
            guard (url.host(percentEncoded: false) ?? "").isEmpty else { return .nothing }
            if inFrame || url.standardizedFileURL.path == page.standardizedFileURL.path { return .stay }
            return clicked && FileManager.default.fileExists(atPath: url.path) ? .show(url) : .nothing
        case "about", "data", "blob":
            return inFrame ? .stay : .nothing
        default:
            return .nothing
        }
        // l10n-scan: on
    }
}
