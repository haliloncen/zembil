import AppKit
import MarkdownKit
import QuickLookThumbnailing
import SwiftHighlight
import UniformTypeIdentifiers
import WebKit

/// A Markdown file as a page of the card's own (`PageBody`). Drawn here and not by Quick Look: an extension draws in another
/// process, and what lies over such a view gets no wheel and hands none on (docs/v2/smartcard.md, "Markdown").
struct MarkdownPage: Equatable, Sendable {
    /// A longer text opens as Source. Two megabytes are a thick book; more would keep WebKit busy for seconds, and a file
    /// made to do so fills the memory.
    static let limit = 2 << 20

    /// The body, for a page or for the page that is there.
    var body: String
    /// The files its pictures may ask for, by address (`PictureShelf`).
    var pictures: [String: URL]
    /// Pictures on other computers stand in it as their words.
    var refersToInternet: Bool
    var encoding: TextFile.Encoding

    nonisolated static func attempt(_ url: URL, online: Bool) async -> Result<MarkdownPage, TextFile.Problem> {
        Result { () throws(TextFile.Problem) in try draw(url, online: online) }
    }

    private nonisolated static func draw(_ url: URL, online: Bool) throws(TextFile.Problem) -> MarkdownPage {
        let file = try TextFile.read(url, limit: limit).file
        var pictures: [String: URL] = [:], refers = false, spans = CodeSpans()
        let body = Markdown.html(file.text, picture: { source in
            // l10n-scan: off (schemes, not UI)
            if source.hasPrefix("data:image/") { return source }
            // `//host/x` would be another computer's file here; from a server it is the web.
            let web = source.hasPrefix("//") ? "https:" + source : source
            if ["http", "https"].contains(URL(string: web)?.scheme?.lowercased()) {
                refers = true
                return online ? web : nil
            }
            // l10n-scan: on
            guard let (address, picture) = PictureShelf.place(source, beside: url) else { return nil }
            pictures[address] = picture
            return address
        }, code: { spans.html($0, label: $1) })
        return MarkdownPage(body: body, pictures: pictures, refersToInternet: refers, encoding: file.encoding)
    }

    // l10n-scan: off (a page, not UI)
    /// The whole page. It says itself what it may do, besides what `PageBody` allows: no script, no style but ours, no
    /// address but the pictures'.
    static func whole(_ body: String, title: String, css: String, online: Bool) -> String {
        let nonce = UUID().uuidString
        let rules = "default-src 'none'; img-src \(PictureShelf.scheme): data:\(online ? " https: http:" : ""); style-src 'nonce-\(nonce)'; base-uri 'none'; form-action 'none'"
        return """
        <!DOCTYPE html><html><head><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="\(rules)">\
        <meta name="referrer" content="no-referrer"><title>\(Markdown.escape(title))</title><style nonce="\(nonce)">\(css)</style></head><body><main>\(body)</main></body></html>
        """
    }

