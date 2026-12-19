// The real engine, off screen: every symbol of the sample stays inside its own cell with the symbol map, in every
// monospaced font on this Mac, on 2x and 1x displays; the owner's workflow bar after ⏺ keeps its boxes apart; mapped fonts
// do not take over other scripts; emoji stay in colour. GLYPH_PICTURES=<folder> also writes the pictures (with and without
// the map).
import AppKit
@testable import EngineKit
import Foundation
@testable import GhosttyTerminalFixed
import SmartBench
import Testing

@Suite("Symbols in their cells (real engine)", .serialized)
@MainActor
struct GlyphFitRenderTests {
    // Symbols, not words. l10n-scan: off
    /// ░ is too faint to measure.
    static let unmeasured: Set<Character> = ["░"]
    /// Mapped symbols for which no installed font has a glyph that fits (the map takes the one that spills least), with
    /// how far they may reach into the next cell, in points: measured on this Mac, plus a pixel.
    static let knownOverruns: [Character: Double] = ["⧉": 6.0]
    /// A word of each script `SymbolFallback.scripts` probes.
    static let scriptWords: [UInt32: String] = [
        0x4E2D: "中文", 0xD55C: "한국어", 0x3042: "かな", 0x0E01: "ภาษา", 0x0628: "عربي", 0x05D0: "עברית", 0x0915: "हिंदी", 0x0995: "বাংলা",
        0x0B95: "தமிழ்", 0x0531: "Հայ", 0x10D0: "ქართ", 0x1200: "ሀገር",
    ]
    // l10n-scan: on

    init() { NSApplication.shared.setActivationPolicy(.prohibited) }

    func host(_ font: EngineFont, symbols: Bool, scale: Double) throws -> BenchHost {
        try BenchHost(columns: GlyphRender.columns, rows: 16, controller: GlyphRender.controller(font: font, symbols: symbols), scale: scale)
    }

    func render(_ family: String, symbols: Bool = true, size: Float = 14, scale: Double = 2, bold: Bool = false) throws -> GlyphRender.Result {
        let font = EngineFont(family: family, size: size, lineHeight: 1.4)
        let host = try host(font, symbols: symbols, scale: scale)
        defer { host.close() }
        let result = try GlyphRender.measure(host, bold: bold)
        save(result, "\(family)-\(symbols ? "after" : "before")-\(Int(size))-\(Int(scale))x\(bold ? "-bold" : "")", rows: 12)
        return result
    }

    func save(_ result: GlyphRender.Result, _ name: String, rows: Int) {
        guard let folder = ProcessInfo.processInfo.environment["GLYPH_PICTURES"] else { return }
        let url = URL(fileURLWithPath: folder).appendingPathComponent(name.replacingOccurrences(of: " ", with: "-") + ".png")
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? BenchHost.write(GlyphRender.crop(result, rows: rows), to: url)
    }

    func spill(_ result: GlyphRender.Result, _ character: Character) -> Spill { result.spills.first { $0.character == character }! }

    /// Every symbol of the sample against its own cell: the map's symbols and everything libghostty fits itself within a
    /// pixel; a mapped symbol no font fits within its pinned overrun; emoji-capable symbols left to libghostty within a
    /// cell (its own choice: ⤴ from STIX Two Math once ⏺ has loaded it).
    func check(_ result: GlyphRender.Result, family: String, label: String) {
        let mapped = Dictionary(uniqueKeysWithValues: SymbolFallback.map(family: family, size: 14).flatMap { entry in entry.codepoints.map { ($0, entry.family) } })
        let primary = SymbolFallback.Face(family: family, size: 14)!
        for spill in result.spills where !Self.unmeasured.contains(spill.character) {
            #expect(spill.inked, "\(label): \(spill)")
            let cp = spill.character.unicodeScalars.first!.value
            if let bound = Self.knownOverruns[spill.character], mapped[cp] != nil {
                #expect(Double(spill.worst) <= bound * result.scale + 1, "\(label): \(spill)")
            } else if mapped[cp] == nil, !primary.has(cp), Unicode.Scalar(cp)!.properties.isEmoji,
                      !SymbolFallback.engineFonts.contains(where: { $0.contains(cp) }), !SymbolFallback.fittedByEngine.contains(where: { $0.contains(cp) }) {
                #expect(spill.worst < result.cellWidth, "\(label): \(spill)")
            } else {
                #expect(spill.worst <= 1, "\(label): \(spill)")
            }
        }
        #expect(spill(result, "▱").worst == 0 && spill(result, "▰").worst == 0, "\(label)")
    }

