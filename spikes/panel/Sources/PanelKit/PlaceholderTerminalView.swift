import AppKit
import CoreText

/// Stand-in for the engine view: draws realistic terminal text (Fira Code 14, line height 20)
/// on a transparent layer. The theme background is drawn by `TerminalContainerView` below it,
/// so opacity changes never redraw text. The engine's Metal view replaces this in the preview.
public final class PlaceholderTerminalView: NSView {
    public var theme: TerminalTheme { didSet { lineCache.removeAll(); needsDisplay = true } }
    public let font: NSFont
    public let boldFont: NSFont
    public let cellHeight: CGFloat = PanelMetrics.cellHeight
    public private(set) var cellWidth: CGFloat = 8.4
    /// Rows above `PanelMetrics.gridTop` that sit under the floating chrome (faded by the edge mask).
    public let rowsUnderChrome = 2
    /// Lines used for contrast measurement: plain foreground text only.
    public let measurementLines = 2...7

    public private(set) var typed = ""
    public private(set) var keyDownCount = 0
    public private(set) var flagsChangedCount = 0
    public private(set) var lastKeyCharacters = ""
    public var onKeyEvent: ((NSEvent) -> Void)?

    private var scrollOffset = 0
    private var scrollLink: CADisplayLink?
    public private(set) var isScrolling = false
    public var scrollLinesPerFrame = 2
    public private(set) var scrolledFrames = 0

    private typealias Run = (String, Int?, Bool)  // text, ANSI index (nil = foreground), bold
    private var lineCache: [Int: CTLine] = [:]