    /// The card's colours and fonts: the paper and the ink of the terminal, its 16 colours for links, alerts and code, the
    /// system's font for words and the theme's for code.
    @MainActor static func css(_ style: CardStyle) -> String {
        let theme = style.theme, paper = theme.background, ink = theme.foreground
        func hex(_ c: UInt32) -> String { "#" + String(c + 0x100_0000, radix: 16).suffix(6) }
        func mix(_ t: Double) -> UInt32 { CardTheme.mix(paper, ink, t) }
        // Small text in a theme's colour is readable on the paper: 4.5, more than the 3 the terminal asks for.
        func text(_ i: Int) -> String { hex(CardTheme.lifted(theme.ansi[i], on: paper, towards: ink, ratio: style.contrast ? 7 : 4.5)) }
        let block = mix(style.dark ? 0.065 : 0.05), rule = hex(mix(style.contrast ? 0.5 : 0.17))
        let quiet = hex(CardTheme.lifted(mix(0.62), on: paper, towards: ink, ratio: style.contrast ? 7 : 4.5))
        let code = CardTheme.readable(theme.ansi, on: block, towards: ink).enumerated().map { ".c\($0.offset){color:\(hex($0.element))}" }.joined()
        let family = theme.fontFamily.filter { $0.isLetter || $0.isNumber || " -_.".contains($0) }
        let size = theme.fontSize, mono = "\"\(family)\",ui-monospace,monospace"
        return """
        :root{color-scheme:\(style.dark ? "dark" : "light")}
        html{background:\(hex(paper))}
        body{margin:0;color:\(hex(ink));font:\(size + 1)px/1.6 system-ui;overflow-wrap:break-word}
        main{max-width:660px;margin:0 auto;padding:16px 22px 28px}
        main>:first-child{margin-top:0}main>:last-child{margin-bottom:0}
        ::selection{background:\(hex(theme.ansi[4]))\(style.dark ? "57" : "3d")}
        h1,h2,h3,h4,h5,h6{margin:1.5em 0 .5em;font-weight:650;line-height:1.3;text-wrap:balance}
        h1{font-size:1.6em}h2{font-size:1.32em}h3{font-size:1.14em}h4,h5,h6{font-size:1em}h5,h6{color:\(quiet)}
        p,ul,ol,dl,pre,blockquote,details,.wide,.front,.alert{margin:0 0 .85em}
        ul,ol{padding-left:1.7em}li{margin:.2em 0}li>ul,li>ol{margin:.2em 0}li>p{margin:0 0 .5em}
        a{color:\(text(4));text-decoration:\(style.contrast ? "underline" : "none")}a:hover{text-decoration:underline}
        hr{height:1px;border:0;background:\(rule);margin:1.6em 0}
        blockquote{padding:0 0 0 1em;color:\(quiet);border-left:3px solid \(rule)}blockquote>:last-child{margin-bottom:0}
        code,pre,kbd,samp{font-family:\(mono);font-size:\(size)px;font-variant-ligatures:none;font-feature-settings:"calt" 0}
        code,samp{font-size:.9em;padding:.12em .35em;border-radius:5px;background:\(hex(block))}
        pre{padding:10px 13px;border-radius:9px;background:\(hex(block));overflow-x:auto;line-height:1.5;tab-size:4\(style.contrast ? ";border:1px solid \(rule)" : "")}
        pre code{font-size:\(size - 0.5)px;padding:0;background:none}
        \(code)
        kbd{font-size:.85em;padding:.1em .4em;border:1px solid \(rule);border-bottom-width:2px;border-radius:5px}
        mark{color:inherit;background:\(hex(theme.ansi[3]))40}
        code,samp,kbd,mark{-webkit-box-decoration-break:clone;box-decoration-break:clone}
        sup,sub{line-height:0;font-size:.78em}
        img{max-width:100%;object-fit:contain}img[width][height]{height:auto}
        .picture{display:inline-block;max-width:100%;box-sizing:border-box;padding:.05em .55em;border:1px dashed \(hex(mix(style.contrast ? 0.6 : 0.32)));border-radius:6px;color:\(quiet);font-size:.92em}
        .wide{overflow-x:auto}
        table{border-spacing:0;font-size:.95em;font-variant-numeric:tabular-nums}
        .wide:not(.own)>table{width:max-content;max-width:max(100%,46em)}
        th,td{padding:.4em .9em .4em 0;border-bottom:1px solid \(rule);text-align:left;vertical-align:top;min-width:3em}
        th[align=center],td[align=center]{text-align:center}th[align=right],td[align=right]{text-align:right;white-space:nowrap}
        th{font-weight:600;color:\(quiet);white-space:nowrap}tbody tr:last-child>*{border-bottom:0}
        .front{width:100%;box-sizing:border-box;padding:5px 13px;border-radius:9px;background:\(hex(block));font-size:.88em}
        .front th{width:1%;font-weight:500;padding-right:1.4em}.front td{overflow-wrap:anywhere}
        .front+:is(h1,h2,h3){margin-top:1em}
        .task{list-style:none}
        .task>input+p{display:inline}
        .task>input{appearance:none;box-sizing:border-box;width:1em;height:1em;margin:0 .5em 0 -1.5em;border:1.5px solid \(quiet);border-radius:.3em;vertical-align:-.13em;position:relative}
        .task>input:checked{background:\(text(2));border-color:\(text(2))}
        .task>input:checked:after{content:"";position:absolute;left:.2em;top:.02em;width:.2em;height:.42em;border:solid \(hex(paper));border-width:0 .14em .14em 0;transform:rotate(43deg)}
        .alert{padding:.6em .95em;border-left:3px solid var(--tone);border-radius:3px 9px 9px 3px;background:color-mix(in srgb,var(--tone) 9%,transparent)}
        .alert>.title{margin:0 0 .25em;font-weight:600;color:var(--tone)}.alert>:last-child{margin-bottom:0}
        .note{--tone:\(text(4))}.tip{--tone:\(text(2))}.important{--tone:\(text(5))}.warning{--tone:\(text(3))}.caution{--tone:\(text(1))}
        .notes{margin-top:2em;padding-top:.9em;border-top:1px solid \(rule);color:\(quiet);font-size:.9em}
        summary{margin-bottom:.3em;cursor:default}
        @media(max-width:430px){main{padding:13px 15px 22px}}
        """
    }
    // l10n-scan: on
}

/// Code blocks in the colours of the code view, as classes: `c5` is the terminal's fifth colour, and the style sheet says
/// which that is, so another theme draws nothing again.
struct CodeSpans {
    /// What one page colours. The rest of a text that is all code stays in the ink.
    private var left = 384 << 10
    private var colours: [UInt32: Int?] = [:]

