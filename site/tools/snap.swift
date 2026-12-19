// Pictures of the built site without a screen, a browser or the network.
//
//   swiftc -O tools/snap.swift -o /tmp/snap && /tmp/snap --root dist --path /tr/ --width 1440 --out tr.png
//
// Options: --root DIR (built site) | --file PATH (a single local HTML file instead)
//          --path /x/ --width W --height H --full (whole page) --dark | --light (system appearance)
//          --query "motion=reduce&theme=light" --wait SECONDS --eval JS (run before the picture) --after SECONDS
//          --before JS (runs at document start, before the page's own scripts)
//          --test FILE (no picture: runs FILE as the body of an async function and prints "test: <what it returns>")
//
// The page is served from DIR through a custom URL scheme, every http(s) request is blocked, and the web view
// sits in a borderless window far outside every display that is never made key.
import AppKit
import WebKit

setvbuf(stdout, nil, _IOLBF, 0)
let args = CommandLine.arguments
func option(_ name: String) -> String? { args.firstIndex(of: name).flatMap { args.dropFirst($0 + 1).first } }
func number(_ name: String, _ fallback: Double) -> Double { option(name).flatMap(Double.init) ?? fallback }

let root = option("--root").map { URL(fileURLWithPath: $0).standardizedFileURL }
let file = option("--file").map { URL(fileURLWithPath: $0).standardizedFileURL }
let path = option("--path") ?? "/"
let width = number("--width", 1440), height = number("--height", 900)
let out = option("--out") ?? "snap.png"
let full = args.contains("--full")
let wait = number("--wait", 2.5), after = number("--after", 1.2)

final class Files: NSObject, WKURLSchemeHandler {
    let root: URL
    init(root: URL) { self.root = root }
    func webView(_: WKWebView, start task: any WKURLSchemeTask) {
        var rel = task.request.url?.path(percentEncoded: false) ?? "/"
        if rel.hasSuffix("/") { rel += "index.html" }
        var url = root.appendingPathComponent(String(rel.dropFirst())).standardizedFileURL
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue { url.appendPathComponent("index.html") }
        guard url.path.hasPrefix(root.path), let data = try? Data(contentsOf: url) else {
            task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: [:])!)
            task.didReceive(Data())
            task.didFinish()
            return
        }
        let types = ["html": "text/html", "css": "text/css", "js": "text/javascript", "svg": "image/svg+xml", "png": "image/png",
                     "jpg": "image/jpeg", "webp": "image/webp", "json": "application/json", "txt": "text/plain", "xml": "application/xml"]
        let type = types[url.pathExtension.lowercased()] ?? "application/octet-stream"
        task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: 200, httpVersion: "HTTP/1.1",
                                        headerFields: ["Content-Type": type + (type.hasPrefix("text") ? "; charset=utf-8" : "")])!)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_: WKWebView, stop _: any WKURLSchemeTask) {}
}

@MainActor
final class Shooter: NSObject, WKNavigationDelegate {
    let window: NSWindow
    let view: WKWebView
    var done = false

