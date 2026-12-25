import AccountKit
import AccountViewKit
import AppKit
import ScreenCaptureKit

// How the accounts panel's height moves, measured on the real screen (fix/panel-motion): the panel over a white backdrop of
// its own, a card opened, closed and opened again halfway, another opened as it closes, the history turned to, an entry
// coming in, its foot asking and answered, and back, an account coming, and the panel closed on the way, while
// ScreenCaptureKit hands over every frame the window server shows of these two windows and of nothing else. In each frame:
// the panel's visible bottom edge, and small coloured marks on the page's last part (magenta), on the card under the ones
// that open (green) and on the header (blue). The edge and the parts belong together when the distance between them stays
// what it is at rest (while the pages turn, their own parts stand still and the edge comes to the new page's foot).
// Nothing takes the keyboard, nothing activates, both windows let the clicks through; the caller holds the shared screen
// lock (about 14 s). Needs the Screen Recording permission and never asks for it.
//
//   accounts-demo motion <dir> [--accounts 2…6] [--transparency] [--theme dark] [--pictures]
//
// `--transparency`: Reduce Transparency's solid panel (the sharpest edge to measure). `--pictures`: the frames too, as PNG.

@MainActor
final class MotionShots {
    private let dir: String
    private let transparency: Bool, pictures: Bool
    private let service: AccountService
    private let recorder: MotionRecorder
    private var backdrop: NSPanel?
    private var controller: AccountsPanelController?

    init(dir: String, service: AccountService, transparency: Bool, pictures: Bool) {
        self.dir = dir
        self.service = service
        self.transparency = transparency
        self.pictures = pictures
        recorder = MotionRecorder(pictures: pictures)
    }

    func start() {
        guard CGPreflightScreenCaptureAccess() else {
            log("motion: no Screen Recording permission")
            exit(2)
        }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        Task {
            do { try await run() } catch { log("motion: \(error)") }
            controller?.close(animated: false)
            backdrop?.orderOut(nil)
            for line in recorder.report(to: dir) { print(line) }
            exit(0)
        }
    }

    private func run() async throws {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        guard let screen = NSScreen.screens.first else { return }
        let view = AccountsPanelView(service: service, theme: .dark)
        view.now = { now }
        view.onOpenRules = {}
        view.setDisplayOptions(contrast: false, transparency: transparency, motion: false)
        view.frame = NSRect(x: 0, y: 0, width: AccountsPanelView.width, height: 10)
        view.refresh(animated: false)
        let panel = AccountsPanelController(view: view)
        controller = panel
        let v = screen.visibleFrame
        // As tall as the screen has room for: the panel's edge must not leave it.
        let frame = NSRect(x: (v.midX - 286).rounded(), y: v.minY, width: 572, height: v.height)
        let backdrop = backdropPanel()
        self.backdrop = backdrop
        backdrop.backgroundColor = .white
        backdrop.setFrame(frame, display: true)
        backdrop.orderFrontRegardless()
        panel.open(at: NSRect(x: frame.midX - 1, y: frame.maxY - 4, width: 2, height: 0), screen: screen, takesKey: false)
        guard let window = panel.windowForTesting else { return }
        window.ignoresMouseEvents = true
        mark(view)
        try await Task.sleep(for: .seconds(0.9))
        // Without pictures only a strip along the panel's left side, where the marks are: more frames come through.
        let strip = NSRect(x: window.frame.minX + 10, y: frame.minY, width: 160, height: frame.height)
        try await recorder.start(windows: [window, backdrop], region: pictures ? frame : strip, on: screen)
        try await Task.sleep(for: .seconds(0.3))
        let first = service.accounts[0].id, second = service.accounts[1].id
        func step(_ name: String, _ seconds: Double = 0.9, _ body: () -> Void) async throws {
            recorder.begin(name)
            body()
            try await Task.sleep(for: .seconds(seconds))
            if seconds > 0.5, view.motion.isRunning { log("motion: \(name): still asking for frames at rest") }
        }
        try await step("open") { view.toggleExpanded(second) }
        try await step("close") { view.toggleExpanded(second) }
        try await step("open, first half", 0.12) { view.toggleExpanded(second) }
        try await step("closed again") { view.toggleExpanded(second) }
        try await step("another opens") { view.toggleExpanded(first) }
        try await step("it closes, first half", 0.1) { view.toggleExpanded(first) }
        try await step("the second as it closes") { view.toggleExpanded(second) }
        try await step("history") {
            view.showPage(.history, animated: true)
            markFoot(view)
        }
        try await step("an entry comes") { service.recordForTesting(.rescuedLogin, at: now.addingTimeInterval(-5)) }
        try await step("history asks") {
            view.askToClearHistory(animated: true)
            markFoot(view)
        }
        try await step("history answered") { _ = view.goBack() }
        try await step("back") { view.showPage(.accounts, animated: true) }
        try await step("an account comes") {
            var state = service.state
            // l10n-scan: off (made-up account)
            state.accounts.append(Account(id: AccountID("demo-new"), name: "New", identity: AccountIdentity(email: "new@studio.example")))
            // l10n-scan: on
            service.setStateForTesting(state)
        }
        try await step("closed on the way", 0.1) { view.toggleExpanded(second) }
        let ran = view.motion.isRunning
        panel.close(animated: false)
        if !ran || view.motion.isRunning { log("motion: closed on the way: asks for frames \(ran) before, \(view.motion.isRunning) after") }
        await recorder.stop()
    }

