import CoreGraphics
import Foundation

/// Draws a `RingPose` pixel by pixel: exact edges at every size and scale, and a tail no stroke can do.
enum RingArt {
    /// In the 18 x 18 box every mark is drawn in.
    static let radius = 6.4, width = 2.4
    /// Width of the tail's end, but never less than a device pixel: on a 1x display it would break up.
    static let tip = 0.5

    /// - Parameter soft: how many pixels the light's front is smeared, for a picture that is one of many in a movement.
    static func image(_ pose: RingPose, pixels n: Int, ink: SIMD4<Double>, soft: Double = 0) -> CGImage? {
        guard n > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: n * n * 4)
        let px = Double(n) / 18, w = width * px, r = radius * px, mid = Double(n) / 2
        let head = pose.head - floor(pose.head), length = pose.length, comet = pose.comet, track = pose.track
        func point(_ turn: Double) -> SIMD2<Double> { [mid + sin(turn * 2 * .pi) * r, mid - cos(turn * 2 * .pi) * r] }
        func alpha(_ u: Double) -> Double { 1 - comet * (1 - pow(1 - u, 0.66)) }
        let thin = 1 - min(1, max(tip * px, 1) / w)
        func breadth(_ u: Double) -> Double { w * (1 - comet * thin * pow(u, 1.15)) }
        func cover(_ inside: Double) -> Double { min(1, max(0, 0.5 + inside)) }
        let front = point(head), end = point(head - length), endAlpha = alpha(1), endBreadth = breadth(1)
        for j in 0..<n {
            for i in 0..<n {
                let p = SIMD2(Double(i) + 0.5, Double(j) + 0.5), d = p - mid
                let distance = (d * d).sum().squareRoot(), off = abs(distance - r)
                guard off < w / 2 + 2 else { continue }
                var turn = atan2(d.x, -d.y) / (2 * .pi)
                if turn < 0 { turn += 1 }
                var behind = head - turn
                if behind < 0 { behind += 1 }
                var light = 0.0
                if behind <= length {
                    let u = length > 0 ? behind / length : 0
                    light = cover(breadth(u) / 2 - off) * alpha(u)
                }
                let a = p - front, b = p - end
                light = max(light, cover((w / 2 - (a * a).sum().squareRoot()) / (1 + soft)))
                if endAlpha > 0 { light = max(light, cover(endBreadth / 2 - (b * b).sum().squareRoot()) * endAlpha) }
                let below = cover(w / 2 - off) * track
                let total = (light + (1 - light) * below) * ink.w * 255
                let k = (j * n + i) * 4
                bytes[k] = UInt8(total * ink.x + 0.5)
                bytes[k + 1] = UInt8(total * ink.y + 0.5)
                bytes[k + 2] = UInt8(total * ink.z + 0.5)
                bytes[k + 3] = UInt8(total + 0.5)
            }
        }
        guard let data = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(width: n, height: n, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: n * 4, space: space,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
