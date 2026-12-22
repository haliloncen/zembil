import AppKit
import Foundation
import PanelKit

/// The files the fake terminal talks about: written fresh into the demo's folder, never anywhere else.
enum Samples {
    static let dizin = """
    import { anahtar } from "./anahtar"
    import type { Kitap, Sonuc } from "../tipler"

    /// Yakın eşleşme eşiği: bunun altındaki benzerlikler gösterilmez.
    export const ESIK = 0.42

    /// En kısa sorgu; daha kısası boş sonuç döner.
    const EN_KISA = 2

    interface Girdi {
      kitap: Kitap
      anahtar: string
      kelimeler: string[]
    }

    export class Dizin {
      private girdiler: Girdi[] = []
      private sozluk = new Map<string, number[]>()

      constructor(kitaplar: Kitap[] = []) {
        for (const kitap of kitaplar) this.ekle(kitap)
      }

      /// Kitabı dizine ekler; başlık ve yazar katlanarak saklanır.
      ekle(kitap: Kitap): void {
        const a = anahtar(`${kitap.baslik} ${kitap.yazar}`)
        const kelimeler = a.split(/\\s+/).filter(Boolean)
        const sira = this.girdiler.push({ kitap, anahtar: a, kelimeler }) - 1
        for (const k of kelimeler) {
          const liste = this.sozluk.get(k) ?? []
          liste.push(sira)
          this.sozluk.set(k, liste)
        }
      }

      /// "ısı" ile "ISI", "iğne" ile "İĞNE" aynı sonucu verir.
      ara(sorgu: string, sinir = 20): Sonuc[] {
        const q = anahtar(sorgu)
        if (q.length < EN_KISA) return []
        const adaylar = this.adaylar(q)
        const sonuclar: Sonuc[] = []
        for (const sira of adaylar) {
          const g = this.girdiler[sira]
          const puan = benzerlik(q, g.anahtar)
          if (puan >= ESIK) sonuclar.push({ kitap: g.kitap, puan })
        }
        return sonuclar.sort((a, b) => b.puan - a.puan).slice(0, sinir)
      }

      private adaylar(q: string): Set<number> {
        const set = new Set<number>()
        for (const [k, liste] of this.sozluk) {
          if (k.startsWith(q.slice(0, 2))) for (const s of liste) set.add(s)
        }
        return set
      }

      get boyut(): number {
        return this.girdiler.length
      }
    }

    /// Ortak üç harfli parçaların oranı (0…1).
    export function benzerlik(a: string, b: string): number {
      if (a === b) return 1
      const pa = parcalar(a), pb = parcalar(b)
      let ortak = 0
      for (const p of pa) if (pb.has(p)) ortak++
      return (2 * ortak) / (pa.size + pb.size || 1)
    }

    function parcalar(s: string): Set<string> {
      const out = new Set<string>()
      const t = `  ${s} `
      for (let i = 0; i < t.length - 2; i++) out.add(t.slice(i, i + 3))
      return out
    }

    // Sıralama aynı puanda yayın yılına göre; yeni olan önce.
    export const siralama = (a: Sonuc, b: Sonuc) =>
      b.puan - a.puan || (b.kitap.yil ?? 0) - (a.kitap.yil ?? 0)
    """

    static let anahtar = #"""
    /// Arama anahtarı: Türkçe harfler katlanır, aksanlar düşer, boşluklar teke iner.
    export function anahtar(metin: string): string {
      return metin
        .toLocaleLowerCase("tr")
        .replace(/ı/g, "i")
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .replace(/\s+/g, " ")
        .trim()
    }
    """#

    static let test = """
    import { describe, expect, it } from "vitest"
    import { Dizin, ESIK, benzerlik } from "../../src/arama/dizin"

    const kitaplar = [
      { baslik: "Isı ve Işık", yazar: "Deneme", yil: 2019 },
      { baslik: "ISI", yazar: "Roman", yil: 2021 },
      { baslik: "Isıl Denge", yazar: "İnceleme", yil: 2018 },
      { baslik: "Isınan Deniz", yazar: "Roman", yil: 2023 },
      { baslik: "İğne Oyası", yazar: "El İşi", yil: 2016 },
    ]

    describe("Dizin", () => {
      const d = new Dizin(kitaplar)

      it("Türkçe büyük ve küçük harfleri eşler", () => {
        expect(d.ara("ısı").map((s) => s.kitap.baslik)).toContain("ISI")
        expect(d.ara("iğne")[0].kitap.baslik).toBe("İğne Oyası")
      })

      it("kısa sorguda boş döner", () => {
        expect(d.ara("ı")).toEqual([])
      })

      it("eşiğin altını göstermez", () => {
        for (const s of d.ara("deniz")) expect(s.puan).toBeGreaterThanOrEqual(ESIK)
      })

      it("benzerlik simetrik", () => {
        expect(benzerlik("isi", "ısı")).toBe(benzerlik("ısı", "isi"))
      })
    })
    """

    static let readme = """
    # Katalog

