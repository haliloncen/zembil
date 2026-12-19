import AppKit
import Testing
import ToolKit
@testable import ToolMarks

/// A mark drawn black on clear, as coverage per pixel (0…1).
private struct Ink {
    let side: Int
    let alpha: [Double]

    init(_ mark: ToolMark, points: CGFloat, scale: CGFloat) {
        let image = ToolMarkImage.bitmap(mark, points: points, scale: scale)!
        side = image.width
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let context = CGContext(data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        alpha = stride(from: 3, to: bytes.count, by: 4).map { Double(bytes[$0]) / 255 }
    }

    var coverage: Double { alpha.reduce(0, +) / Double(alpha.count) }
    var border: Double {
        var most = 0.0
        for i in 0 ..< side { for j in [0, side - 1] { most = max(most, alpha[i * side + j], alpha[j * side + i]) } }
        return most
    }
    var solid: Int { alpha.filter { $0 > 0.85 }.count }
    var half: Int { alpha.filter { $0 > 0.5 }.count }
    var ink: Set<Int> { Set(alpha.indices.filter { alpha[$0] > 0.35 }) }
    /// The share of its own bounding box the mark fills: a blob fills it.
    var fill: Double {
        let on = ink
        guard !on.isEmpty else { return 0 }
        let xs = on.map { $0 % side }, ys = on.map { $0 / side }
        let box = (xs.max()! - xs.min()! + 1) * (ys.max()! - ys.min()! + 1)
        return Double(on.count) / Double(box)
    }
}

@Suite("Tool marks")
struct ToolMarksTests {
    /// The sizes the marks are used at: tabs and capsule (13, 14), island cards and lists (16), and the 2x and 1x displays.
    static let sizes: [(CGFloat, CGFloat)] = [(13, 1), (13, 2), (16, 1), (16, 2)]

    @Test(arguments: ToolMark.allCases)
    func legibleAt13And16(_ mark: ToolMark) {
        for (points, scale) in Self.sizes {
            let ink = Ink(mark, points: points, scale: scale)
            // Enough ink to be seen, not so much that it is a blot.
            #expect(ink.coverage > 0.06 && ink.coverage < 0.40, "\(mark) at \(points) pt \(scale)x: coverage \(ink.coverage)")
            #expect(ink.fill < (scale < 2 ? 0.66 : 0.6), "\(mark) at \(points) pt \(scale)x: fills \(ink.fill) of its box")
            // Lines that carry ink, not grey fuzz. On a 1x display a diagonal line of one pixel lies on two at half strength.
            let strong = scale < 2 ? ink.half : ink.solid
            #expect(strong >= Int(points * scale * 0.9), "\(mark) at \(points) pt \(scale)x: \(strong) strong pixels")
            // Nothing cut by the edge of its box.
            #expect(ink.border < 0.2, "\(mark) at \(points) pt \(scale)x touches its edge: \(ink.border)")
        }
    }

    @Test func everyMarkLooksDifferent() {
        // At the smallest size on the 1x display two marks must still differ in a good part of their ink.
        for (points, scale, least) in [(CGFloat(13), CGFloat(1), 0.3), (16, 2, 0.4)] {
            let inks = ToolMark.allCases.map { ($0, Ink($0, points: points, scale: scale).ink) }
            for (i, a) in inks.enumerated() {
                for b in inks[(i + 1)...] {
                    let union = a.1.union(b.1).count, common = a.1.intersection(b.1).count
                    let differs = 1 - Double(common) / Double(max(1, union))
                    #expect(differs > least, "\(a.0) and \(b.0) at \(points) pt \(scale)x differ by only \(differs)")
                }
            }
        }
    }

    @Test func linesNeverThinnerThanAPixel() {
        for mark in ToolMark.allCases {
            let art = ToolMarkPaths.art(mark)
            #expect(art.lineWidth >= 1.2 && art.lineWidth <= 1.6, "\(mark)")
            // 13 pt at 1x: 1.2 units would be 0.87 px; the layer widens it to one pixel.
            #expect(ToolMarkLayer.lineWidth(art.lineWidth, side: 13, scale: 1) * 13 / 18 >= 0.999)
        }
    }

    @MainActor @Test func layerShowsAndTints() {
        let layer = ToolMarkLayer(side: 16)
        #expect(layer.mark == nil)
        layer.show(.claude, ink: .white, animated: false)
        #expect(layer.mark == .claude)
        layer.show(nil, ink: .white, animated: false)
        #expect(layer.mark == nil)
        let image = ToolMarkImage.make(.branch, size: 16)
        #expect(image.isTemplate)
        #expect(image.size == NSSize(width: 16, height: 16))
    }
}