    /// The marks: on the lowest part of the accounts page, on the third card (the one under the card that opens) and on
    /// the header's first part.
    private func mark(_ view: AccountsPanelView) {
        let parts = markFoot(view)
        let cards = parts.filter { String(describing: type(of: $0)) == "PanelRowView" }.sorted { $0.frame.minY < $1.frame.minY }
        put(cards.count > 2 ? cards[2] : nil, NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1), x: 134)
        put(parts.min { $0.frame.minY < $1.frame.minY }, NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1), x: 18)
    }

    /// The mark on the lowest part of the page that shows (of the one that comes, while they turn), in the strip that is
    /// looked at.
    @discardableResult
    private func markFoot(_ view: AccountsPanelView) -> [NSView] {
        view.layoutSubtreeIfNeeded()
        var pages: [[NSView]] = []
        func walk(_ v: NSView) {
            for s in v.subviews where !s.isHidden {
                if s is NSScroller { continue }
                if v is NSClipView { pages.append(s.subviews.filter { !$0.isHidden && !$0.frame.isEmpty }) } else { walk(s) }
            }
        }
        walk(view)
        let parts = view.page == .history ? pages.last ?? [] : pages.first ?? []
        // (A label's lines are as wide as they need; the foot's buttons are what goes with the edge.)
        put(parts.filter { !($0 is NSTextField) }.max { ($0.frame.maxY, -$0.frame.minX) < ($1.frame.maxY, -$1.frame.minX) }, NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1), x: 76)
        return parts
    }

    /// `x`: in the page, wherever the part begins.
    private func put(_ part: NSView?, _ colour: NSColor, x: CGFloat) {
        guard let part, let layer = part.layer, layer.sublayers?.contains(where: { $0.name == "mark" }) != true else { return }
        let m = CALayer()
        m.name = "mark"
        m.backgroundColor = colour.cgColor
        m.frame = CGRect(x: x - part.frame.minX, y: 8, width: 8, height: 8)
        m.zPosition = 100
        layer.addSublayer(m)
    }
}

/// Every frame of the two windows, looked at as it comes.
final class MotionRecorder: NSObject, SCStreamOutput, @unchecked Sendable {
    /// Places in points from the region's top; nil: not in sight.
    struct Frame {
        var step: Int, time: Double
        var edge: Double?, foot: Double?, card: Double?, header: Double?
        var picture: CGImage?
    }

    private let queue = DispatchQueue(label: "accounts-demo.motion")
    private let pictures: Bool
    private var frames: [Frame] = []
    private var steps: [(name: String, at: Double)] = []
    private var stream: SCStream?

    init(pictures: Bool) { self.pictures = pictures }

    @MainActor
    func start(windows: [NSWindow], region: NSRect, on screen: NSScreen) async throws {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let ours = content.windows.filter { w in windows.contains { $0.windowNumber == Int(w.windowID) } }
        guard ours.count == windows.count, let display = content.displays.first(where: { $0.frame.origin == .zero }) else { return log("motion: windows not found") }
        let c = SCStreamConfiguration()
        c.sourceRect = CGRect(x: region.minX, y: screen.frame.maxY - region.maxY, width: region.width, height: region.height)
        c.width = Int(region.width * 2)
        c.height = Int(region.height * 2)
        c.minimumFrameInterval = CMTime(value: 1, timescale: 120)
        c.queueDepth = 8
        c.showsCursor = false
        c.pixelFormat = kCVPixelFormatType_32BGRA
        let s = SCStream(filter: SCContentFilter(display: display, including: ours), configuration: c, delegate: nil)
        try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        try await s.startCapture()
        stream = s
    }

    func stop() async { try? await stream?.stopCapture() }

    func begin(_ name: String) {
        let at = CACurrentMediaTime()
        queue.sync { steps.append((name, at)) }
    }

