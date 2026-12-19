// panel-measure: reads `screencapture` PNGs (converted to sRGB) and prints JSON.
//   contrast <png> <capWidthPt> <fg0> <fg1> <bg0> <bg1>
//       WCAG contrast of terminal text: background = median of the blank span, foreground = mean of the
//       1 % of text-span pixels farthest from that background (glyph cores). Spans are x ranges in points.
//   stats <png> <capWidthPt> x,y,w,h [x,y,w,h ...]
//       mean / stdev of luminance per rect (points, relative to the capture) — crisp checker = high stdev,
//       blurred by glass or visual effect = low stdev.
import CoreGraphics
import Foundation
import ImageIO

struct Pixels {
    let w: Int, h: Int
    let data: [UInt8]
    func rgb(_ x: Int, _ y: Int) -> (Double, Double, Double) {
        let i = (y * w + x) * 4
        return (Double(data[i]), Double(data[i + 1]), Double(data[i + 2]))
    }
}

func load(_ path: String) -> Pixels {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        FileHandle.standardError.write(Data("cannot read \(path)\n".utf8)); exit(2)
    }
    let w = img.width, h = img.height
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    buf.withUnsafeMutableBytes { p in
        let ctx = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return Pixels(w: w, h: h, data: buf)
}

func lin(_ c: Double) -> Double {
    let s = c / 255
    return s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
}

func lum(_ p: (Double, Double, Double)) -> Double { 0.2126 * lin(p.0) + 0.7152 * lin(p.1) + 0.0722 * lin(p.2) }
func ratio(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }
func hex(_ p: (Double, Double, Double)) -> String {
    String(format: "#%02x%02x%02x", Int(p.0.rounded()), Int(p.1.rounded()), Int(p.2.rounded()))
}
func r3(_ v: Double) -> Double { (v * 1000).rounded() / 1000 }

func printJSON(_ o: Any) {
    let d = try! JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])
    print(String(data: d, encoding: .utf8)!)
}

let a = CommandLine.arguments
guard a.count >= 4 else {
    print("usage: panel-measure contrast <png> <capWidthPt> fg0 fg1 bg0 bg1 | stats <png> <capWidthPt> x,y,w,h ...")
    exit(64)
}
let px = load(a[2])
let scale = Double(px.w) / (Double(a[3]) ?? Double(px.w))

switch a[1] {
case "contrast":
    let v = a[4...7].map { Double($0)! }
    let fg0 = Int(v[0] * scale), fg1 = min(px.w, Int(v[1] * scale))
    let bg0 = Int(v[2] * scale), bg1 = min(px.w, Int(v[3] * scale))
    // background: median luminance pixel of the blank span (rows trimmed 2 px)
    var bgs: [(Double, (Double, Double, Double))] = []
    for y in 2..<(px.h - 2) { for x in bg0..<bg1 { let c = px.rgb(x, y); bgs.append((lum(c), c)) } }
    bgs.sort { $0.0 < $1.0 }
    let bgMed = bgs[bgs.count / 2]
    let bgP95 = bgs[Int(Double(bgs.count - 1) * 0.95)]
    var fgs: [(Double, (Double, Double, Double))] = []
    for y in 0..<px.h { for x in fg0..<fg1 { let c = px.rgb(x, y); fgs.append((lum(c), c)) } }
    fgs.sort { abs($0.0 - bgMed.0) > abs($1.0 - bgMed.0) }
    let n = max(1, fgs.count / 100)
    var sum = (0.0, 0.0, 0.0)
    for i in 0..<n { sum.0 += fgs[i].1.0; sum.1 += fgs[i].1.1; sum.2 += fgs[i].1.2 }
    let fgMean = (sum.0 / Double(n), sum.1 / Double(n), sum.2 / Double(n))
    let lf = lum(fgMean)
    printJSON([
        "fg": hex(fgMean), "bg": hex(bgMed.1), "bgP95": hex(bgP95.1),
        "Lfg": r3(lf), "Lbg": r3(bgMed.0),
        "ratio": (ratio(lf, bgMed.0) * 100).rounded() / 100,
        "ratioWorstBg": (ratio(lf, bgP95.0) * 100).rounded() / 100,
        "px": [px.w, px.h], "scale": scale,
    ])
case "stats":
    var out: [[String: Any]] = []
    for spec in a[4...] {
        let v = spec.split(separator: ",").compactMap { Double($0) }
        guard v.count == 4 else { continue }
        let x0 = max(0, Int(v[0] * scale)), y0 = max(0, Int(v[1] * scale))
        let x1 = min(px.w, Int((v[0] + v[2]) * scale)), y1 = min(px.h, Int((v[1] + v[3]) * scale))
        var s = 0.0, s2 = 0.0, n = 0.0
        var cs = (0.0, 0.0, 0.0)
        if x1 > x0 && y1 > y0 {
            for y in y0..<y1 { for x in x0..<x1 {
                let c = px.rgb(x, y); let l = lum(c)
                s += l; s2 += l * l; n += 1; cs.0 += c.0; cs.1 += c.1; cs.2 += c.2
            } }
        }
        let m = n > 0 ? s / n : 0
        let sd = n > 0 ? sqrt(max(0, s2 / n - m * m)) : 0
        out.append(["rect": spec, "meanL": r3(m), "stdevL": r3(sd),
                    "mean": n > 0 ? hex((cs.0 / n, cs.1 / n, cs.2 / n)) : "-", "pixels": Int(n)])
    }
    printJSON(out)
default:
    print("unknown command")
    exit(64)
}
