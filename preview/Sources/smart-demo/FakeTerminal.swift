import AppKit
import PanelKit
import SmartKit

/// A stand-in for the terminal: Claude-like output with paths and a link, drawn in the theme's colours. It takes the
/// keys like a terminal would and shows what it got on its input line, so a picture tells where the keys went.
@MainActor
final class FakeTerminal: NSView {
    struct Mention { var text: String; var target: SmartTarget; var line: Int; var column: Int; var rect = CGRect.zero }
    struct Theme { var background: UInt32; var foreground: UInt32; var ansi: [UInt32]; var dark: Bool }

    var theme: Theme { didSet { needsDisplay = true } }
    private(set) var mentions: [Mention] = []
    private(set) var typed = ""
    private(set) var received: [String] = []
    /// The mention under ⌘ and the pointer: marked as SmartKit marks it.
    var marked: Int? { didSet { needsDisplay = true } }
    let font = NSFont(name: "FiraCode-Regular", size: 14) ?? .monospacedSystemFont(ofSize: 14, weight: .regular)
    let row: CGFloat = 20
    let left: CGFloat = 18, top: CGFloat = 16
    private var lines: [[(String, Int?)]] = []
    private var cell: CGFloat { ("M" as NSString).size(withAttributes: [.font: font]).width }

    init(theme: Theme, root: URL) {
        self.theme = theme
        super.init(frame: .zero)
        wantsLayer = true
        build(root)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    // Colour indexes: nil = foreground, 8 = faint, others = ANSI; -1 marks a mention (index in `mentions` follows).
    private func build(_ root: URL) {
        func file(_ rel: String, line: Int? = nil, column: Int? = nil) -> SmartTarget {
            SmartTarget(url: root.appendingPathComponent(rel), line: line, column: column, sourcePaneID: "pane-1")
        }
        var m: [Mention] = []
        func mention(_ text: String, _ t: SmartTarget) -> (String, Int?) {
            m.append(Mention(text: text, target: t, line: 0, column: 0))
            return (text, 100 + m.count - 1)
        }
        lines = [
            [("╭─ claude ", 8), ("~/projeler/katalog", 4)],
            [],
            [("> ", 8), ("ısı araması ISI'yi bulmuyor, düzelt ve testleri çalıştır", nil)],
            [],
            [("⏺ ", 2), ("Read", nil), ("(", 8), mention("src/arama/anahtar.ts", file("src/arama/anahtar.ts")), (")", 8)],
            [("  ⎿  ", 8), ("Read 46 lines", 8)],
            [("⏺ ", 2), ("Update", nil), ("(", 8), mention("src/arama/dizin.ts", file("src/arama/dizin.ts", line: 45)), (")", 8)],
            [("  ⎿  ", 8), ("Updated ", 8), mention("src/arama/dizin.ts:45", file("src/arama/dizin.ts", line: 45)), (" with 4 additions and 1 removal", 8)],
            [("      44  ", 8), ("        const g = this.girdiler[sira]", nil)],
            [("      45  ", 8), ("        const puan = benzerlik(q, g.anahtar)", 2)],
            [],
            [("⏺ ", 2), ("Testler geçiyor: ", nil), mention("test/arama/dizin.test.ts:15", file("test/arama/dizin.test.ts", line: 15)), (" artık ISI'yi buluyor.", nil)],
            [("  Ekran görüntüsü ", nil), mention("docs/ekran/arama.png", file("docs/ekran/arama.png")), (", rapor ", nil), mention("docs/rapor.pdf", file("docs/rapor.pdf")), (".", nil)],
            [("  Göç ", nil), mention("db/migrations/", file("db/migrations")), (" altında, fiyatlar ", nil), mention("data/fiyat.csv", file("data/fiyat.csv")), (".", nil)],
            [("  Notlar ", nil), mention("README.md", file("README.md")), (" içinde; sunucu kaydı ", nil), mention("logs/sunucu.log", file("logs/sunucu.log")), (".", nil)],
            [("  Kaynak: ", nil), mention("https://vitest.dev/guide/coverage", SmartTarget(url: URL(string: "https://vitest.dev/guide/coverage")!, sourcePaneID: "pane-1")),
             (", sayfası ", nil), mention("docs/rapor.html", file("docs/rapor.html"))],
            [],
            [("─────────────────────────────────────────────────────────────────────────────", 8)],
            [("> ", 8)],
        ]
        mentions = m
    }

    private func color(_ i: Int?) -> NSColor {
        guard let i else { return NSColor(hex: theme.foreground) }
        if i >= 100 { return NSColor(hex: theme.ansi[theme.dark ? 12 : 4]) }
        return NSColor(hex: theme.ansi[i])
    }

    override func layout() {
        super.layout()
        let cw = cell
        for (y, line) in lines.enumerated() {
            var x = left
            for (text, c) in line {
                let w = CGFloat(text.count) * cw
                if let c, c >= 100 { mentions[c - 100].rect = CGRect(x: x, y: top + CGFloat(y) * row, width: w, height: row) }
                x += w
            }
        }
    }

    override func draw(_: NSRect) {
        NSColor(hex: theme.background).setFill()
        bounds.fill()
        let cw = cell
        for (y, line) in lines.enumerated() {
            var x = left
            let ry = top + CGFloat(y) * row
            for (text, c) in line {
                let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color(c), .ligature: 0]
                let w = CGFloat(text.count) * cw
                if let c, c >= 100 {
                    let i = c - 100
                    let underline = NSColor(hex: theme.ansi[theme.dark ? 12 : 4], alpha: 0.45)
                    underline.setFill()
                    CGRect(x: x, y: ry + row - 3, width: w, height: 1).fill()
                    if marked == i {
                        let mint = theme.dark ? NSColor(hex: 0x62E6C6) : NSColor(hex: 0x0A7A63)
                        mint.withAlphaComponent(0.24).setFill()
                        NSBezierPath(roundedRect: mentions[i].rect.insetBy(dx: -2, dy: 1), xRadius: 4, yRadius: 4).fill()
                        mint.setFill()
                        CGRect(x: x, y: ry + row - 3, width: w, height: 1.5).fill()
                    }
                }
                (text as NSString).draw(at: CGPoint(x: x, y: ry + 1), withAttributes: attributes)
                x += w
            }
            if y == lines.count - 1 {
                (typed as NSString).draw(at: CGPoint(x: x, y: ry + 1), withAttributes: [.font: font, .foregroundColor: NSColor(hex: theme.foreground)])
                let cx = x + CGFloat(typed.count) * cw
                NSColor(hex: theme.foreground, alpha: window?.firstResponder === self ? 0.85 : 0.35).setFill()
                if window?.firstResponder === self { CGRect(x: cx, y: ry + 2, width: cw, height: row - 4).fill() } else { NSBezierPath(rect: CGRect(x: cx + 0.5, y: ry + 2.5, width: cw - 1, height: row - 5)).stroke() }
            }
        }
    }

    override func keyDown(with event: NSEvent) {
        let s = event.characters ?? ""
        received.append(s == "\r" ? "⏎" : s == "\u{1b}" ? "esc" : s)
        if s == "\r" { typed = "" } else if s == "\u{7f}" { typed = String(typed.dropLast()) } else if s.unicodeScalars.allSatisfy({ $0.value >= 32 }) { typed += s }
        needsDisplay = true
    }

    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }

    func mention(at point: CGPoint) -> Int? { mentions.firstIndex { $0.rect.insetBy(dx: -1, dy: 0).contains(point) } }
}
