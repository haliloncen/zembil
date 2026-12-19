// The Reduce Motion change from "running" to "%66" right after a mark took over the look of the one it replaces (as the
// island does it), rendered by Core Animation itself into a texture: no window is shown, so it also works while the
// screen is locked.
import AppKit
import MarkKit
import Metal
import QuartzCore

@MainActor
enum OffscreenFade {
    /// Writes a film strip (8x, then true size at 2x) of the change at the given milliseconds, and prints how bright the
    /// mark is in each picture.
    static func render(to path: String, at ms: [Double] = [0, 30, 60, 90, 120, 150, 180, 240]) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { print("no Metal"); exit(1) }
        MarkClock.shared.paceForTesting = .reducedMotion
        let side: CGFloat = 17, scale: CGFloat = 2, px = Int(side * scale)
        // Never shown: the marks only need to know that they have a window.
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 40, height: 40), styleMask: .borderless, backing: .buffered, defer: true)
        let view = NSView(frame: CGRect(x: 0, y: 0, width: side, height: side))
        window.contentView?.addSubview(view)
        let colors = MarkColors(ink: .white, waiting: .systemOrange, done: .systemGreen, failed: .systemRed,
                                onWaiting: .black, onDone: .black, onFailed: .white)
        let old = MarkLayer(side: side), new = MarkLayer(side: side)
        old.view = view
        old.show(.working, colors: colors)
        new.view = view

        let root = CALayer()
        root.bounds = CGRect(x: 0, y: 0, width: px, height: px)
        root.position = CGPoint(x: px / 2, y: px / 2)
        root.backgroundColor = .black
        root.sublayerTransform = CATransform3DMakeScale(scale, scale, 1)
        new.position = CGPoint(x: CGFloat(px) / 2, y: CGFloat(px) / 2) // the scale is about the middle
        root.addSublayer(new)

        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: px, height: px, mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead]
        desc.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: desc) else { print("no texture"); exit(1) }
        let renderer = CARenderer(mtlTexture: texture, options: [kCARendererMetalCommandQueue as String: queue])
        renderer.layer = root
        renderer.bounds = root.bounds

        new.adopt(old)
        CATransaction.flush()
        new.show(.progress(0.66), colors: colors)
        CATransaction.flush()
        // The change begins with this commit.
        let start = CACurrentMediaTime()

        var pictures: [CGImage] = []
        for t in ms {
            renderer.beginFrame(atTime: start + t / 1000, timeStamp: nil)
            renderer.addUpdate(renderer.bounds)
            renderer.render()
            renderer.endFrame()
            let flush = queue.makeCommandBuffer()
            flush?.commit()
            flush?.waitUntilCompleted()
            var bytes = [UInt8](repeating: 0, count: px * px * 4)
            texture.getBytes(&bytes, bytesPerRow: px * 4, from: MTLRegionMake2D(0, 0, px, px), mipmapLevel: 0)
            let light = stride(from: 0, to: bytes.count, by: 4).map { Double(bytes[$0 + 1]) }.reduce(0, +) / Double(px * px)
            print(String(format: "%3.0f ms: mean brightness %.1f", t, light))
            let image = CGImage(width: px, height: px, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: px * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                                provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
            if let image { pictures.append(image) }
        }
        _ = window

        let big = px * 4, gap = 12, n = pictures.count
        let w = n * (big + gap) + gap, h = big + 3 * gap + px
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(gray: 0.16, alpha: 1))
        c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        c.interpolationQuality = .none
        // The texture's rows run the other way up.
        func put(_ p: CGImage, _ r: CGRect) {
            c.saveGState()
            c.translateBy(x: 0, y: r.minY + r.maxY)
            c.scaleBy(x: 1, y: -1)
            c.draw(p, in: r)
            c.restoreGState()
        }
        for (i, p) in pictures.enumerated() {
            let x = gap + i * (big + gap)
            put(p, CGRect(x: x, y: 2 * gap + px, width: big, height: big))
            put(p, CGRect(x: x + (big - px) / 2, y: gap, width: px, height: px))
        }
        write(c.makeImage(), to: path)
    }
}
