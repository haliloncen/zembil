// Symbols the chosen font lacks, pinned to a font whose glyph fits one cell (libghostty's `font-codepoint-map`).
//
// Why (Ghostty e92100b: src/font/CodepointResolver.zig, Collection.zig, SharedGridSet.zig, discovery.zig and
// src/renderer/generic.zig). For a codepoint the chosen font lacks, libghostty first asks the fonts it already holds, in
// the order it loaded them: its own JetBrains Mono and Symbols Nerd Font, Apple Color Emoji, then every fallback found so
// far. Only when none of them has the codepoint does it search the system: monospace first, then the most glyphs. It scales
// the fallback to the chosen font's x-height (or ideograph width). It shrinks the glyph to the cell only in its "symbol"
// blocks (Arrows, Dingbats, Misc Symbols, Enclosed Alphanumerics, emoji, private use); everywhere else a wide glyph runs
// into the next cell.
//
// So which font draws a symbol depends on what was drawn before it. Claude Code draws ⏺ first, and only STIX Two Math has
// it, so STIX Two Math is loaded; from then on every symbol the chosen font lacks and STIX Two Math has comes from it. The
// workflow progress bar's ▱ is Menlo's in a fresh terminal (one cell), but STIX Two Math's after ⏺ (two cells), and the
// boxes run into each other (the owner's picture, Fira Code).
//
// The map pins these symbols. For every codepoint of `blocks` that neither the chosen font nor libghostty's own fonts
// have, it names libghostty's own first choice (the font a fresh terminal uses) when that glyph fits the cell, so the
// symbol looks as it does there; otherwise the first candidate whose glyph fits, or the one that spills least.
// A mapped font then also answers later codepoints it has, ahead of the system search, so a font that has whole scripts
// the chosen font lacks (中 한 ก ب …) is named only where libghostty would choose it for those scripts too.
//
// Left alone: glyphs the chosen font has, what libghostty draws itself (sprites) or takes from its own fonts, the blocks it
// shrinks to the cell, and every emoji-capable codepoint (⏺ ◼ ▶ ⤴): a map entry ignores U+FE0F and would turn "⤴️" into
// a black-and-white arrow.
import CoreText
import Foundation
import Synchronization

public enum SymbolFallback {
    /// Blocks terminal programs draw their symbols from (status marks, bars, keys, frames) and that libghostty draws at
    /// full width.
    // Unicode blocks by number. l10n-scan: off
    public static let blocks: [ClosedRange<UInt32>] = [
        0x2010 ... 0x2027, // General Punctuation: dashes, bullets, ellipsis
        0x2030 ... 0x205E, // General Punctuation: per mille … ※ ⁂
        0x2200 ... 0x22FF, // Mathematical Operators
        0x2300 ... 0x23FF, // Miscellaneous Technical: ⌘ ⌥ ⏎ ⎿ ⏵
        0x2400 ... 0x2426, // Control Pictures: ␣ ␤
        0x25A0 ... 0x25FF, // Geometric Shapes: ■ □ ▱ ▰ ◆ ● ○ ◐
        0x27C0 ... 0x27EF, // Miscellaneous Mathematical Symbols-A
        0x27F0 ... 0x27FF, // Supplemental Arrows-A
        0x2900 ... 0x297F, // Supplemental Arrows-B
        0x2980 ... 0x29FF, // Miscellaneous Mathematical Symbols-B: ⧉
        0x2A00 ... 0x2AFF, // Supplemental Mathematical Operators
        0x2B00 ... 0x2BFF, // Miscellaneous Symbols and Arrows: ⬢ ⬡ ⮐
        0x1F780 ... 0x1F7FF, // Geometric Shapes Extended
    ]

    /// Blocks whose glyphs libghostty itself shrinks to the cell (`is_symbol`, src/build/uucode_config.zig): they never run
    /// into a neighbour, so they stay out of the map (❯ ✻ ✶ ✗ → ← ★ ☐ keep the font libghostty gives them).
    public static let fittedByEngine: [ClosedRange<UInt32>] = [0x2190 ... 0x21FF, 0x2460 ... 0x24FF, 0x2600 ... 0x26FF, 0x2700 ... 0x27BF]