    override init() {
        let config = WKWebViewConfiguration()
        if let root { config.setURLSchemeHandler(Files(root: root), forURLScheme: "zsite") }
        config.websiteDataStore = .nonPersistent()
        view = WKWebView(frame: NSRect(x: 0, y: 0, width: width, height: height), configuration: config)
        window = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: width, height: height), styleMask: [.borderless], backing: .buffered, defer: false)
        super.init()
        if args.contains("--light") { view.appearance = NSAppearance(named: .aqua) }
        if args.contains("--dark") { view.appearance = NSAppearance(named: .darkAqua) }
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.navigationDelegate = self
        if let before = option("--before") {
            config.userContentController.addUserScript(WKUserScript(source: before, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
    }

    func start() {
        // No network: block every http(s) load before anything starts.
        let rules = #"[{"trigger":{"url-filter":"^https?://"},"action":{"type":"block"}}]"#
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "zembil-snap-offline", encodedContentRuleList: rules) { list, error in
            MainActor.assumeIsolated {
                guard let list else { print("rules failed: \(String(describing: error))"); exit(2) }
                self.view.configuration.userContentController.add(list)
                self.window.orderBack(nil)
                let query = option("--query").map { "?" + $0 } ?? ""
                if let file {
                    self.view.loadFileURL(URL(string: file.absoluteString + query) ?? file, allowingReadAccessTo: file.deletingLastPathComponent())
                } else {
                    self.view.load(URLRequest(url: URL(string: "zsite://site" + path + query)!))
                }
            }
        }
    }

    nonisolated func webView(_: WKWebView, didFinish _: WKNavigation!) {
        MainActor.assumeIsolated {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { self.prepare() }
        }
    }

    nonisolated func webView(_: WKWebView, didFail _: WKNavigation!, withError error: any Error) {
        print("failed: \(error)"); exit(3)
    }

    nonisolated func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError error: any Error) {
        print("failed: \(error)"); exit(3)
    }

    func prepare() {
        if let test = option("--test") { return run(test) }
        let script = option("--eval") ?? ""
        view.evaluateJavaScript(script.isEmpty ? "0" : script) { result, error in
            MainActor.assumeIsolated {
                if let error { print("eval: \(error)") }
                if let text = result as? String { print("eval: \(text)") }
                DispatchQueue.main.asyncAfter(deadline: .now() + (script.isEmpty ? 0 : after)) { self.measure() }
            }
        }
    }

    /// Behaviour tests: the file is the body of an async function; whatever it returns is printed.
    func run(_ path: String) {
        guard let body = try? String(contentsOfFile: path, encoding: .utf8) else { print("test: cannot read \(path)"); exit(7) }
        view.callAsyncJavaScript(body, arguments: [:], in: nil, in: .page) { result in
            MainActor.assumeIsolated {
                switch result {
                case .success(let value): print("test: \(value as? String ?? "\(value)")")
                case .failure(let error): print("test: error \(error)"); exit(7)
                }
                self.window.orderOut(nil)
                exit(0)
            }
        }
    }

    func measure() {
        guard full else {
            // One screen: a scroll by a pixel and back first, or the off-screen web view may leave a picture that was
            // just decoded (the trailer's poster at the top of the homepage) unpainted.
            let nudge = "var y=scrollY;scrollTo({top:y+1,behavior:'instant'});scrollTo({top:y,behavior:'instant'});0"
            view.evaluateJavaScript(nudge) { _, _ in
                MainActor.assumeIsolated { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.shoot() } }
            }
            return
        }
        // WebKit does not paint very tall views in one piece, so the whole page is shot one screen at a time
        // and the pieces are put together. The fixed header and the aurora are pinned to the top of the page for this.
        let pin = "var s=document.createElement('style');s.textContent='.top{position:absolute!important}.aurora{position:absolute!important;height:100vh!important}';document.head.append(s);"
        view.evaluateJavaScript(pin + "Math.ceil(document.documentElement.scrollHeight)") { result, _ in
            MainActor.assumeIsolated {
                let total = min((result as? Double) ?? height, 30000)
                self.tiles(total: total, at: 0, pieces: [])
            }
        }
    }

    func tiles(total: Double, at y: Double, pieces: [(Double, NSBitmapImageRep)]) {
        guard y < total else { return stitch(total: total, pieces: pieces) }
        view.evaluateJavaScript("scrollTo({top:\(y),behavior:'instant'});scrollY") { result, _ in
            MainActor.assumeIsolated {
                let top = (result as? Double) ?? y
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.grab { rep in self.tiles(total: total, at: y + height, pieces: pieces + [(top, rep)]) }
                }
            }
        }
    }

    func grab(_ done: @escaping (NSBitmapImageRep) -> Void) {
        let config = WKSnapshotConfiguration()
        config.rect = view.bounds
        config.afterScreenUpdates = true
        view.takeSnapshot(with: config) { image, error in
            MainActor.assumeIsolated {
                guard let image, let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else {
                    print("snapshot failed: \(String(describing: error))"); exit(4)
                }
                done(rep)
            }
        }
    }

    func stitch(total: Double, pieces: [(Double, NSBitmapImageRep)]) {
        guard let first = pieces.first?.1 else { exit(4) }
        let scale = Double(first.pixelsWide) / width
        // The page ends where the last piece ends, even if scrollHeight said a little more.
        let end = min(total, (pieces.map { $0.0 }.max() ?? 0) + height)
        let w = first.pixelsWide, h = Int((end * scale).rounded())
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { exit(4) }
        for (top, rep) in pieces {
            guard let cg = rep.cgImage else { continue }
            let y = Double(h) - top * scale - Double(cg.height)
            ctx.draw(cg, in: CGRect(x: 0, y: y, width: Double(cg.width), height: Double(cg.height)))
        }
        guard let image = ctx.makeImage() else { exit(4) }
        write(NSBitmapImageRep(cgImage: image))
    }

    func shoot() {
        grab { rep in self.write(rep) }
    }

    func write(_ rep: NSBitmapImageRep) {
        guard let png = rep.representation(using: .png, properties: [:]) else { print("encode failed"); exit(4) }
        do { try png.write(to: URL(fileURLWithPath: out)) } catch { print("write failed: \(error)"); exit(5) }
        print("wrote \(out) \(Int(rep.pixelsWide))x\(Int(rep.pixelsHigh))")
        window.orderOut(nil)
        exit(0)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let shooter = MainActor.assumeIsolated { Shooter() }
MainActor.assumeIsolated { shooter.start() }
DispatchQueue.main.asyncAfter(deadline: .now() + 150) { print("timed out"); exit(6) }
app.run()
