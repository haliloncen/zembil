import AppKit
import Foundation
import PanelKit

/// smart-demo's sample project in English, for the site's pictures (the app's own `Samples.swift` is a Turkish project):
/// a book catalog whose search folds accents. Same files, same line numbers where the session points at a line
/// (`src/search/index.ts:45`, `test/search/index.test.ts:15`), written fresh into the demo's folder, never anywhere else.
enum Samples {
    static let dizin = """
    import { searchKey } from "./key"
    import type { Book, Result } from "../types"

    /// Near-match threshold: matches below it are not shown.
    export const THRESHOLD = 0.42

    /// The shortest query; anything shorter returns nothing.
    const MIN_LENGTH = 2

    interface Entry {
      book: Book
      key: string
      words: string[]
    }

    /// Finds books by title and author, with accents and case folded.
    export class Index {
      private entries: Entry[] = []
      private byWord = new Map<string, number[]>()

      constructor(books: Book[] = []) {
        for (const book of books) this.add(book)
      }

      /// Adds a book; its title and author are stored folded.
      add(book: Book): void {
        const key = searchKey(`${book.title} ${book.author}`)
        const words = key.split(/\\s+/).filter(Boolean)
        const pos = this.entries.push({ book, key, words }) - 1
        for (const w of words) {
          const list = this.byWord.get(w) ?? []
          list.push(pos)
          this.byWord.set(w, list)
        }
      }

      /// "cafe" finds "CAFÉ", "naive" finds "Naïve".
      search(query: string, limit = 20): Result[] {
        const q = searchKey(query)
        if (q.length < MIN_LENGTH) return []
        const candidates = this.candidates(q)
        const results: Result[] = []
        for (const pos of candidates) {
          const e = this.entries[pos]
          const score = similarity(q, e.key)
          if (score >= THRESHOLD) results.push({ book: e.book, score })
        }
        return results.sort((a, b) => b.score - a.score).slice(0, limit)
      }

      private candidates(q: string): Set<number> {
        const set = new Set<number>()
        for (const [w, list] of this.byWord) {
          if (w.startsWith(q.slice(0, 2))) for (const p of list) set.add(p)
        }
        return set
      }

      get size(): number {
        return this.entries.length
      }
    }

    /// The share of three-letter pieces in common (0…1).
    export function similarity(a: string, b: string): number {
      if (a === b) return 1
      const pa = pieces(a), pb = pieces(b)
      let common = 0
      for (const p of pa) if (pb.has(p)) common++
      return (2 * common) / (pa.size + pb.size || 1)
    }

    function pieces(s: string): Set<string> {
      const out = new Set<string>()
      const t = `  ${s} `
      for (let i = 0; i < t.length - 2; i++) out.add(t.slice(i, i + 3))
      return out
    }

    // Equal scores: the newer book first.
    export const ranking = (a: Result, b: Result) =>
      b.score - a.score || (b.book.year ?? 0) - (a.book.year ?? 0)
    """

    static let anahtar = #"""
    /// The search key: case and accents folded, spaces collapsed.
    export function searchKey(text: string): string {
      return text
        .toLocaleLowerCase("en")
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .replace(/\s+/g, " ")
        .trim()
    }
    """#

    static let test = """
    import { describe, expect, it } from "vitest"
    import { Index, THRESHOLD, similarity } from "../../src/search/index"

    const books = [
      { title: "Café Society", author: "Essays", year: 2019 },
      { title: "CAFÉ", author: "Novel", year: 2021 },
      { title: "Cafés of Paris", author: "Travel", year: 2018 },
      { title: "Calm Waters", author: "Novel", year: 2023 },
      { title: "Naïve Art", author: "Crafts", year: 2016 },
    ]

    describe("Index", () => {
      const index = new Index(books)

      it("matches accented and plain letters", () => {
        expect(index.search("cafe").map((r) => r.book.title)).toContain("CAFÉ")
        expect(index.search("naive")[0].book.title).toBe("Naïve Art")
      })

      it("returns nothing for a short query", () => {
        expect(index.search("c")).toEqual([])
      })

      it("hides matches below the threshold", () => {
        for (const r of index.search("waters")) expect(r.score).toBeGreaterThanOrEqual(THRESHOLD)
      })

      it("similarity is symmetric", () => {
        expect(similarity("cafe", "café")).toBe(similarity("café", "cafe"))
      })
    })
    """

    static let readme = """
    # Catalog

    A book catalog: search, cart and prices.

    ## Search

    - Queries are folded with `searchKey()`: **é / E** and **ï / i** match.
    - Queries shorter than two letters return nothing.
    - The near-match threshold is `THRESHOLD`, in `src/search/index.ts`.

    | Query | Finds |
    |-------|-------|
    | cafe  | CAFÉ, Café Society |
    | naive | Naïve Art |

    ## Tests