    Kitap kataloğu: arama, sepet ve fiyat.

    ## Arama

    - Sorgular `anahtar()` ile katlanır: **ı / I** ve **i / İ** eşleşir.
    - İki harften kısa sorgu boş sonuç döner.
    - Yakın eşleşme eşiği `ESIK`, `src/arama/dizin.ts` içinde.

    | Sorgu | Bulur |
    |-------|-------|
    | ısı   | ISI, Isı |
    | iğne  | İĞNE OYASI |

    ## Test

    ```
    pnpm vitest run test/arama
    ```
    """

    static let csv = """
    kod,ad,fiyat,para
    K-0039,Isı ve Işık,12.40,TRY
    K-0040,ISI,18.00,TRY
    K-0041,Isıl Denge,22.50,TRY
    K-0042,Isınan Deniz,15.75,TRY
    K-0043,İğne Oyası,9.90,TRY
    """

    /// A page as an agent writes one: a chart, a button and a form, all in one file.
    static let page = """
    <!doctype html>
    <html lang="tr">
    <head>
    <meta charset="utf-8">
    <title>Arama raporu</title>
    <style>
      body { font: 15px -apple-system; margin: 28px; color: #1d1d1f; background: #f7f5f0 }
      .grafik { display: flex; align-items: flex-end; gap: 10px; height: 150px }
      .grafik div { flex: 1; background: #2a66c9; border-radius: 5px 5px 0 0; transition: height .3s }
      form { display: grid; gap: 10px; max-width: 320px; margin-top: 24px }
      input, button { font: inherit; padding: 7px 10px }
    </style>
    </head>
    <body>
    <h1>Arama raporu</h1>
    <div class="grafik"></div>
    <p><button onclick="ciz()">Yeniden ölç</button> <span id="ortalama"></span></p>
    <form onsubmit="event.preventDefault(); sonuc.textContent = sorgu.value + ' için ' + sorgu.value.length * 7 + ' kitap'">
      <input id="sorgu" placeholder="Kitap ara"><button>Ara</button><output id="sonuc"></output>
    </form>
    <p><a href="../README.md">Notlar</a> · <a href="https://vitest.dev">vitest.dev</a></p>
    <script>
      const grafik = document.querySelector('.grafik')
      function ciz() {
        const sure = Array.from({ length: 8 }, () => 40 + Math.random() * 110)
        grafik.innerHTML = sure.map(s => `<div style="height:${s}px"></div>`).join('')
        ortalama.textContent = 'ortalama ' + Math.round(sure.reduce((a, b) => a + b) / 8) + ' ms'
      }
      ciz()
    </script>
    </body>
    </html>
    """

    static let migrations: [(String, String, TimeInterval)] = [
        ("0039_kupon.sql", "create table kupon (kod text primary key, oran real);\n", 3 * 86400),
        ("0040_stok_esitleme.sql", String(repeating: "update stok set adet = adet where 1 = 1;\n", count: 60), 2 * 86400),
        ("0041_onbellek.sql", "create index onbellek_anahtar on onbellek (anahtar);\n", 86400 + 3600),
        ("0042_para_birimi.sql", "alter table fiyat add column para text default 'TRY';\n", 86400),
        ("0043_arama_anahtari.sql", "alter table kitap add column anahtar text;\n", 40),
    ]

    /// Writes the sample tree into `root` (which belongs to the demo) and returns it.
    static func write(into root: URL) throws {
        let fm = FileManager.default
        func put(_ rel: String, _ text: String) throws {
            let u = root.appendingPathComponent(rel)
            try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: u)
        }
        try put("src/arama/dizin.ts", dizin + "\n")
        try put("src/arama/anahtar.ts", anahtar + "\n")
        try put("test/arama/dizin.test.ts", test + "\n")
        try put("README.md", readme + "\n")
        try put("data/fiyat.csv", csv + "\n")
        let now = Date()
        for (name, text, age) in migrations {
            try put("db/migrations/\(name)", text)
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: root.appendingPathComponent("db/migrations/\(name)").path)
        }
        // Older than "just changed" for the list, except the file Claude "edited".
        for rel in ["test/arama/dizin.test.ts", "README.md", "data/fiyat.csv"] {
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-7200)], ofItemAtPath: root.appendingPathComponent(rel).path)
        }
        try fm.createDirectory(at: root.appendingPathComponent("docs/ekran"), withIntermediateDirectories: true)
        try picture(width: 1600, height: 1000).write(to: root.appendingPathComponent("docs/ekran/arama.png"))
        try pdf().write(to: root.appendingPathComponent("docs/rapor.pdf"))
        try put("docs/rapor.html", page + "\n")
        for rel in ["src/arama/anahtar.ts", "docs/ekran/arama.png", "docs/rapor.pdf", "docs/rapor.html"] {
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-5400)], ofItemAtPath: root.appendingPathComponent(rel).path)
        }
    }

    /// A big text file of `megabytes`, lines numbered, for the measurements and the 12 MB rule.
    static func log(megabytes: Int, to url: URL) throws {
        var text = ""
        text.reserveCapacity(megabytes << 20)
        var i = 1
        while text.utf8.count < megabytes << 20 {
            text += "2026-12-18T02:\(String(format: "%02d", (i / 60) % 60)):\(String(format: "%02d", i % 60)).\(String(format: "%03d", i % 1000))Z INFO  istek \(i) GET /api/arama?q=isi 200 \(12 + i % 37) ms\n"
            i += 1
        }
        try Data(text.utf8).write(to: url)
    }

    /// A TypeScript file of about `megabytes`, made of the sample repeated.
    static func code(megabytes: Int, to url: URL) throws {
        var text = ""
        var n = 0
        while text.utf8.count < megabytes << 20 {
            text += dizin.replacingOccurrences(of: "class Dizin", with: "class Dizin\(n)") + "\n\n"
            n += 1
        }
        try Data(text.utf8).write(to: url)
    }

    /// A picture of a search screen, drawn here: covers with simple shapes, no art from elsewhere.
    static func picture(width: Int, height: Int) -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                   isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let W = CGFloat(width), H = CGFloat(height)
        NSColor(hex: 0x17181A).setFill()
        CGRect(x: 0, y: 0, width: W, height: H).fill()
        let title = NSAttributedString(string: "Kitap ara", attributes: [.font: NSFont.systemFont(ofSize: H * 0.05, weight: .semibold), .foregroundColor: NSColor(hex: 0xECECEE)])
        title.draw(at: CGPoint(x: W * 0.05, y: H * 0.86))
        NSColor(hex: 0x232427).setFill()
        NSBezierPath(roundedRect: CGRect(x: W * 0.05, y: H * 0.74, width: W * 0.9, height: H * 0.08), xRadius: 14, yRadius: 14).fill()
        NSAttributedString(string: "ısı", attributes: [.font: NSFont.systemFont(ofSize: H * 0.035), .foregroundColor: NSColor(hex: 0xECECEE)])
            .draw(at: CGPoint(x: W * 0.08, y: H * 0.758))
        let covers: [(UInt32, UInt32, UInt32, String)] = [(0xC9B48A, 0x2F4B57, 0xE9DFC7, "Isı ve Işık"), (0x3F5E4B, 0xD9C9A3, 0x1F2D24, "ISI"),
                                                          (0x1F2740, 0xE8B04B, 0x3B4A78, "Isıl Denge"), (0xD6643F, 0xF3E6CF, 0x7A2B1B, "Isınan Deniz"),
                                                          (0x9FB7C4, 0x1D3442, 0xEEF2F0, "Isı Haritası")]
        let gap = W * 0.025, cw = (W * 0.9 - gap * 4) / 5, ch = cw * 1.45
        for (i, c) in covers.enumerated() {
            let r = CGRect(x: W * 0.05 + CGFloat(i) * (cw + gap), y: H * 0.68 - ch, width: cw, height: ch)
            NSColor(hex: c.0).setFill()
            NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6).fill()
            NSColor(hex: c.1).setFill()
            NSBezierPath(ovalIn: CGRect(x: r.midX - cw * 0.3, y: r.minY + ch * 0.25, width: cw * 0.6, height: cw * 0.6)).fill()
            NSColor(hex: c.2).setFill()
            NSBezierPath(rect: CGRect(x: r.minX, y: r.minY, width: r.width, height: ch * 0.18)).fill()
            NSAttributedString(string: c.3, attributes: [.font: NSFont.systemFont(ofSize: H * 0.022, weight: .semibold), .foregroundColor: NSColor(hex: 0xECECEE)])
                .draw(at: CGPoint(x: r.minX, y: r.minY - H * 0.04))
        }
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:]) ?? Data()
    }

    static func pdf() -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let consumer = CGDataConsumer(data: data), let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        ctx.beginPDFPage(nil)
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(box)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSAttributedString(string: "Arama raporu", attributes: [.font: NSFont.systemFont(ofSize: 26, weight: .bold)]).draw(at: CGPoint(x: 56, y: 760))
        NSAttributedString(string: "Aralık 2026 · 40.000 kitap · ortalama 0,4 sn", attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.darkGray])
            .draw(at: CGPoint(x: 56, y: 736))
        for i in 0 ..< 8 {
            NSColor(hex: 0x2A66C9, alpha: 0.8).setFill()
            CGRect(x: 70 + CGFloat(i) * 56, y: 420, width: 36, height: CGFloat(60 + (i * 37) % 200)).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        ctx.endPDFPage()
        ctx.closePDF()
        return data as Data
    }
}
