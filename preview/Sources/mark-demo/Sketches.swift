// Film strips of the candidates: 12 moments of one cycle enlarged, and the same moments at true size.
import AppKit
import ImageIO
import UniformTypeIdentifiers

/// Alpha of white at a point of the 18 x 18 box, y down, `px` device pixels per unit.
typealias Ink = (_ x: Double, _ y: Double, _ px: Double) -> Double

enum Sketch {
    static let radius = 6.4, width = 2.4

    static func band(_ distance: Double, _ width: Double, _ px: Double) -> Double { min(1, max(0, 0.5 + (width / 2 - abs(distance)) * px)) }
    static func over(_ a: Double, _ b: Double) -> Double { a + (1 - a) * b }
    static func turn(_ x: Double, _ y: Double) -> Double { let a = atan2(x - 9, 9 - y) / (2 * .pi); return a < 0 ? a + 1 : a }
    static func wrap(_ v: Double) -> Double { v - floor(v) }

    static func arc(_ x: Double, _ y: Double, _ px: Double, head: Double, length: Double, r: Double = radius, w: Double = width, fall: (Double) -> Double) -> Double {
        let d = hypot(x - 9, y - 9), behind = wrap(head - turn(x, y))
        var a = 0.0
        if behind <= length { a = band(d - r, w, px) * fall(behind / length) }
        func cap(_ t: Double, _ level: Double) -> Double {
            let cx = 9 + sin(t * 2 * .pi) * r, cy = 9 - cos(t * 2 * .pi) * r
            return min(1, max(0, 0.5 + (w / 2 - hypot(x - cx, y - cy)) * px)) * level
        }
        a = max(a, cap(head, 1))
        return max(a, cap(head - length, fall(1)))
    }

    static func halka(_ t: Double, track: Double) -> Ink {
        let k = 0.42
        let head = t - k * sin(2 * .pi * t) / (2 * .pi), speed = 1 - k * cos(2 * .pi * t)
        let length = 0.50 + 0.22 * speed
        return { x, y, px in
            over(band(hypot(x - 9, y - 9) - radius, width, px) * track, arc(x, y, px, head: head, length: length) { pow(1 - $0, 1.5) })
        }
    }

    /// The tail gets thinner as well as fainter: a comet on its orbit.
    static func kuyruk(_ t: Double, track: Double, trackWidth: Double, end: Double, fade: Double) -> Ink {
        let k = 0.42
        let head = t - k * sin(2 * .pi * t) / (2 * .pi), speed = 1 - k * cos(2 * .pi * t)
        let length = 0.56 + 0.22 * speed
        return { x, y, px in
            let d = hypot(x - 9, y - 9), behind = wrap(head - turn(x, y))
            var a = 0.0
            if behind <= length {
                let u = behind / length
                a = band(d - radius, width + (end - width) * pow(u, 0.8), px) * pow(1 - u, fade)
            }
            let cx = 9 + sin(head * 2 * .pi) * radius, cy = 9 - cos(head * 2 * .pi) * radius
            a = max(a, min(1, max(0, 0.5 + (width / 2 - hypot(x - cx, y - cy)) * px)))
            return over(band(d - radius, trackWidth, px) * track, a)
        }
    }

    static func yanki(_ t: Double) -> Ink {
        { x, y, px in
            let d = hypot(x - 9, y - 9)
            let beat = exp(-pow(wrap(t + 0.5) - 0.5, 2) / 0.006)
            var a = min(1, max(0, 0.5 + (1.9 + 0.35 * beat - d) * px))
            for k in 0..<2 {
                let p = wrap(t - Double(k) * 0.5), e = 1 - pow(1 - p, 1.7)
                let r = 2.2 + 5.6 * e
                a = max(a, band(d - r, 1.5 - 0.4 * p, px) * min(1, p * 8) * pow(1 - p, 1.15) * 0.95)
            }
            return a
        }
    }

    /// The percentage ring's own track with a soft swell of light going round.
    static func dalga(_ t: Double) -> Ink {
        let k = 0.35
        let c = t - k * sin(2 * .pi * t) / (2 * .pi)
        return { x, y, px in
            let b = band(hypot(x - 9, y - 9) - radius, width, px)
            let d = wrap(turn(x, y) - c + 0.5) - 0.5
            let swell = d < 0 ? exp(-d * d / 0.040) : exp(-d * d / 0.006)
            return b * (0.26 + 0.74 * swell)
        }
    }