    /// What libghostty draws itself (its sprite face, src/font/sprite): a map entry would win over it, so these stay out.
    public static let drawnByEngine: [ClosedRange<UInt32>] = [
        0x2500 ... 0x259F, // box drawing, block elements
        0x25E2 ... 0x25E5, 0x25F8 ... 0x25FA, 0x25FF ... 0x25FF, // geometric shapes it draws
        0x2800 ... 0x28FF, // braille
        0xE000 ... 0xF8FF, // private use: powerline and Nerd Font symbols (its own symbols font)
        0x1CC00 ... 0x1CEBF, 0x1FB00 ... 0x1FBFF, // symbols for legacy computing
    ]

    /// Codepoints of `blocks` that libghostty's own fonts have: JetBrains Mono 2.304 and Symbols Nerd Font 3.4.0, built
    /// into GhosttyKit and asked right after the chosen font, before any fallback (⏻ ⏼ ⌘ ⎋ △ ▸ ◦). They do not depend on
    /// what was drawn before and they fit, so they stay out. `EngineKitTests` checks this list against the fonts in
    /// libghostty.a.
    public static let engineFonts: [ClosedRange<UInt32>] = [
        0x2010 ... 0x2011, 0x2013 ... 0x2014, 0x2016 ... 0x2016, 0x2018 ... 0x2022, 0x2024 ... 0x2024, 0x2026 ... 0x2026,
        0x2030 ... 0x2030, 0x2032 ... 0x2034, 0x2039 ... 0x203A, 0x203C ... 0x203F, 0x2044 ... 0x2046, 0x2200 ... 0x220C,
        0x220E ... 0x2213, 0x2215 ... 0x2215, 0x2218 ... 0x221A, 0x221E ... 0x221E, 0x2223 ... 0x2225, 0x2227 ... 0x222B,
        0x2234 ... 0x2239, 0x223C ... 0x223C, 0x223E ... 0x223E, 0x2243 ... 0x2243, 0x2245 ... 0x2245, 0x2247 ... 0x2249,
        0x224B ... 0x224B, 0x224D ... 0x224D, 0x2254 ... 0x2254, 0x2257 ... 0x2257, 0x225F ... 0x2265, 0x226A ... 0x2273,
        0x227A ... 0x227C, 0x2282 ... 0x2289, 0x228E ... 0x2299, 0x229B ... 0x22A5, 0x22B4 ... 0x22B4, 0x22B8 ... 0x22B8,
        0x22BB ... 0x22BD, 0x22C2 ... 0x22C4, 0x22C6 ... 0x22C6, 0x22C8 ... 0x22CA, 0x22CE ... 0x22CE, 0x22D0 ... 0x22D0,
        0x22E2 ... 0x22E2, 0x22EE ... 0x22F1, 0x2302 ... 0x2305, 0x2308 ... 0x230B, 0x2318 ... 0x2318, 0x231C ... 0x231F,
        0x2324 ... 0x2326, 0x2328 ... 0x2328, 0x232B ... 0x232B, 0x2336 ... 0x237A, 0x2389 ... 0x238B, 0x2395 ... 0x2395,
        0x239B ... 0x23AD, 0x23CE ... 0x23CE, 0x23FB ... 0x23FE, 0x2400 ... 0x2421, 0x2423 ... 0x2424, 0x25A0 ... 0x25A1,
        0x25AA ... 0x25AB, 0x25B2 ... 0x25CC, 0x25CE ... 0x25CF, 0x25D4 ... 0x25D5, 0x25E6 ... 0x25EB, 0x25EF ... 0x25EF,
        0x25F6 ... 0x25F6, 0x27C5 ... 0x27C6, 0x27DC ... 0x27DC, 0x27E6 ... 0x27EB, 0x27F5 ... 0x27F7, 0x2916 ... 0x2916,
        0x294A ... 0x294A, 0x2987 ... 0x2988, 0x2A00 ... 0x2A00, 0x2A05 ... 0x2A06, 0x2B58 ... 0x2B58,
    ]

    /// Two cells wide in libghostty (East Asian Wide) and not emoji: measured against two cells.
    public static let wide: Set<UInt32> = [0x2329, 0x232A]

