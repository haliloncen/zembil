// What a small moving mark costs in WindowServer, by how it is moved, where it stands and what carries it.
// Run only under the screen lock: it shows one tiny click-through window per variant.
import AppKit
import AVFoundation
import Metal
import QuartzCore
import MarkKit

/// CPU seconds so far. `ps` is the only public way to see another user's process.
enum Usage {
    static func cumulative(pid: Int32) -> Double {
        let p = Process(), out = Pipe()
        p.executableURL = URL(fileURLWithPath: "/bin/ps")
        p.arguments = ["-o", "time=", "-p", "\(pid)"]
        p.standardOutput = out
        try? p.run()
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        return text.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ":").reduce(0) { $0 * 60 + (Double($1) ?? 0) }
    }

    static let windowServer: Int32 = {
        let p = Process(), out = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        p.arguments = ["-x", "WindowServer"]
        p.standardOutput = out
        try? p.run()
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        return Int32(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }()

    static var own: Double {
        var u = rusage()
        getrusage(RUSAGE_SELF, &u)
        return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6
    }
}

struct Sample {
    var server = 0.0, own = 0.0, frames = 0.0
}

/// Mean and standard error.
func stats(_ v: [Double]) -> (mean: Double, error: Double) {
    guard !v.isEmpty else { return (0, 0) }
    let m = v.reduce(0, +) / Double(v.count)
    guard v.count > 1 else { return (m, .nan) }
    return (m, (v.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(v.count - 1) / Double(v.count)).squareRoot())
}

@MainActor
final class CostLab: NSObject {
    static let names = ["shape-ca", "shape-ca15", "bitmap-ca", "bitmap-ca60", "bitmap-ca30", "bitmap-ca24", "link60", "link30", "link24", "link12", "timer4",
                        "strip60", "strip30", "swap60", "swap30", "surface60", "surface30", "conic-ca30", "opacity-ca", "opacity30", "scale-ca30", "apple", "metal60", "metal30", "video60", "video30"]

    let place: String, size: CGSize
    let screen: NSScreen
    private var panel: NSPanel!
    private let root = NSView()
    private var link: CADisplayLink?
    private var timer: Timer?
    private var onFrame: ((Double) -> Void)?
    private var frames = 0
    private var video: AVSampleBufferDisplayLayer?