    ```
    pnpm vitest run test/search
    ```
    """

    static let csv = """
    code,title,price,currency
    K-0039,Café Society,12.40,USD
    K-0040,CAFÉ,18.00,USD
    K-0041,Cafés of Paris,22.50,USD
    K-0042,Calm Waters,15.75,USD
    K-0043,Naïve Art,9.90,USD
    """

    static let migrations: [(String, String, TimeInterval)] = [
        ("0039_coupons.sql", "create table coupon (code text primary key, rate real);\n", 3 * 86400),
        ("0040_stock_sync.sql", String(repeating: "update stock set count = count where 1 = 1;\n", count: 60), 2 * 86400),
        ("0041_cache.sql", "create index cache_key on cache (key);\n", 86400 + 3600),
        ("0042_currency.sql", "alter table price add column currency text default 'USD';\n", 86400),
        ("0043_search_key.sql", "alter table book add column search_key text;\n", 40),
    ]

    /// Writes the sample tree into `root` (which belongs to the demo) and returns it.
    static func write(into root: URL) throws {
        let fm = FileManager.default
        func put(_ rel: String, _ text: String) throws {
            let u = root.appendingPathComponent(rel)
            try fm.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: u)
        }
        try put("src/search/index.ts", dizin + "\n")
        try put("src/search/key.ts", anahtar + "\n")
        try put("test/search/index.test.ts", test + "\n")
        try put("README.md", readme + "\n")
        try put("data/prices.csv", csv + "\n")
        let now = Date()
        for (name, text, age) in migrations {
            try put("db/migrations/\(name)", text)
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: root.appendingPathComponent("db/migrations/\(name)").path)
        }
        // Older than "just changed" for the list, except the file Claude "edited".
        for rel in ["test/search/index.test.ts", "README.md", "data/prices.csv"] {
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-7200)], ofItemAtPath: root.appendingPathComponent(rel).path)
        }
        try fm.createDirectory(at: root.appendingPathComponent("docs/screens"), withIntermediateDirectories: true)
        try picture(width: 1600, height: 1000).write(to: root.appendingPathComponent("docs/screens/search.png"))
        try pdf().write(to: root.appendingPathComponent("docs/report.pdf"))
        for rel in ["src/search/key.ts", "docs/screens/search.png", "docs/report.pdf"] {
            try fm.setAttributes([.modificationDate: now.addingTimeInterval(-5400)], ofItemAtPath: root.appendingPathComponent(rel).path)
        }
    }

    /// A big text file of `megabytes`, lines numbered.
    static func log(megabytes: Int, to url: URL) throws {
        var text = ""
        text.reserveCapacity(megabytes << 20)
        var i = 1
        while text.utf8.count < megabytes << 20 {
            text += "2026-12-18T02:\(String(format: "%02d", (i / 60) % 60)):\(String(format: "%02d", i % 60)).\(String(format: "%03d", i % 1000))Z INFO  request \(i) GET /api/search?q=cafe 200 \(12 + i % 37) ms\n"
            i += 1
        }
        try Data(text.utf8).write(to: url)
    }

    /// A TypeScript file of about `megabytes`, made of the sample repeated.
    static func code(megabytes: Int, to url: URL) throws {
        var text = ""
        var n = 0
        while text.utf8.count < megabytes << 20 {
            text += dizin.replacingOccurrences(of: "class Index", with: "class Index\(n)") + "\n\n"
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
        let title = NSAttributedString(string: "Search books", attributes: [.font: NSFont.systemFont(ofSize: H * 0.05, weight: .semibold), .foregroundColor: NSColor(hex: 0xECECEE)])
        title.draw(at: CGPoint(x: W * 0.05, y: H * 0.86))
        NSColor(hex: 0x232427).setFill()
        NSBezierPath(roundedRect: CGRect(x: W * 0.05, y: H * 0.74, width: W * 0.9, height: H * 0.08), xRadius: 14, yRadius: 14).fill()
        NSAttributedString(string: "cafe", attributes: [.font: NSFont.systemFont(ofSize: H * 0.035), .foregroundColor: NSColor(hex: 0xECECEE)])
            .draw(at: CGPoint(x: W * 0.08, y: H * 0.758))
        let covers: [(UInt32, UInt32, UInt32, String)] = [(0xC9B48A, 0x2F4B57, 0xE9DFC7, "Café Society"), (0x3F5E4B, 0xD9C9A3, 0x1F2D24, "CAFÉ"),
                                                          (0x1F2740, 0xE8B04B, 0x3B4A78, "Cafés of Paris"), (0xD6643F, 0xF3E6CF, 0x7A2B1B, "Calm Waters"),
                                                          (0x9FB7C4, 0x1D3442, 0xEEF2F0, "Café Map")]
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
        NSAttributedString(string: "Search report", attributes: [.font: NSFont.systemFont(ofSize: 26, weight: .bold)]).draw(at: CGPoint(x: 56, y: 760))
        NSAttributedString(string: "December 2026 · 40,000 books · 0.4 s on average", attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.darkGray])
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