    /// Tried in this order when libghostty's own choice runs over: monospace fonts first (their symbols are made for a
    /// cell), then the Mac's symbol fonts. STIX Two Math comes before Apple Symbols: once Claude Code has drawn ⏺ it draws
    /// most of these symbols already, so where its glyph fits they keep that look (⎿ ⏵). A candidate that is not installed
    /// is skipped. No font with whole scripts of its own (Arial Unicode MS has CJK, Hangul, Thai …): a mapped font also
    /// answers later codepoints it has.
    public static let candidates = ["Menlo", "Monaco", "PT Mono", "Courier New", "Andale Mono", "STIX Two Math", "Apple Symbols", "STIX Two Text",
                                    "Lucida Grande", "Geneva", "Zapf Dingbats"]

    /// One letter of each script a terminal font usually lacks: 中 한 あ ก ب א क ক க Ա ა ሀ. None of libghostty's own fonts has
    /// them. A font that has one is mapped only when libghostty would draw that script with it anyway.
    public static let scripts: [UInt32] = [0x4E2D, 0xD55C, 0x3042, 0x0E01, 0x0628, 0x05D0, 0x0915, 0x0995, 0x0B95, 0x0531, 0x10D0, 0x1200]
    // l10n-scan: on

    /// One font and the codepoints it draws for the chosen font.
    public struct Entry: Sendable, Equatable {
        public var family: String
        public var codepoints: [UInt32]

        /// Consecutive codepoints as ranges, the way the config writes them.
        public var ranges: [ClosedRange<UInt32>] {
            var result: [ClosedRange<UInt32>] = []
            for cp in codepoints.sorted() {
                if let last = result.last, last.upperBound + 1 == cp { result[result.count - 1] = last.lowerBound ... cp } else { result.append(cp ... cp) }
            }
            return result
        }
    }

    /// The map for `family` at `size` points. Empty when the family is not installed (libghostty then uses its own font).
    /// Cached per family and size: a font change costs one scan, going back costs nothing. Safe from any thread; a call
    /// that arrives while `prewarm` builds waits for that build instead of doing it twice.
    public static func map(family: String, size: Double) -> [Entry] {
        let key = cacheKey(family, size)
        if let hit = cache.withLock({ $0[key] }) { return hit }
        return building.withLock { _ in
            if let hit = cache.withLock({ $0[key] }) { return hit }
            let result = build(family: family, size: size)
            cache.withLock { $0[key] = result }
            return result
        }
    }