    @Test("Each symbol stays in its cell, 2x and 1x", arguments: offeredHere, [2.0, 1.0])
    func symbolsStayInTheirCells(family: String, scale: Double) throws {
        check(try render(family, scale: scale), family: family, label: "\(family) \(Int(scale))x")
    }

    @Test("Bold cells draw the same mapped symbols, and they stay in their cells (Fira Code)")
    func boldCells() throws {
        let family = try #require(offeredHere.first)
        check(try render(family, bold: true), family: family, label: "\(family) bold")
    }

    @Test("Every overrun the test allows is one the map could not avoid: no candidate fits there")
    func knownOverrunsAreUnavoidable() throws {
        for family in offeredHere {
            let planner = try #require(SymbolFallback.Planner(family: family, size: 14))
            for (character, bound) in Self.knownOverruns {
                let cp = character.unicodeScalars.first!.value
                guard let mapped = planner.choice(cp)?.mapped, let face = planner.face(mapped) else { continue }
                #expect(planner.overflow(face, cp) <= bound, "\(family) \(character)")
                for name in SymbolFallback.candidates {
                    guard let other = planner.face(name), other.has(cp), planner.isSafe(other) else { continue }
                    #expect(planner.overflow(other, cp) >= planner.overflow(face, cp), "\(family) \(character): \(name) spills less")
                }
            }
        }
    }

    /// The owner's report, as Claude Code draws it: ⏺ loads STIX Two Math, and without the map every ▱ after it comes from
    /// STIX Two Math, about two cells wide, so the boxes run into each other. With the map they are Menlo's, inside their
    /// cells, at 13 and 14 pt on 2x and 1x displays.
    @Test("The owner's workflow bar after ⏺: boxes run together without the map, stay in their cells with it",
          arguments: [(Float(13), 2.0), (14, 2.0), (13, 1.0), (14, 1.0)])
    func ownersWorkflowBar(size: Float, scale: Double) throws {
        let family = "Fira Code"
        try #require(offeredHere.contains(family), "the owner's font; \(TestFonts.note)")
        let font = EngineFont(family: family, size: size, lineHeight: 1.4)
        for symbols in [false, true] {
            let host = try host(font, symbols: symbols, scale: scale)
            defer { host.close() }
            let result = try GlyphRender.measureOwnerBar(host)
            save(result, "owner-bar-\(family)-\(symbols ? "after" : "before")-\(Int(size))-\(Int(scale))x", rows: 6)
            let worst = result.spills.map(\.worst).max() ?? 0
            let inked = result.spills.allSatisfy { $0.inked }
            #expect(inked)
            let sides = result.spills.map { "\($0.left)/\($0.right)" }.joined(separator: " ")
            print("owner bar Fira Code \(size) pt \(Int(scale))x \(symbols ? "after" : "before"): cell \(result.cellWidth) px, left/right px \(sides)")
            if symbols {
                #expect(worst == 0, "\(size) pt \(Int(scale))x after: \(result.spills.filter { $0.worst > 0 })")
            } else {
                // The owner's picture: every box reaches about a cell into the next one.
                #expect(worst * 2 >= result.cellWidth, "\(size) pt \(Int(scale))x before: worst \(worst) px, cell \(result.cellWidth) px")
            }
        }
    }