    init(place: String) {
        self.place = place
        let notched = NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.screens[0]
        screen = place.hasPrefix("hp") ? (NSScreen.screens.first { $0.safeAreaInsets.top == 0 } ?? notched) : notched
        size = place.contains("wide") ? CGSize(width: 302, height: 32) : CGSize(width: 36, height: 32)
        super.init()
        let f = screen.frame
        let rightOfNotch = screen.auxiliaryTopRightArea?.minX ?? f.midX
        let origin: CGPoint = switch place {
        case "ear": CGPoint(x: rightOfNotch, y: f.maxY - 32)
        case "ear-wide", "ear-wide-clear", "ear-wide-clip-clear": CGPoint(x: f.midX - 151, y: f.maxY - 32)
        case "hp": CGPoint(x: f.midX, y: f.maxY - 32)
        case "hp-desk": CGPoint(x: f.midX + 200, y: f.minY + 220)
        default: CGPoint(x: f.midX + 200, y: f.minY + 220)
        }
        let p = NSPanel(contentRect: CGRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false
        p.isOpaque = !place.hasSuffix("clear")
        p.backgroundColor = p.isOpaque ? .black : .clear
        p.hasShadow = false
        p.hidesOnDeactivate = false
        p.ignoresMouseEvents = true
        p.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        root.wantsLayer = true
        root.layer?.backgroundColor = p.isOpaque ? .black : nil
        if place.contains("clip") {
            // The island as it is built: a big stage in a small window, a black shape, and the content in a rounded, masking layer.
            let outer = NSView(), shape = CAShapeLayer()
            outer.wantsLayer = true
            outer.layer?.masksToBounds = true
            shape.path = CGPath(roundedRect: CGRect(x: 0, y: 0, width: 302, height: 60), cornerWidth: 11, cornerHeight: 11, transform: nil)
            shape.fillColor = .black
            outer.layer?.addSublayer(shape)
            root.frame = CGRect(origin: .zero, size: size)
            root.layer?.masksToBounds = true
            root.layer?.cornerRadius = 11
            root.layer?.cornerCurve = .continuous
            outer.addSubview(root)
            p.contentView = outer
        } else { p.contentView = root }
        panel = p
    }

    /// A ring with a tail, turned by `turn` (0…1).
    nonisolated static func ring(_ turn: Double, pixels: Int, opaque: Bool = false) -> CGImage {
        let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: pixels * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        paint(c, turn, CGFloat(pixels), opaque: opaque)
        return c.makeImage()!
    }

    nonisolated static func paint(_ c: CGContext, _ turn: Double, _ s: CGFloat, opaque: Bool) {
        c.clear(CGRect(x: 0, y: 0, width: s, height: s))
        if opaque { c.setFillColor(.black); c.fill(CGRect(x: 0, y: 0, width: s, height: s)) }
        c.setLineWidth(s * 0.13)
        for i in 0..<48 {
            let a = -(turn + Double(i) / 48) * 2 * .pi
            c.setStrokeColor(CGColor(gray: 1, alpha: 1 - Double(i) / 48))
            c.addArc(center: CGPoint(x: s / 2, y: s / 2), radius: s * 0.36, startAngle: a, endAngle: a - 2 * .pi / 47, clockwise: true)
            c.strokePath()
        }
    }

    private func mark(_ layer: CALayer, side: CGFloat = 17) -> CALayer {
        layer.frame = CGRect(x: size.width - 18 - side / 2, y: (size.height - side) / 2, width: side, height: side)
        layer.contentsScale = screen.backingScaleFactor
        root.layer?.addSublayer(layer)
        return layer
    }

    private func spin(_ l: CALayer, _ key: String = "transform.rotation.z", fps: Float?, from: Double = 0, to: Double = 2 * .pi) {
        let a = CABasicAnimation(keyPath: key)
        a.fromValue = from
        a.toValue = to
        a.duration = 1.4
        a.repeatCount = .infinity
        if let fps { a.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps) }
        l.add(a, forKey: "x")
    }

    private func run(fps: Float, _ step: @escaping (Double) -> Void) {
        onFrame = step
        let l = root.displayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        frames += 1
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        onFrame?((l.targetTimestamp / 1.4).truncatingRemainder(dividingBy: 1))
        CATransaction.commit()
    }

    private var stepped: CALayer?
    private func hop() {
        frames += 1
        CATransaction.begin(); CATransaction.setDisableActions(true)
        stepped?.setAffineTransform(CGAffineTransform(rotationAngle: -Double(frames % 12) / 12 * 2 * .pi))
        CATransaction.commit()
    }

    private func clear() {
        link?.invalidate(); link = nil
        timer?.invalidate(); timer = nil
        onFrame = nil
        video?.sampleBufferRenderer.stopRequestingMediaData()
        video?.sampleBufferRenderer.flush(removingDisplayedImage: true, completionHandler: nil)
        video = nil
        root.subviews.forEach { $0.removeFromSuperview() }
        root.layer?.sublayers?.forEach { $0.removeFromSuperlayer() }
    }

    private static let film: [CGImage] = (0..<84).map { ring(Double($0) / 84, pixels: 34) }
    private static let opaqueFilm: [CGImage] = (0..<84).map { ring(Double($0) / 84, pixels: 34, opaque: true) }

    private static let surfaces: [IOSurface] = (0..<84).compactMap { i in
        guard let s = IOSurface(properties: [.width: 34, .height: 34, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA]) else { return nil }
        s.lock(options: [], seed: nil)
        if let c = CGContext(data: s.baseAddress, width: 34, height: 34, bitsPerComponent: 8, bytesPerRow: s.bytesPerRow, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                             bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) { paint(c, Double(i) / 84, 34, opaque: false) }
        s.unlock(options: [], seed: nil)
        return s
    }