    /// Builds the maps for `family` at `sizes`, in that order, off the main thread, so that the first terminal and the size
    /// slider find them ready. The font catalogue costs about 50 ms once per process, each family and size 20 to 40 ms.
    public static func prewarm(family: String, sizes: [Double]) {
        let missing = sizes.filter { !isCached(family: family, size: $0) }
        guard !missing.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            for size in missing { _ = map(family: family, size: size) }
        }
    }

    /// `font-codepoint-map` values: `U+25B0-U+25B1,U+2B21=Menlo`, at most `perLine` ranges per value.
    public static func configValues(_ entries: [Entry], perLine: Int = 48) -> [String] {
        entries.flatMap { entry -> [String] in
            let ranges = entry.ranges.map { $0.count == 1 ? hex($0.lowerBound) : "\(hex($0.lowerBound))-\(hex($0.upperBound))" }
            return stride(from: 0, to: ranges.count, by: perLine).map { start in
                ranges[start ..< min(ranges.count, start + perLine)].joined(separator: ",") + "=" + entry.family
            }
        }
    }

    static func hex(_ cp: UInt32) -> String { "U+" + String(format: "%04X", cp) }

    private static let cache = Mutex<[String: [Entry]]>([:])
    private static let building = Mutex(())

    static func cacheKey(_ family: String, _ size: Double) -> String { "\(family.lowercased())|\(size)" }

    static func isCached(family: String, size: Double) -> Bool { cache.withLock { $0[cacheKey(family, size)] != nil } }

    /// Every assigned codepoint of `blocks` the map may name a font for: not drawn by libghostty itself or taken from its
    /// own fonts, and not emoji-capable.
    static let codepoints: [UInt32] = blocks.flatMap { $0 }.filter { cp in
        guard let scalar = Unicode.Scalar(cp), scalar.properties.generalCategory != .unassigned, !scalar.properties.isEmoji else { return false }
        return !drawnByEngine.contains { $0.contains(cp) } && !engineFonts.contains { $0.contains(cp) }
    }

    /// What the map decided for one codepoint, for tests and the docs.
    struct Choice: Equatable {
        /// libghostty's own first choice in a fresh terminal; nil when no installed text font has the codepoint.
        var natural: String?
        /// The family the map names; nil when the codepoint is left to libghostty.
        var mapped: String?
    }

    static func build(family: String, size: Double) -> [Entry] {
        guard let planner = Planner(family: family, size: size) else { return [] }
        var picks: [String: [UInt32]] = [:], order: [String] = []
        for cp in codepoints {
            guard let mapped = planner.choice(cp)?.mapped else { continue }
            if picks[mapped] == nil { order.append(mapped) }
            picks[mapped, default: []].append(cp)
        }
        return order.map { Entry(family: $0, codepoints: picks[$0]!) }
    }

    /// The decisions for one chosen font and size; faces are opened once each.
    final class Planner {
        let primary: Face
        private var faces: [String: Face?] = [:]
        private var safety: [String: Bool] = [:]
        private let candidateFaces: [Face]

        init?(family: String, size: Double) {
            guard let primary = Face(family: family, size: size) else { return nil }
            self.primary = primary
            candidateFaces = candidates.filter { $0.lowercased() != family.lowercased() }.compactMap { Face(family: $0, size: size) }
            for face in candidateFaces { faces[face.family] = face }
        }

        func face(_ family: String) -> Face? {
            if let known = faces[family] { return known }
            let face = Face(family: family, size: primary.size)
            faces[family] = face
            return face
        }

        /// Whether naming `face` steals no script from the font libghostty would draw it with (see `scripts`).
        func isSafe(_ face: Face) -> Bool {
            if let known = safety[face.family] { return known }
            let safe = scripts.allSatisfy { cp in
                !face.has(cp) || primary.has(cp) || Catalogue.shared.natural(cp, primary: primary)?.lowercased() == face.family.lowercased()
            }
            safety[face.family] = safe
            return safe
        }

        func overflow(_ face: Face, _ cp: UInt32) -> Double {
            primary.overflow(face.ink(cp), scaledBy: face.scale(against: primary), cells: wide.contains(cp) ? 2 : 1)
        }

        /// For a codepoint of `codepoints`; nil when the chosen font has it.
        func choice(_ cp: UInt32) -> Choice? {
            guard !primary.has(cp) else { return nil }
            let naturalName = Catalogue.shared.natural(cp, primary: primary)
            let natural = naturalName.flatMap(face)
            // libghostty's own choice when it fits, else the first candidate that does.
            var options: [(face: Face, overflow: Double)] = []
            for face in [natural].compactMap({ $0 }) + candidateFaces
                where face.has(cp) && !options.contains(where: { $0.face.family == face.family }) && isSafe(face) {
                let spill = overflow(face, cp)
                if spill == 0 { return Choice(natural: naturalName, mapped: face.family) }
                options.append((face, spill))
            }
            // Nothing fits: the one that spills least, unless libghostty's own (a font the map may not name) spills less.
            guard let least = options.min(by: { $0.overflow < $1.overflow }) else { return Choice(natural: naturalName, mapped: nil) }
            if let natural, !isSafe(natural), overflow(natural, cp) <= least.overflow { return Choice(natural: naturalName, mapped: nil) }
            return Choice(natural: naturalName, mapped: least.face.family)
        }
    }

    /// Every installed text font family, as libghostty's system search ranks them (src/font/discovery.zig
    /// `Score`): fonts with the codepoint, monospace first, then the most glyphs. Read once per process from the font
    /// descriptors; glyph counts are read only for fonts that compete.
    final class Catalogue: @unchecked Sendable {
        static let shared = Catalogue()

        struct Family {
            let name: String
            let key: String
            let monospace: Bool
            let characters: CFCharacterSet
            let descriptor: CTFontDescriptor
        }

        let families: [Family]
        private let glyphCounts = Mutex<[String: Int]>([:])

        init() {
            let all = (CTFontCollectionCreateMatchingFontDescriptors(CTFontCollectionCreateFromAvailableFonts(nil)) as? [CTFontDescriptor]) ?? []
            var byName: [String: (rank: Int, family: Family)] = [:]
            var order: [String] = []
            for descriptor in all {
                guard let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute) as? String, !name.hasPrefix("."),
                      name != "LastResort",
                      let characters = CTFontDescriptorCopyAttribute(descriptor, kCTFontCharacterSetAttribute).map({ $0 as! CFCharacterSet })
                else { continue }
                let traits = (CTFontDescriptorCopyAttribute(descriptor, kCTFontTraitsAttribute) as? [CFString: Any])?[kCTFontSymbolicTrait] as? UInt32 ?? 0
                let symbolic = CTFontSymbolicTraits(rawValue: traits)
                // libghostty skips colour fonts for text (Collection.Entry.hasCodepoint with .text).
                guard !symbolic.contains(.traitColorGlyphs) else { continue }
                let style = CTFontDescriptorCopyAttribute(descriptor, kCTFontStyleNameAttribute) as? String
                // The upright, regular face stands for the family (the search ranks matching bold and italic first).
                let rank = (symbolic.contains(.traitBold) ? 2 : 0) + (symbolic.contains(.traitItalic) ? 2 : 0) + (style == "Regular" ? 0 : 1)
                let family = Family(name: name, key: name.lowercased(), monospace: symbolic.contains(.traitMonoSpace), characters: characters,
                                    descriptor: descriptor)
                if let known = byName[name] {
                    if rank < known.rank { byName[name] = (rank, family) }
                } else {
                    byName[name] = (rank, family)
                    order.append(name)
                }
            }
            families = order.map { byName[$0]!.family }
        }

        func glyphCount(_ family: Family) -> Int {
            if let known = glyphCounts.withLock({ $0[family.name] }) { return known }
            let count = CTFontGetGlyphCount(CTFontCreateWithFontDescriptor(family.descriptor, 12, nil))
            glyphCounts.withLock { $0[family.name] = count }
            return count
        }

        /// The family libghostty's system search picks for `cp` next to `primary`; Han ideographs go to CoreText's own
        /// choice for the chosen font, as libghostty does (`discoverCodepoint`).
        func natural(_ cp: UInt32, primary: Face) -> String? {
            if (0x4E00 ... 0x9FFF).contains(cp), let scalar = Unicode.Scalar(cp) {
                let string = String(scalar) as CFString
                let font = CTFontCreateForString(primary.font, string, CFRange(location: 0, length: CFStringGetLength(string)))
                return CTFontCopyFamilyName(font) as String
            }
            let primaryKey = primary.family.lowercased()
            var best: (name: String, monospace: Bool, glyphs: Int)?
            for family in families where family.key != primaryKey && CFCharacterSetIsLongCharacterMember(family.characters, cp) {
                if let known = best, known.monospace, !family.monospace { continue }
                let glyphs = glyphCount(family)
                if best == nil || (family.monospace && !best!.monospace) || glyphs > best!.glyphs { best = (family.name, family.monospace, glyphs) }
            }
            return best?.name
        }
    }

    /// A font's metrics the way libghostty reads them (src/font/face/coretext.zig `getMetrics`, src/font/Metrics.zig).
    struct Face {
        let font: CTFont
        let family: String
        let size: Double
        let isMonospace: Bool
        /// Widest ASCII advance: libghostty's face width, and its cell width once rounded to pixels.
        let faceWidth: Double
        /// As the font defines them; nil when it does not (libghostty then moves on to the next metric).
        let exHeight: Double?
        let capHeight: Double?
        let ascent: Double
        let lineHeight: Double
        let asciiHeight: Double?
        /// Advance of 水, when the font has it and its ink is not wider than its advance.
        let icWidth: Double?
        private let characters: CFCharacterSet

        // libghostty's estimators (src/font/Metrics.zig) for a metric the font leaves out.
        var capHeightEstimate: Double { capHeight ?? 0.75 * ascent }
        var exHeightEstimate: Double { exHeight ?? 0.75 * capHeightEstimate }
        var icWidthEstimate: Double { icWidth ?? min(asciiHeight ?? 1.5 * capHeightEstimate, 2 * faceWidth) }

        /// Opens the family by its family name (not a font name), the way libghostty's discovery does; nil when it is
        /// not installed.
        init?(family: String, size: Double) {
            let descriptor = CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: family] as CFDictionary)
            let font = CTFontCreateWithFontDescriptor(descriptor, size, nil)
            // CoreText hands back another font for a family it does not know.
            guard (CTFontCopyFamilyName(font) as String).lowercased() == family.lowercased() else { return nil }
            self.font = font
            self.family = family
            self.size = size
            characters = CTFontCopyCharacterSet(font)
            isMonospace = CTFontGetSymbolicTraits(font).contains(.traitMonoSpace)
            var ascii = (32 ... 126).map { UniChar($0) }
            var glyphs = [CGGlyph](repeating: 0, count: ascii.count)
            CTFontGetGlyphsForCharacters(font, &ascii, &glyphs, ascii.count)
            var advances = [CGSize](repeating: .zero, count: glyphs.count)
            CTFontGetAdvancesForGlyphs(font, .horizontal, &glyphs, &advances, glyphs.count)
            faceWidth = Double(advances.map(\.width).max() ?? size * 0.6)
            let box = CTFontGetBoundingRectsForGlyphs(font, .horizontal, &glyphs, nil, glyphs.count)
            asciiHeight = box.height > 0 ? Double(box.height) : nil
            ascent = Double(CTFontGetAscent(font))
            lineHeight = ascent + Double(CTFontGetDescent(font) + CTFontGetLeading(font))
            let cap = Double(CTFontGetCapHeight(font)), ex = Double(CTFontGetXHeight(font))
            capHeight = cap > 0 ? cap : nil
            exHeight = ex > 0 ? ex : nil
            var water: UniChar = 0x6C34, glyph: CGGlyph = 0
            if CTFontGetGlyphsForCharacters(font, &water, &glyph, 1) {
                var advance = CGSize.zero
                CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
                let ink = CTFontGetBoundingRectsForGlyphs(font, .horizontal, &glyph, nil, 1)
                icWidth = ink.width <= advance.width ? advance.width : nil
            } else {
                icWidth = nil
            }
        }

        func glyph(_ cp: UInt32) -> CGGlyph? {
            guard CFCharacterSetIsLongCharacterMember(characters, cp) else { return nil }
            if cp < 0x10000 {
                var unit = UniChar(cp), glyph: CGGlyph = 0
                return CTFontGetGlyphsForCharacters(font, &unit, &glyph, 1) && glyph != 0 ? glyph : nil
            }
            let value = cp - 0x10000
            var units: [UniChar] = [UniChar(0xD800 + (value >> 10)), UniChar(0xDC00 + (value & 0x3FF))], glyphs: [CGGlyph] = [0, 0]
            return CTFontGetGlyphsForCharacters(font, &units, &glyphs, 2) && glyphs[0] != 0 ? glyphs[0] : nil
        }

        func has(_ cp: UInt32) -> Bool { glyph(cp) != nil }

        /// Left and right edge of the glyph's ink from the pen position, in points at `size`.
        func ink(_ cp: UInt32) -> (minX: Double, maxX: Double) {
            guard var glyph = glyph(cp) else { return (0, 0) }
            let box = CTFontGetBoundingRectsForGlyphs(font, .horizontal, &glyph, nil, 1)
            return box.isEmpty ? (0, 0) : (box.minX, box.maxX)
        }

        /// The size factor libghostty gives a fallback or mapped font (`Collection.scaleFactor` with `.ic_width`): the
        /// primary's ideograph width over this font's when this font has a usable 水, else x-height, cap height, line
        /// height, whichever this font defines first. Both faces are the same point size here.
        func scale(against primary: Face) -> Double {
            if let ic = icWidth { return primary.icWidthEstimate / ic }
            if let ex = exHeight { return primary.exHeightEstimate / ex }
            if let cap = capHeight { return primary.capHeightEstimate / cap }
            return primary.lineHeight / lineHeight
        }

        /// How far ink scaled by `scale` runs out of `cells` cells of this (primary) face, in points, after half a pixel
        /// of slack; 0 when it stays inside at both 1× and 2×. libghostty rounds the cell to whole pixels and centres the
        /// face width in it (src/font/Metrics.zig, src/font/face/coretext.zig).
        func overflow(_ ink: (minX: Double, maxX: Double), scaledBy scale: Double, cells: Int = 1) -> Double {
            guard ink.maxX > ink.minX else { return 0 }
            var worst = 0.0
            for pixels in [1.0, 2.0] {
                let face = faceWidth * pixels, cell = face.rounded()
                let dx = (cell - face) / 2
                let left = ink.minX * scale * pixels + dx, right = ink.maxX * scale * pixels + dx
                worst = max(worst, (max(-left, right - cell * Double(cells)) - 0.5) / pixels)
            }
            return worst
        }

        func fits(_ ink: (minX: Double, maxX: Double), scaledBy scale: Double, cells: Int = 1) -> Bool {
            overflow(ink, scaledBy: scale, cells: cells) == 0
        }
    }
}