    mutating func html(_ code: String, label: String) -> String? {
        guard !label.isEmpty, let language = LanguageRegistry.shared.language(named: label) else { return nil }
        let length = code.utf8.count
        guard length <= left, code.utf8.split(separator: 10).allSatisfy({ $0.count <= CodeTextView.longestColouredLine }) else { return nil }
        left -= length
        let bytes = Array(code.utf8)
        var out = "", at = 0
        out.reserveCapacity(length * 2)
        func write(_ range: Range<Int>, _ colour: Int?) {
            guard !range.isEmpty else { return }
            let text = Markdown.escape(String(decoding: bytes[range], as: UTF8.self))
            // l10n-scan: off (HTML, not UI)
            out += colour.map { "<span class=\"c\($0)\">\(text)</span>" } ?? text
            // l10n-scan: on
        }
        for token in language.tokenize(code) where token.range.lowerBound >= at {
            write(at ..< token.range.lowerBound, nil)
            let colour = colours[token.scope.id] ?? CodeColors.index(of: token.scope)
            colours[token.scope.id] = colour
            write(token.range, colour)
            at = token.range.upperBound
        }
        write(at ..< bytes.count, nil)
        return out
    }
}

/// Hands a Markdown page the picture files its text names, and nothing else. WebKit's own way would let the page's process
/// read the whole folder.
@MainActor
final class PictureShelf: NSObject, WKURLSchemeHandler {
    // l10n-scan: off (a scheme, not UI)
    nonisolated static let scheme = "zembil-picture"
    // l10n-scan: on
    private nonisolated static let limit = 64 << 20

    var files: [String: URL] = [:]
    private var reading: [ObjectIdentifier: Task<Void, Never>] = [:]

    /// The address a picture gets in the page, and its file: one on this Mac that is there and is a picture. The time of its
    /// last change is in the address, so a picture drawn anew shows anew.
    nonisolated static func place(_ source: String, beside page: URL) -> (address: String, file: URL)? {
        guard let url = URL(string: source, relativeTo: page)?.absoluteURL, url.isFileURL, (url.host(percentEncoded: false) ?? "").isEmpty,
              UTType(filenameExtension: url.pathExtension.lowercased())?.conforms(to: .image) == true else { return nil }
        let file = URL(fileURLWithPath: url.path)
        var info = stat()
        // A pipe or a device would never end.
        guard stat(file.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_size <= limit else { return nil }
        var address = URLComponents()
        address.scheme = scheme
        address.host = ""
        address.path = file.path
        address.query = "\(info.st_mtimespec.tv_sec).\(info.st_mtimespec.tv_nsec)"
        return address.string.map { ($0, file) }
    }

    func webView(_: WKWebView, start task: any WKURLSchemeTask) {
        let id = ObjectIdentifier(task)
        guard let url = task.request.url, let file = files[url.absoluteString] else {
            task.didFailWithError(URLError(.noPermissionsToReadFile))
            return
        }
        reading[id] = Task { [weak self] in
            let picture = await Self.read(file)
            // Stopped meanwhile: WebKit wants to hear nothing more.
            guard self?.reading.removeValue(forKey: id) != nil else { return }
            guard let (data, type) = picture else { task.didFailWithError(URLError(.cannotOpenFile)); return }
            task.didReceive(URLResponse(url: url, mimeType: type, expectedContentLength: data.count, textEncodingName: nil))
            task.didReceive(data)
            task.didFinish()
        }
    }

    func webView(_: WKWebView, stop task: any WKURLSchemeTask) { reading.removeValue(forKey: ObjectIdentifier(task))?.cancel() }

    /// The bytes as they are, where WebKit draws the kind in Lockdown Mode. It refuses the others (HEIC, AVIF, TIFF, BMP, ICO):
    /// the system draws those, in a process of its own like WebKit's, and they go in as PNG.
    private nonisolated static func read(_ file: URL) async -> (data: Data, type: String?)? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        // By the bytes: a photograph called .jpg may be a HEIC. An SVG is nothing to ImageIO.
        let kind = CGImageSourceCreateWithData(data as CFData, nil).flatMap(CGImageSourceGetType).flatMap { UTType($0 as String) }
        guard let kind, ![.png, .jpeg, .gif, .webP].contains(kind) else {
            return (data, (kind ?? UTType(filenameExtension: file.pathExtension.lowercased()))?.preferredMIMEType)
        }
        // In the picture's own points up to this; the text is at most 660 wide.
        let request = QLThumbnailGenerator.Request(fileAt: file, size: CGSize(width: 1024, height: 1024), scale: 2, representationTypes: .thumbnail)
        request.contentType = kind
        guard let picture = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).cgImage,
              let png = NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:]) else { return nil }
        return (png, UTType.png.preferredMIMEType)
    }
}