    /// One wide bitmap with 42 turns side by side.
    private static let sheet: CGImage = {
        let c = CGContext(data: nil, width: 34 * 42, height: 34, bitsPerComponent: 8, bytesPerRow: 34 * 42 * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        for i in 0..<42 { c.draw(film[i * 2], in: CGRect(x: 34 * i, y: 0, width: 34, height: 34)) }
        return c.makeImage()!
    }()

    private static let sampleBuffers: [CVPixelBuffer] = (0..<84).compactMap { i in
        var b: CVPixelBuffer?
        CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary] as CFDictionary, &b)
        guard let b else { return nil }
        CVPixelBufferLockBaseAddress(b, [])
        if let c = CGContext(data: CVPixelBufferGetBaseAddress(b), width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b), space: CGColorSpace(name: CGColorSpace.sRGB)!,
                             bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) { paint(c, Double(i) / 84, 64, opaque: true) }
        CVPixelBufferUnlockBaseAddress(b, [])
        return b
    }

    private lazy var device = MTLCreateSystemDefaultDevice()
    private lazy var queue = device?.makeCommandQueue()

    static func prepare() { _ = (film, opaqueFilm, surfaces, sheet, sampleBuffers) }

    func start(_ name: String) {
        clear()
        let fps = Float(name.drop { !$0.isNumber })
        switch name {
        case "still": mark(CALayer()).contents = Self.film[0]
        case "shape-ca", "shape-ca15":
            let s = CAShapeLayer()
            _ = mark(s)
            s.path = CGPath(ellipseIn: CGRect(x: 2.4, y: 2.4, width: 12.2, height: 12.2), transform: nil)
            s.fillColor = nil; s.strokeColor = .white; s.lineWidth = 2.3; s.strokeEnd = 0.3; s.lineCap = .round
            spin(s, fps: nil)
            if name == "shape-ca15" { // the cap M0 tried
                let a = s.animation(forKey: "x")!.copy() as! CAAnimation
                a.preferredFrameRateRange = CAFrameRateRange(minimum: 10, maximum: 20, preferred: 15)
                s.add(a, forKey: "x")
            }
        case _ where name.hasPrefix("bitmap-ca"):
            let l = mark(CALayer()); l.contents = Self.film[0]; spin(l, fps: fps)
        case "conic-ca30":
            let l = mark(CALayer()); l.contents = Self.film[0]
            spin(l, fps: 30)
        case "opacity-ca":
            let l = mark(CALayer()); l.contents = Self.film[0]; spin(l, "opacity", fps: nil, from: 1, to: 0.4)
        case "scale-ca30":
            let l = mark(CALayer()); l.contents = Self.film[0]; spin(l, "transform.scale", fps: 30, from: 1, to: 0.7)
        case "opacity30":
            let l = mark(CALayer()); l.contents = Self.film[0]; run(fps: 30) { l.opacity = Float(0.7 + 0.3 * cos($0 * 2 * .pi)) }
        case _ where name.hasPrefix("link"):
            let l = mark(CALayer()); l.contents = Self.film[0]
            run(fps: fps!) { l.setAffineTransform(CGAffineTransform(rotationAngle: -$0 * 2 * .pi)) }
        case _ where name.hasPrefix("art"):
            // A new picture every frame, as the mark draws it.
            let l = mark(CALayer())
            run(fps: fps!) { l.contents = MarkSheet.working($0, pixels: 34) }
        case _ where name.hasPrefix("turn"):
            let l = mark(CALayer()); l.contents = Self.film[0]
            run(fps: fps!) { l.setAffineTransform(CGAffineTransform(rotationAngle: -$0 * 2 * .pi)) }
        case "timer4":
            let l = mark(CALayer()); l.contents = Self.film[0]
            stepped = l
            timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.hop() } }
        case _ where name.hasPrefix("strip"):
            let l = mark(CALayer()); l.contents = Self.sheet
            l.contentsRect = CGRect(x: 0, y: 0, width: 1.0 / 42, height: 1)
            run(fps: fps!) { l.contentsRect = CGRect(x: floor($0 * 42) / 42, y: 0, width: 1.0 / 42, height: 1) }
        case _ where name.hasPrefix("swap"):
            let l = mark(CALayer())
            run(fps: fps!) { l.contents = Self.film[Int($0 * 84) % 84] }
        case _ where name.hasPrefix("surface"):
            let l = mark(CALayer())
            run(fps: fps!) { l.contents = Self.surfaces[Int($0 * 84) % 84] }
        case "apple":
            let p = NSProgressIndicator(frame: CGRect(x: 10, y: 8, width: 16, height: 16))
            p.style = .spinning; p.controlSize = .small; p.isIndeterminate = true
            p.appearance = NSAppearance(named: .darkAqua)
            root.addSubview(p)
            p.startAnimation(nil)
        case _ where name.hasPrefix("metal"):
            let m = CAMetalLayer()
            _ = mark(m)
            m.device = device; m.isOpaque = true; m.pixelFormat = .bgra8Unorm
            m.drawableSize = CGSize(width: 34, height: 34)
            run(fps: fps!) { [weak self] t in
                guard let self, let d = m.nextDrawable(), let b = self.queue?.makeCommandBuffer() else { return }
                let r = MTLRenderPassDescriptor()
                r.colorAttachments[0].texture = d.texture
                r.colorAttachments[0].loadAction = .clear
                r.colorAttachments[0].clearColor = MTLClearColor(red: t, green: t, blue: t, alpha: 1)
                b.makeRenderCommandEncoder(descriptor: r)?.endEncoding()
                b.present(d)
                b.commit()
            }
        case _ where name.hasPrefix("video"):
            let v = AVSampleBufferDisplayLayer()
            _ = mark(v)
            video = v
            var base: CMTimebase?
            CMTimebaseCreateWithSourceClock(allocator: nil, sourceClock: CMClockGetHostTimeClock(), timebaseOut: &base)
            guard let base else { return }
            CMTimebaseSetTime(base, time: .zero)
            CMTimebaseSetRate(base, rate: 1)
            v.controlTimebase = base
            let rate = Int32(fps!), stride = 60 / Int(rate)
            let feed = VideoFeed(v.sampleBufferRenderer, Self.sampleBuffers, rate: rate, stride: stride)
            v.sampleBufferRenderer.requestMediaDataWhenReady(on: feed.queue) { feed.fill() }
        default: print("unknown variant \(name)")
        }
    }

    /// Still, variant, still, variant …: each variant against the still mark right before and after it.
    func measure(_ names: [String], seconds: Double, settle: Double = 0.2) async -> [(String, Sample)] {
        panel.orderFrontRegardless()
        defer { clear(); panel.orderOut(nil) }
        var out: [(String, Sample)] = []
        for name in (names.flatMap { ["still", $0] } + ["still"]) {
            start(name)
            try? await Task.sleep(for: .seconds(settle))
            let f0 = frames, o0 = Usage.own, t0 = CACurrentMediaTime(), s0 = Usage.cumulative(pid: Usage.windowServer)
            let o1 = Usage.own // without the cost of asking
            try? await Task.sleep(for: .seconds(seconds))
            let f1 = frames, o2 = Usage.own, s1 = Usage.cumulative(pid: Usage.windowServer), t1 = CACurrentMediaTime()
            _ = o0
            let dt = t1 - t0
            out.append((name, Sample(server: (s1 - s0) / dt * 100, own: (o2 - o1) / seconds * 100, frames: Double(f1 - f0) / seconds)))
        }
        return out
    }
}

final class VideoFeed: @unchecked Sendable {
    let queue = DispatchQueue(label: "video")
    private let renderer: AVSampleBufferVideoRenderer, buffers: [CVPixelBuffer], rate: Int32, stride: Int
    private var n = 0
    init(_ r: AVSampleBufferVideoRenderer, _ b: [CVPixelBuffer], rate: Int32, stride: Int) { renderer = r; buffers = b; self.rate = rate; self.stride = stride }
    func fill() {
        while renderer.isReadyForMoreMediaData {
            let b = buffers[n * stride % buffers.count]
            var f: CMVideoFormatDescription?
            CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: b, formatDescriptionOut: &f)
            var t = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: rate), presentationTimeStamp: CMTime(value: CMTimeValue(n), timescale: rate), decodeTimeStamp: .invalid)
            var s: CMSampleBuffer?
            guard let f else { return }
            CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: b, formatDescription: f, sampleTiming: &t, sampleBufferOut: &s)
            guard let s else { return }
            renderer.enqueue(s)
            n += 1
        }
    }
}