    public init(theme: TerminalTheme = .tabbyDefault) {
        self.theme = theme
        font = Self.cellFont("FiraCode-Regular") ?? .monospacedSystemFont(ofSize: 14, weight: .regular)
        boldFont = Self.cellFont("FiraCode-Bold") ?? .monospacedSystemFont(ofSize: 14, weight: .bold)
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .onSetNeedsDisplay
        let adv = (("M" as NSString).size(withAttributes: [.font: font])).width
        cellWidth = adv
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Terminals draw cell by cell, so Fira Code's contextual programming ligatures (calt) are off.
    private static func cellFont(_ name: String) -> NSFont? {
        guard let f = NSFont(name: name, size: 14) else { return nil }
        let d = f.fontDescriptor.addingAttributes([.featureSettings: [
            [NSFontDescriptor.FeatureKey.typeIdentifier: kContextualAlternatesType,
             NSFontDescriptor.FeatureKey.selectorIdentifier: kContextualAlternatesOffSelector],
            [NSFontDescriptor.FeatureKey.typeIdentifier: kLigaturesType,
             NSFontDescriptor.FeatureKey.selectorIdentifier: kCommonLigaturesOffSelector],
        ]])
        return NSFont(descriptor: d, size: 14)
    }

    public var usesFiraCode: Bool { font.fontName.hasPrefix("FiraCode") }
    public override var isOpaque: Bool { false }
    public override var acceptsFirstResponder: Bool { true }
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Contents are redrawn only on demand, so a preset or screen change must ask for it
    /// (otherwise the old bitmap stays and rows are shifted).
    public override func setFrameSize(_ newSize: NSSize) {
        let changed = newSize != frame.size
        super.setFrameSize(newSize)
        if changed { needsDisplay = true }
    }

    // MARK: keys (Q4)

    public override func keyDown(with event: NSEvent) {
        keyDownCount += 1
        lastKeyCharacters = event.characters ?? ""
        onKeyEvent?(event)
        if event.keyCode == 51 {  // delete
            if !typed.isEmpty { typed.removeLast() }
        } else if event.keyCode == 36 {
            typed = ""
        } else if let c = event.characters, !c.isEmpty, c.unicodeScalars.allSatisfy({ $0.value >= 0x20 && $0.value != 0x7F }) {
            typed += c
        }
        lineCache.removeValue(forKey: promptIndex)
        needsDisplay = true
    }

    public override func flagsChanged(with event: NSEvent) {
        flagsChangedCount += 1
        onKeyEvent?(event)
    }

    public override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    public override func resignFirstResponder() -> Bool { needsDisplay = true; return true }

    public func resetKeyCounters() {
        keyDownCount = 0
        flagsChangedCount = 0
        lastKeyCharacters = ""
    }

    // MARK: fast scroll (Q5 cost)

    public func setScrolling(_ on: Bool) {
        guard on != isScrolling else { return }
        isScrolling = on
        if on {
            scrolledFrames = 0
            let link = displayLink(target: self, selector: #selector(scrollTick(_:)))
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
            link.add(to: .main, forMode: .common)
            scrollLink = link
        } else {
            scrollLink?.invalidate()
            scrollLink = nil
            scrollOffset = 0
            needsDisplay = true
        }
    }

    @objc private func scrollTick(_ link: CADisplayLink) {
        scrollOffset += scrollLinesPerFrame
        scrolledFrames += 1
        needsDisplay = true
    }

    // MARK: drawing

    /// Row r (0 = first row under the chrome) top edge, measured from the view's top.
    public func rowTop(_ r: Int) -> CGFloat {
        PanelMetrics.gridTop - CGFloat(rowsUnderChrome) * cellHeight + CGFloat(r) * cellHeight
    }

    public var visibleRows: Int {
        max(0, Int(((bounds.height - rowTop(0)) / cellHeight).rounded(.down)))
    }

    /// Widest drawn text among the measurement lines (points), to place a blank background sample beside it.
    public var measurementTextWidth: CGFloat {
        measurementLines.map { CGFloat(Self.content[$0].reduce(0) { $0 + $1.0.count }) * cellWidth }.max() ?? 0
    }

    public override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.setShouldSmoothFonts(false)
        ctx.textMatrix = .identity
        let ascent = font.ascender, descent = -font.descender
        let baseOffset = (cellHeight - (ascent + descent)) / 2 + descent
        let rows = visibleRows
        let total = Self.content.count + Self.scrollFiller.count
        for r in 0..<rows {
            let top = rowTop(r)
            let y = bounds.height - top - cellHeight + baseOffset
            let idx: Int
            if isScrolling {
                idx = (r + scrollOffset) % total
            } else {
                guard r <= promptIndex else { break }
                idx = r
            }
            let line = ctLine(idx)
            ctx.textPosition = CGPoint(x: 0, y: y)
            CTLineDraw(line, ctx)
            if !isScrolling && idx == promptIndex {
                drawCursor(ctx, row: r, line: line)
            }
        }
    }

    private func drawCursor(_ ctx: CGContext, row: Int, line: CTLine) {
        let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        let rect = CGRect(x: w, y: bounds.height - rowTop(row) - cellHeight, width: cellWidth, height: cellHeight)
        let focused = window?.isKeyWindow == true && window?.firstResponder === self
        let c = NSColor(hex: theme.cursor).cgColor
        if focused {
            ctx.setFillColor(c)
            ctx.fill(rect)
        } else {
            ctx.setStrokeColor(c)
            ctx.setLineWidth(1)
            ctx.stroke(rect.insetBy(dx: 0.5, dy: 0.5))
        }
    }

    private var promptIndex: Int { Self.content.count }

    private func ctLine(_ idx: Int) -> CTLine {
        if let l = lineCache[idx] { return l }
        let runs: [Run]
        if idx < Self.content.count {
            runs = Self.content[idx]
        } else if idx == promptIndex && !isScrolling {
            runs = Self.prompt("") + [(typed, nil, false)]
        } else {
            runs = Self.scrollFiller[(idx - Self.content.count) % Self.scrollFiller.count]
        }
        let s = NSMutableAttributedString()
        for (text, ansi, bold) in runs {
            let color = ansi.map { NSColor(hex: theme.ansi[$0]) } ?? NSColor(hex: theme.foreground)
            s.append(NSAttributedString(string: text, attributes: [
                .font: bold ? boldFont : font,
                .foregroundColor: color,
                .ligature: 0,
            ]))
        }
        let l = CTLineCreateWithAttributedString(s)
        lineCache[idx] = l
        return l
    }

    // MARK: sample content (design B "open" state, Turkish)

    private static func prompt(_ cmd: String) -> [Run] {
        [("~/projeler/katalog", 4, true), (" ", nil, false), ("ana", 5, false), (" ❯ ", 2, false), (cmd, nil, false)]
    }

    private static let content: [[Run]] = [
        [("* ", 1, false), ("c41aa02", 3, false), (" Merge branch 'yayin-oncesi'", nil, false)],
        [("|\\", 1, false)],
        // measurement lines 2...7: foreground colour only
        [("| * 77d0b5e fiyat: kuruş yuvarlaması tam sayıya taşındı", nil, false)],
        [("| * 19c4f83 arayüz: boş sonuç ekranı ve “şunu mu demek istedin” satırı", nil, false)],
        [("|/  e5a6620 dizin: kayıt ekleme toplu hale getirildi, 40.000 kitapta", nil, false)],
        [("* a0913cd sunucu: önbellek başlıkları düzeltildi; 3,1 sn → 0,4 sn", nil, false)],
        [("## ana...origin/ana [önde 1] · çalışma ağacı: 2 değişiklik, 1 yeni", nil, false)],
        [("Gözden geçir: ığüşöç İĞÜŞÖÇ 0123456789 {}[]()<>=!&|", nil, false)],
        prompt("git status -sb"),
        [(" M", 1, false), (" src/arama/dizin.ts", nil, false)],
        [(" M", 1, false), (" test/arama/dizin.test.ts", nil, false)],
        [("??", 1, false), (" db/gecis/0042_para_birimi.sql", nil, false)],
        prompt("git diff src/arama/dizin.ts"),
        [("diff --git a/src/arama/dizin.ts b/src/arama/dizin.ts", nil, true)],
        [("--- a/src/arama/dizin.ts", nil, true)],
        [("+++ b/src/arama/dizin.ts", nil, true)],
        [("@@ -38,12 +38,14 @@", 6, false), (" export class Dizin {", nil, false)],
        [("   ara(sorgu: string, sinir = 20): Sonuc[] {", nil, false)],
        [("-    const aranan = sorgu.toLowerCase().trim()", 1, false)],
        [("-    const adaylar = this.#kayitlar.get(aranan) ?? []", 1, false)],
        [("+    const aranan = anahtar(sorgu)", 2, false)],
        [("+    if (aranan.length < 2) return []", 2, false)],
        [("+    const adaylar = this.#kayitlar.get(aranan) ?? this.#yakin(aranan, ESIK)", 2, false)],
        [("     return [...adaylar]", nil, false)],
        [("-      .sort((a, b) => a.baslik.localeCompare(b.baslik))", 1, false)],
        [("+      .sort((a, b) => b.puan - a.puan || a.baslik.localeCompare(b.baslik, 'tr'))", 2, false)],
        [("       .slice(0, sinir)", nil, false)],
        [("   }", nil, false)],
        prompt("ls"),
        [("db", 4, true), ("          ", nil, false), ("node_modules", 4, true), ("  ", nil, false), ("src", 4, true),
         ("    BENIOKU.md  ", nil, false), ("dizin.sqlite", 5, false), ("  ", nil, false), ("kur.sh", 2, false), ("   package.json", nil, false)],
        [("dist", 4, true), ("        ", nil, false), ("public", 4, true), ("        ", nil, false), ("test", 4, true),
         ("   biome.json  index.html    ", nil, false), ("olcum.tar.gz", 1, false), ("  vite.config.ts", nil, false)],
    ]

    private static let scrollFiller: [[Run]] = (0..<40).map { i in
        switch i % 5 {
        case 0: [(" ✓ ", 2, false), ("test/arama/dizin.test.ts > ara > Türkçe büyük harf \(i)", nil, false), ("  \(3 + i % 7) ms", 8, false)]
        case 1: [(" ✓ ", 2, false), ("test/fiyat/yuvarla.test.ts > kuruş yuvarlama #\(i)", nil, false), ("  \(1 + i % 4) ms", 8, false)]
        case 2: [("[vite] ", 6, false), ("hmr update /src/arama/Sonuclar.tsx (x\(i))", nil, false)]
        case 3: [("12:31:\(String(format: "%02d", i)) ", 8, false), ("GET /api/ara?q=liman 200 ", nil, false), ("14.\(i) ms", 3, false)]
        default: [(" × ", 1, false), ("test/sunucu/onbellek.test.ts > başlık ", nil, false), ("beklenen 304, gelen 200", 1, false)]
        }
    }
}