    /// Everything here hangs: a light swinging on the lower half of the ring.
    static func sarkac(_ t: Double) -> Ink {
        func at(_ s: Double) -> Double { 0.5 + 0.34 * cos(2 * .pi * s) }
        return { x, y, px in
            var a = band(hypot(x - 9, y - 9) - radius, width, px) * 0.2
            var best = 0.0
            for i in 0..<40 {
                let u = Double(i) / 39, p = at(t - u * 0.2)
                let cx = 9 + sin(p * 2 * .pi) * radius, cy = 9 - cos(p * 2 * .pi) * radius
                best = max(best, min(1, max(0, 0.5 + (width / 2 - hypot(x - cx, y - cy)) * px)) * pow(1 - u, 1.4))
            }
            a = over(a, best)
            return a
        }
    }

    /// The echo drawn in the ring's language: a ring leaves the middle, lands on the percentage ring's place and rings out there.
    static func yankiHalka(_ t: Double) -> Ink {
        { x, y, px in
            let d = hypot(x - 9, y - 9)
            let p = min(1, t / 0.55), e = 1 - pow(1 - p, 2.2)
            let r = 0.8 + (radius - 0.8) * e
            let ring = band(d - r, 1.2 + (width - 1.2) * e, px) * min(1, t * 10)
            let after = t < 0.45 ? 1 : 0.26 + 0.74 * pow(1 - (t - 0.45) / 0.55, 1.6)
            return over(band(d - radius, width, px) * 0.26, ring * after)
        }
    }

    static var all: [(String, (Double) -> Ink)] { [
        ("halka", { halka($0, track: 0) }), ("halka-iz", { halka($0, track: 0.18) }), ("kuyruk-iz", { kuyruk($0, track: 0.18, trackWidth: 2.4, end: 0.7, fade: 1.0) }),
        ("kuyruk", { kuyruk($0, track: 0, trackWidth: 2.4, end: 0.5, fade: 0.8) }), ("kuyruk-yorunge", { kuyruk($0, track: 0.26, trackWidth: 1.0, end: 1.0, fade: 1.1) }), ("yanki", yanki), ("dalga", dalga), ("sarkac", sarkac), ("yankihalka", yankiHalka)] }

    static func image(_ ink: Ink, side: Int, points: Double) -> CGImage {
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let px = Double(side) / 18
        for j in 0..<side { for i in 0..<side {
            let a = UInt8(min(1, max(0, ink((Double(i) + 0.5) / px, (Double(j) + 0.5) / px, px))) * 255)
            for k in 0..<4 { bytes[(j * side + i) * 4 + k] = a }
        } }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    static func strip(_ make: (Double) -> Ink, to path: String) {
        film((0..<12).map { i in let ink = make(Double(i) / 12); return { image(ink, side: $0, points: 17) } }, to: path)
    }

    /// Enlarged on black, then true size (17, 13 pt at 2x; 17, 14 pt at 1x) on black and on smoky glass.
    static func film(_ frames: [(_ pixels: Int) -> CGImage?], to path: String) {
        let n = frames.count, big = 17 * 8, gap = 14
        let w = n * (big + gap) + gap, h = big + 2 * gap + 2 * 70
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(.black); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
        c.interpolationQuality = .none
        // smoky glass over a bright wallpaper
        let glass = CGGradient(colorsSpace: nil, colors: [CGColor(srgbRed: 0.24, green: 0.22, blue: 0.34, alpha: 1), CGColor(srgbRed: 0.38, green: 0.33, blue: 0.36, alpha: 1)] as CFArray, locations: nil)!
        c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: w, height: 70)); c.drawLinearGradient(glass, start: .zero, end: CGPoint(x: w, y: 0), options: []); c.restoreGState()
        func put(_ i: Int, _ pixels: Int, _ x: Int, _ y: Int) { if let m = frames[i](pixels) { c.draw(m, in: CGRect(x: x, y: y, width: pixels, height: pixels)) } }
        for i in 0..<n {
            let x = gap + i * (big + gap)
            put(i, big, x, 140 + gap)
            for y in [70, 0] { put(i, 34, x + 4, y + 18); put(i, 26, x + 48, y + 22); put(i, 17, x + 84, y + 26); put(i, 14, x + 110, y + 28) }
        }
        write(c.makeImage(), to: path)
    }
}

func write(_ image: CGImage?, to path: String) {
    guard let image, let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { print("image failed"); exit(1) }
    CGImageDestinationAddImage(out, image, nil)
    print("\(path) \(image.width)x\(image.height) \(CGImageDestinationFinalize(out))")
}
