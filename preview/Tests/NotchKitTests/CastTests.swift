import AppKit
import LocaleKit
import Testing
@testable import NotchKit

/// The four the picker offers, looked at together.
@MainActor @Suite struct CastTests {
    private struct Picture {
        let pixels: [UInt8], width: Int, height: Int

        init?(_ image: CGImage?) {
            guard let image else { return nil }
            width = image.width; height = image.height
            var p = [UInt8](repeating: 0, count: width * height * 4)
            guard let ctx = CGContext(data: &p, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            pixels = p
        }

        /// Pixels that differ clearly, in square points at `backing`.
        func difference(_ o: Picture, backing: CGFloat) -> CGFloat {
            var n = 0
            for i in stride(from: 0, to: pixels.count, by: 4) {
                let d = (0..<3).map { abs(Int(pixels[i + $0]) - Int(o.pixels[i + $0])) }.max()!
                if d > 60 { n += 1 }
            }
            return CGFloat(n) / (backing * backing)
        }

        func alpha(_ x: Int, _ y: Int) -> UInt8 { pixels[(y * width + x) * 4 + 3] }
    }

    private func still(_ kind: MascotKind, _ mood: MascotMood, _ perch: MascotPerch, _ backing: CGFloat, _ wall: MascotSheet.Wall) -> Picture? {
        let layer = MascotSheet.scene(kind, MascotSheet.pose(kind, mood), mood, perch: perch, unit: 1, backing: backing, wall: wall.colors, half: 23)
        return Picture(MascotSheet.image(layer, size: layer.frame.size, backing: backing))
    }

    @Test func thePickerOffersTheFourTheOwnerChose() {
        #expect(MascotKind.offered == [.bat, .cat, .flame, .zembil])
        #expect(MascotKind.standard == .bat)
        // Yarasa is a word and is translated; Tekir, Alev and Zembil are names (the owner's decision, 2026-12-18).
        #expect(LanguageScope.$code.withValue("en") { MascotKind.offered.map(\.title) } == ["Bat", "Tekir", "Alev", "Zembil"])
        #expect(LanguageScope.$code.withValue("tr") { MascotKind.offered.map(\.title) } == ["Yarasa", "Tekir", "Alev", "Zembil"])
    }

    /// Nobody can tell what is going on from a mascot that looks the same at work and at rest.
    @Test func everyStateHasItsOwnPictureAtRealSize() throws {
        for (kind, perch) in [(MascotKind.bat, MascotPerch.below)] + MascotKind.offered.map({ ($0, .beside) }) {
            for backing in [CGFloat(1), 2] {
                for wall in [MascotSheet.Wall.dusk, .light] {
                    let moods: [MascotMood] = [.idle, .busy, .waiting, .done, .failed]
                    let pictures = try moods.map { try #require(still(kind, $0, perch, backing, wall)) }
                    var least = CGFloat.infinity, who = ""
                    for a in moods.indices { for b in moods.indices where b > a {
                        let d = pictures[a].difference(pictures[b], backing: backing)
                        if d < least { least = d; who = "\(moods[a]) \(moods[b])" }
                    } }
                    #expect(least > 100, "\(kind) \(perch) at \(backing)x on \(wall): \(who) differ in \(least) square points")
                }
            }
        }
    }

    @Test func theMenuBarMarkHasEyesAndFeetAtEveryScale() throws {
        for scale in [1, 2, 3] {
            let w = Int(BrandGlyph.size.width) * scale, h = Int(BrandGlyph.size.height) * scale
            let ctx = try #require(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
            BrandGlyph.draw(in: ctx)
            let p = try #require(Picture(ctx.makeImage()))
            func at(_ x: CGFloat, _ y: CGFloat) -> UInt8 { p.alpha(Int(x * CGFloat(scale)), Int(y * CGFloat(scale))) }
            for side in [CGFloat(-1), 1] {
                #expect(at(9 + side * 2.05, 9.2) < 40, "eye \(side) at \(scale)x")
                #expect(at(9 + side * 1.5, 0.5) > 200, "foot \(side) at \(scale)x")
                #expect(at(9 + side * 3.2, 13) > 200, "ear \(side) at \(scale)x")
                #expect(at(9 + side * 6.5, 4.5) > 80, "wing \(side) at \(scale)x")
            }
            #expect(at(9, 0.5) < 40 && at(1, 14) == 0 && at(17, 14) == 0)
        }
        #expect(BrandGlyph.statusItemImage().isTemplate)
    }
}
