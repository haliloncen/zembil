// Measures and shows the "something is running" mark, alone. Accessory app: no key, no pointer, no activation.
//   mark-demo                       driven by `ctl mark`: state busy|done|failed|waiting [pct] [tab=N] · clear [tab] · kind <mascot>|none
//                                   display auto|plain|N|plainN · hover on|off · pace auto|normal|low|still · row on|off [display]
//                                   mark busy|PCT|prompt|wait|done|fail (the row) · ticks on|off · info · quit
//                                   covered on|off (measuring only: covered windows, as behind the lock screen, count as seen)
//   mark-demo --strips FOLDER       film strips: the candidates, the final mark, its changes
//   mark-demo --lab ear|ear-wide|ear-clear|desk|hp --variants a,b,c [--seconds 2.4]     one line per segment
//   mark-demo --fade FILE.png       Reduce Motion: running → %66 after a takeover, rendered off-screen (no window)
import AppKit
import MarkKit
import NotchKit

setvbuf(stdout, nil, _IOLBF, 0)
let args = Array(CommandLine.arguments.dropFirst())
func value(_ key: String) -> String? { args.firstIndex(of: key).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }

if let folder = value("--strips") {
    for (name, make) in Sketch.all { Sketch.strip(make, to: "\(folder)/strip-\(name).png") }
    Sketch.film((0..<12).map { i in { MarkSheet.working(Double(i) / 12, pixels: $0) } }, to: "\(folder)/strip-final.png")
    let changes: [(Double?, Double?)] = [(nil, 0.12), (nil, 0.66), (0.12, 0.66), (0.66, nil), (nil, 1)]
    for (i, (a, b)) in changes.enumerated() {
        Sketch.film((0..<12).map { k in { MarkSheet.change(from: a, to: b, after: Double(k) * 0.05, pixels: $0) } }, to: "\(folder)/change-\(i).png")
    }
    exit(0)
}

if let path = value("--menu") {
    // The status item's pictures, as the menu bar draws them (template: black on light, white on dark).
    let kinds: [GlyphKind] = [.term, .ring(nil), .ring(0.12), .ring(0.66), .wait, .done, .fail]
    let c = CGContext(data: nil, width: 7 * 40, height: 80, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(CGColor(gray: 0.92, alpha: 1)); c.fill(CGRect(x: 0, y: 40, width: 280, height: 40))
    c.setFillColor(CGColor(gray: 0.12, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 280, height: 40))
    for (i, k) in kinds.enumerated() {
        let image = GlyphImage.make(k)
        for (y, dark) in [(40, false), (0, true)] {
            var r = CGRect(x: i * 40 + 4, y: y + 4, width: 32, height: 32)
            guard let cg = image.cgImage(forProposedRect: &r, context: nil, hints: [.ctm: NSAffineTransform(transform: AffineTransform(scaleByX: 2, byY: 2))]) else { continue }
            if image.isTemplate {
                c.saveGState(); c.clip(to: r, mask: cg); c.setFillColor(CGColor(gray: dark ? 1 : 0, alpha: 0.9)); c.fill(r); c.restoreGState()
            } else { c.draw(cg, in: r) }
        }
    }
    write(c.makeImage(), to: path)
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
signal(SIGTERM) { _ in exit(0) }
// A forgotten run must not stay on the owner's screen.
DispatchQueue.main.asyncAfter(deadline: .now() + 58) { exit(9) }

if let path = value("--fade") {
    OffscreenFade.render(to: path)
    exit(0)
}

if let place = value("--lab") {
    CostLab.prepare()
    let lab = CostLab(place: place)
    let names = value("--variants")?.split(separator: ",").map(String.init) ?? CostLab.names
    Task { @MainActor in
        let r = await lab.measure(names, seconds: value("--seconds").flatMap(Double.init) ?? 2.4)
        for (i, (name, s)) in r.enumerated() where name != "still" {
            let still = (r[i - 1].1.server + r[i + 1].1.server) / 2, own = (r[i - 1].1.own + r[i + 1].1.own) / 2
            print(String(format: "%@ %@ %.2f %.2f %.1f still %.2f", place, name, s.server - still, s.own - own, s.frames, still))
        }
        exit(0)
    }
    app.run()
}

log("mark-demo pid \(getpid()): no global key, no pointer, no activation")
let demo = MarkDemo()
app.run()