    @Test("The workflow bar after ⏺ stays in its cells in every offered font, and in bold", arguments: offeredHere)
    func workflowBarEveryFont(family: String) throws {
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        for bold in [false, true] {
            let host = try host(font, symbols: true, scale: 2)
            defer { host.close() }
            let result = try GlyphRender.measureOwnerBar(host, bold: bold)
            #expect(result.spills.allSatisfy { $0.inked && $0.worst == 0 }, "\(family)\(bold ? " bold" : ""): \(result.spills.filter { $0.worst > 0 })")
        }
    }

    @Test("Without the map the engine's pick after ⏺ spills; with it the same symbols fit (PT Mono, Fira Code)")
    func mapFixesWhatTheEngineChose() throws {
        for family in ["PT Mono", "Fira Code"] where offeredHere.contains(family) {
            let before = try render(family, symbols: false), after = try render(family)
            // ※ comes from STIX Two Math once ⏺ has loaded it; libghostty's own pick in a fresh terminal is Monaco, which fits.
            #expect(spill(before, "※").worst > 1, "\(family) before: \(spill(before, "※"))")
            #expect(spill(after, "※").worst <= 1, "\(family) after: \(spill(after, "※"))")
            #expect(spill(after, "⧉").worst < spill(before, "⧉").worst, "\(family) ⧉")
        }
    }

    @Test("A font change reaches a terminal that is already open")
    func liveFontChange() throws {
        let font = EngineFont(family: "PT Mono", size: 14, lineHeight: 1.4)
        let controller = GlyphRender.controller(font: font, symbols: false)
        let host = try BenchHost(columns: GlyphRender.columns, rows: 16, controller: controller)
        defer { host.close() }
        let before = try GlyphRender.measureOwnerBar(host)
        #expect((before.spills.map(\.worst).max() ?? 0) * 2 >= before.cellWidth)
        // What `EngineAppearance.apply(font:to:)` does, with the bench's isolated settings (no pasteboard).
        #expect(controller.setTerminalConfiguration(GlyphRender.configuration(font: font)))
        host.pump(0.3)
        let after = try GlyphRender.measureOwnerBar(host)
        #expect(after.spills.allSatisfy { $0.worst == 0 }, "\(after.spills.filter { $0.worst > 0 })")
    }

    /// A mapped font answers later codepoints it has before libghostty searches the system. For every script a mapped font
    /// has (and for Chinese and Korean, the reviewer's case), the script must look the same after one symbol of every
    /// mapped font was drawn as in a fresh terminal where it is drawn alone (libghostty's own choice). Each script gets
    /// fresh terminals of its own: in one terminal the scripts would take each other's fonts.
    @Test("Scripts the font lacks look the same after every mapped font was loaded", arguments: ["Fira Code", "PT Mono"])
    func scriptsKeepTheirFonts(family: String) throws {
        try #require(offeredHere.contains(family), "\(TestFonts.note)")
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        let entries = SymbolFallback.map(family: family, size: 14)
        let preload = entries.compactMap { $0.codepoints.first.flatMap(Unicode.Scalar.init).map(String.init) }.joined(separator: " ")
        let faces = entries.compactMap { SymbolFallback.Face(family: $0.family, size: 14) }
        let primary = try #require(SymbolFallback.Face(family: family, size: 14))
        let probes = SymbolFallback.scripts.filter { cp in !primary.has(cp) && (cp == 0x4E2D || cp == 0xD55C || faces.contains { $0.has(cp) }) }
        #expect(probes.count >= 3, "\(family): \(probes.map(SymbolFallback.hex))")
        for cp in probes {
            let word = try #require(Self.scriptWords[cp])
            var frames: [[UInt8]] = []
            for first in ["", preload] {
                let host = try host(font, symbols: true, scale: 2)
                defer { host.close() }
                // The symbols in a frame of their own, so their fonts are loaded before the script is drawn.
                if !first.isEmpty { _ = try GlyphRender.draw(host, "\u{1B}[?25l\u{1B}[2J" + GlyphRender.at(0, 0) + first) }
                let (image, pixels, cw, ch, scale) = try GlyphRender.draw(host, "\u{1B}[?25l" + GlyphRender.at(2, 0) + word)
                save(GlyphRender.Result(image: image, spills: [], cellWidth: cw, cellHeight: ch, scale: scale),
                     "scripts-\(family)-\(SymbolFallback.hex(cp))-\(first.isEmpty ? "fresh" : "after-symbols")", rows: 4)
                frames.append(pixels.region(x: 0 ..< 12 * cw, y: 2 * ch ..< 3 * ch))
            }
            #expect(frames[0].contains { $0 > 60 }, "\(word) is drawn")
            #expect(frames[0] == frames[1], "\(family): a mapped font took over \(word)")
        }
    }