    func stream(_: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of _: SCStreamOutputType) {
        guard let info = (CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]])?.first,
              (info[.status] as? Int).flatMap(SCFrameStatus.init(rawValue:)) == .complete, let shown = info[.displayTime] as? UInt64,
              let buffer = sample.imageBuffer else { return }
        var base = mach_timebase_info_data_t()
        mach_timebase_info(&base)
        let time = Double(shown) * Double(base.numer) / Double(base.denom) / 1e9
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let bytes = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self), !steps.isEmpty else { return }
        let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer), row = CVPixelBufferGetBytesPerRow(buffer)
        func pixel(_ x: Int, _ y: Int) -> (r: Int, g: Int, b: Int) {
            let p = bytes + y * row + x * 4
            return (Int(p[2]), Int(p[1]), Int(p[0]))
        }
        var frame = Frame(step: steps.count - 1, time: time)
        // The edge: from below, the first row that is dark (the panel's dark glass; its shadow on white is lighter).
        let middle = w / 2
        for y in stride(from: h - 1, to: 0, by: -1) {
            let p = pixel(middle, y)
            if p.r + p.g + p.b < 450 {
                frame.edge = Double(y + 1) / 2
                break
            }
        }
        /// The top of a mark, wherever it is in the width (the pages slide sideways).
        func find(_ isIt: ((r: Int, g: Int, b: Int)) -> Bool) -> Double? {
            for y in stride(from: 4, to: h, by: 8) {
                for x in stride(from: 4, to: w, by: 8) where isIt(pixel(x, y)) {
                    var top = y
                    while top > 0, isIt(pixel(x, top - 1)) { top -= 1 }
                    return Double(top) / 2
                }
            }
            return nil
        }
        frame.foot = find { $0.r > 190 && $0.g < 90 && $0.b > 190 }
        frame.card = find { $0.g > 190 && $0.r < 150 && $0.b < 130 }
        frame.header = find { $0.b > 190 && $0.r < 90 && $0.g < 90 }
        if pictures, frames.filter({ $0.step == frame.step }).count < 64 { frame.picture = half(bytes, w, h, row) }
        frames.append(frame)
    }

    /// The frame at one pixel per point.
    private func half(_ bytes: UnsafeMutablePointer<UInt8>, _ w: Int, _ h: Int, _ row: Int) -> CGImage? {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!, info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let whole = CGContext(data: bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: row, space: space, bitmapInfo: info)?.makeImage(),
              let small = CGContext(data: nil, width: w / 2, height: h / 2, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info) else { return nil }
        small.interpolationQuality = .medium
        small.draw(whole, in: CGRect(x: 0, y: 0, width: w / 2, height: h / 2))
        return small.makeImage()
    }

    /// Per step: how far the distance from the edge to the page's last part strayed from what it is at rest, the same for
    /// the card and that last part (they move on one spring too), how far the header strayed, and the frames the screen
    /// went without while something moved. Every frame goes into `frames.csv`.
    @MainActor
    func report(to dir: String) -> [String] {
        let (frames, steps) = queue.sync { (self.frames, self.steps) }
        var csv = "step,ms,edge,foot,card,header\n", out: [String] = []
        func text(_ d: Double?) -> String { d.map { String(format: "%.1f", $0) } ?? "" }
        for (i, step) in steps.enumerated() {
            let mine = frames.filter { $0.step == i }
            for (n, f) in mine.enumerated() {
                csv += "\(step.name.replacingOccurrences(of: ",", with: "")),\(String(format: "%.1f", (f.time - step.at) * 1000)),\(text(f.edge)),\(text(f.foot)),\(text(f.card)),\(text(f.header))\n"
                if let p = f.picture { write(p, to: "\(dir)/\(i)-\(step.name.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: ",", with: ""))-\(String(format: "%02d", n)).png") }
            }
            guard let rest = frames.last(where: { $0.step == (step.name.hasSuffix("half") || step.name == "closed on the way" ? i - 1 : i) }) else { continue }
            func strayed(_ a: (Frame) -> Double?, _ b: (Frame) -> Double?) -> String {
                guard let ra = a(rest), let rb = b(rest) else { return "-" }
                let errors = mine.compactMap { f -> Double? in a(f).flatMap { x in b(f).map { x - $0 - (ra - rb) } } }
                guard let low = errors.min(), let high = errors.max() else { return "-" }
                return String(format: "%+.1f … %+.1f", low, high)
            }
            // Frames in which the edge or a part stands elsewhere than in the one before.
            var moving: [Double] = [], jump = 0.0, last: Frame?
            for f in mine {
                if let l = last, f.edge != l.edge || f.foot != l.foot || f.card != l.card {
                    moving.append(f.time)
                    if let a = f.edge, let b = l.edge { jump = max(jump, abs(a - b)) }
                }
                last = f
            }
            let gaps = zip(moving.dropFirst(), moving).map { ($0 - $1) * 1000 }
            let missed = gaps.filter { $0 < 60 }.map { max(0, Int(($0 / (1000 / 120)).rounded()) - 1) }.reduce(0, +)
            out.append("\(step.name): \(mine.count) frames, \(moving.count) moving, \(missed) missed, longest \(String(format: "%.1f", gaps.filter { $0 < 60 }.max() ?? 0)) ms; "
                + "edge steps at most \(String(format: "%.1f", jump)) pt; edge − last part \(strayed({ $0.edge }, { $0.foot })); card − last part \(strayed({ $0.card }, { $0.foot })); "
                + "header \(strayed({ $0.header }, { _ in 0 }))")
        }
        try? csv.write(toFile: "\(dir)/frames.csv", atomically: true, encoding: .utf8)
        return out
    }
}
