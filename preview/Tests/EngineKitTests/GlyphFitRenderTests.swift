// The real engine, off screen: every symbol of the sample stays inside its own cell with the symbol map, in every
// monospaced font on this Mac; the owner's workflow bar after ⏺ keeps its boxes apart; mapped fonts do not take over other
// scripts; emoji stay in colour. Every terminal costs about half a second, so what the map's own tests cover for every font
// (`SymbolFallbackTests`) is drawn with one. GLYPH_PICTURES=<folder> also writes the pictures.
import AppKit
@testable import EngineKit
import Foundation
@testable import GhosttyTerminalFixed
import SmartBench
import Testing
import TestWaits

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

    /// Every font on a 2x display; a 1x display and bold cells with the first one.
    nonisolated static let cases: [(String, Double, Bool)] = offeredHere.map { ($0, 2.0, false) }
        + [(offeredHere[0], 1.0, false), (offeredHere[0], 2.0, true)]

    @Test("Each symbol stays in its cell in every offered font, and so does the workflow bar after ⏺", arguments: cases)
    func symbolsStayInTheirCells(family: String, scale: Double, bold: Bool) throws {
        let label = "\(family)-\(Int(scale))x\(bold ? "-bold" : "")"
        let host = try host(EngineFont(family: family, size: 14, lineHeight: 1.4), symbols: true, scale: scale)
        defer { host.close() }
        let result = try GlyphRender.measure(host, bold: bold)
        save(result, label, rows: 12)
        check(result, family: family, label: label)
        let bar = try GlyphRender.measureOwnerBar(host, bold: bold)
        #expect(bar.spills.allSatisfy { $0.inked && $0.worst == 0 }, "\(label): \(bar.spills.filter { $0.worst > 0 })")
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
    /// cells.
    @Test("The owner's workflow bar after ⏺: boxes run together without the map, stay in their cells with it",
          arguments: [(Float(13), 2.0), (14, 1.0)])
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
            if symbols {
                #expect(worst == 0, "\(size) pt \(Int(scale))x after: \(result.spills.filter { $0.worst > 0 })")
            } else {
                // The owner's picture: every box reaches about a cell into the next one.
                #expect(worst * 2 >= result.cellWidth, "\(size) pt \(Int(scale))x before: worst \(worst) px, cell \(result.cellWidth) px")
            }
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
        // The engine takes the new font in on its own threads: drawn again until it has.
        var after = before
        runLoopUntil {
            if let drawn = try? GlyphRender.measureOwnerBar(host) { after = drawn }
            return after.spills.allSatisfy { $0.inked && $0.worst == 0 }
        }
        #expect(after.spills.allSatisfy { $0.inked && $0.worst == 0 }, "\(after.spills.filter { $0.worst > 0 })")
    }

    /// A mapped font answers later codepoints it has before libghostty searches the system. Chinese and Korean (the
    /// reviewer's case) and a script a mapped font has must look the same after one symbol of every mapped font was drawn
    /// as in a fresh terminal where they are drawn alone (libghostty's own choice). Each script gets fresh terminals of its
    /// own: in one terminal the scripts would take each other's fonts. The rule for every script and font:
    /// `SymbolFallbackTests.scriptsStayWithTheirFonts`.
    @Test("Scripts the font lacks look the same after every mapped font was loaded")
    func scriptsKeepTheirFonts() throws {
        let family = "Fira Code"
        try #require(offeredHere.contains(family), "\(TestFonts.note)")
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        let entries = SymbolFallback.map(family: family, size: 14)
        let preload = entries.compactMap { $0.codepoints.first.flatMap(Unicode.Scalar.init).map(String.init) }.joined(separator: " ")
        let faces = entries.compactMap { SymbolFallback.Face(family: $0.family, size: 14) }
        let primary = try #require(SymbolFallback.Face(family: family, size: 14))
        let probes = SymbolFallback.scripts.filter { cp in !primary.has(cp) && (cp == 0x4E2D || cp == 0xD55C || faces.contains { $0.has(cp) }) }
        #expect(probes.count >= 3, "\(family): \(probes.map(SymbolFallback.hex))")
        for cp in probes.prefix(3) {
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

    /// The map never names a font for an emoji-capable symbol: "⤴️" "⏺️" "▶️" stay the colour emoji (◼️ is black, so it
    /// is checked in `SymbolFallbackTests` only).
    @Test("Emoji-capable symbols with U+FE0F stay colour emoji")
    func emojiStayColour() throws {
        let family = "Fira Code"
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