    /// The check above sees a takeover: with ∮ mapped to Arial Unicode MS (as the first version of the map did), 中 drawn
    /// after ∮ comes from Arial Unicode MS instead of the font libghostty picks for it.
    @Test("A font with whole scripts, once mapped, takes Chinese over (the case the safety rule prevents)")
    func takeoverIsVisible() throws {
        let family = "Fira Code"
        try #require(offeredHere.contains(family) && SymbolFallback.Face(family: "Arial Unicode MS", size: 14) != nil, "\(TestFonts.note)")
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        var frames: [[UInt8]] = []
        for mapped in [false, true] {
            let controller = GlyphRender.controller(font: font, extra: mapped ? [("font-codepoint-map", "U+222E=Arial Unicode MS")] : [])
            let host = try BenchHost(columns: GlyphRender.columns, rows: 16, controller: controller, scale: 2)
            defer { host.close() }
            _ = try GlyphRender.draw(host, "\u{1B}[?25l\u{1B}[2J" + GlyphRender.at(0, 0) + "∮")
            let (_, pixels, cw, ch, _) = try GlyphRender.draw(host, GlyphRender.at(2, 0) + "中文")
            frames.append(pixels.region(x: 0 ..< 6 * cw, y: 2 * ch ..< 3 * ch))
        }
        #expect(frames[0] != frames[1])
    }

    /// The map never names a font for an emoji-capable symbol: "⤴️" "⏺️" "▶️" stay the colour emoji (◼️ is black, so it
    /// is checked in `SymbolFallbackTests` only).
    @Test("Emoji-capable symbols with U+FE0F stay colour emoji", arguments: ["Fira Code", "PT Mono"])
    func emojiStayColour(family: String) throws {
        try #require(offeredHere.contains(family), "\(TestFonts.note)")
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        let host = try host(font, symbols: true, scale: 2)
        defer { host.close() }
        // Symbols, not words. l10n-scan: off
        let emoji = ["⤴", "⤵", "⏺", "⏸", "▶", "‼"]
        // l10n-scan: on
        var text = "\u{1B}[?25l\u{1B}[2J"
        for (index, symbol) in emoji.enumerated() { text += GlyphRender.at(2, index * 5 + 1) + symbol + "\u{FE0F}" }
        let (image, pixels, cw, ch, scale) = try GlyphRender.draw(host, text)
        save(GlyphRender.Result(image: image, spills: [], cellWidth: cw, cellHeight: ch, scale: scale), "emoji-\(family)", rows: 4)
        for (index, symbol) in emoji.enumerated() {
            var coloured = 0
            for y in 2 * ch ..< 3 * ch {
                for x in (index * 5 + 1) * cw ..< (index * 5 + 3) * cw {
                    let channels = [Int(pixels.r(x, y)), Int(pixels.g(x, y)), Int(pixels.b(x, y))]
                    if channels.max()! - channels.min()! > 60 { coloured += 1 }
                }
            }
            #expect(coloured > 20, "\(family): \(symbol)\u{FE0F} has \(coloured) coloured pixels")
        }
    }
}
