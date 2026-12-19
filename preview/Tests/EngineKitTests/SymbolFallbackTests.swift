// The symbol map: which codepoints a font lacks, which font draws them instead, and what the engine's config says.
import CoreText
@testable import EngineKit
import Foundation
import Testing

// Font family names and symbols, not words. l10n-scan: off
/// Fonts that come with macOS, and Fira Code when it is installed or registered for the run (the settings offer every
/// installed monospaced family). The run's own fonts (`TestFonts`) are registered before the first family is opened.
let systemMonospaced = ["Menlo", "Monaco", "Andale Mono", "Courier New", "PT Mono"]
let offeredHere: [String] = {
    _ = TestFonts.registration
    return (["Fira Code"] + systemMonospaced).filter { SymbolFallback.Face(family: $0, size: 14) != nil }
}()

func scalar(_ character: Character) -> UInt32 { character.unicodeScalars.first!.value }

func mappedFamilies(_ family: String, size: Double = 14) -> [UInt32: String] {
    Dictionary(uniqueKeysWithValues: SymbolFallback.map(family: family, size: size).flatMap { entry in entry.codepoints.map { ($0, entry.family) } })
}

@Suite("Symbol fallback map")
struct SymbolFallbackTests {
    @Test("Every mapped codepoint is one the chosen font lacks, outside what the engine draws, fits or shrinks itself, never emoji-capable",
          arguments: offeredHere)
    func mapsOnlyWhatTheFontLacks(family: String) throws {
        let primary = try #require(SymbolFallback.Face(family: family, size: 14))
        let entries = SymbolFallback.map(family: family, size: 14)
        var seen = Set<UInt32>()
        for entry in entries {
            #expect(entry.family.lowercased() != family.lowercased())
            let face = try #require(SymbolFallback.Face(family: entry.family, size: 14), "\(entry.family) is installed")
            for cp in entry.codepoints {
                #expect(!primary.has(cp), "\(family) has \(SymbolFallback.hex(cp)) itself")
                #expect(face.has(cp), "\(entry.family) lacks \(SymbolFallback.hex(cp))")
                #expect(!SymbolFallback.drawnByEngine.contains { $0.contains(cp) })
                #expect(!SymbolFallback.engineFonts.contains { $0.contains(cp) })
                #expect(!SymbolFallback.fittedByEngine.contains { $0.contains(cp) })
                #expect(Unicode.Scalar(cp)?.properties.isEmoji == false, "\(SymbolFallback.hex(cp)) is emoji-capable")
                #expect(seen.insert(cp).inserted, "\(SymbolFallback.hex(cp)) is mapped twice")
            }
        }
    }

    /// The owner's report: ▱ is Menlo's in a fresh terminal, STIX Two Math's after ⏺ (which only STIX Two Math has).
    @Test("The progress bar's boxes are pinned to Menlo, libghostty's own pick, which fits; ⏺ is what loads STIX Two Math")
    func boxesComeFromMenlo() throws {
        let lacking = offeredHere.filter { family in
            let face = SymbolFallback.Face(family: family, size: 14)!
            return !face.has(0x25B0) && !face.has(0x25B1)
        }
        try #require(!lacking.isEmpty, "Fira Code, PT Mono and Courier New lack ▱ ▰")
        for family in lacking {
            let mapped = mappedFamilies(family)
            #expect(mapped[0x25B0] == "Menlo" && mapped[0x25B1] == "Menlo", "\(family)")
            let planner = try #require(SymbolFallback.Planner(family: family, size: 14))
            #expect(planner.choice(0x25B1)?.natural == "Menlo", "\(family): libghostty's own pick")
            let primary = planner.primary, menlo = try #require(SymbolFallback.Face(family: "Menlo", size: 14))
            #expect(primary.fits(menlo.ink(0x25B1), scaledBy: menlo.scale(against: primary)))
            // ⏺ is libghostty's to draw (emoji-capable); the only text font with it is STIX Two Math, whose ▱ runs over.
            #expect(SymbolFallback.Catalogue.shared.natural(scalar("⏺"), primary: primary) == "STIX Two Math")
            let stix = try #require(SymbolFallback.Face(family: "STIX Two Math", size: 14))
            #expect(stix.has(0x25B1) && primary.overflow(stix.ink(0x25B1), scaledBy: stix.scale(against: primary)) > primary.faceWidth / 2)
        }
    }

    @Test("Menlo keeps its own boxes; nothing is mapped to Menlo for Menlo")
    func fontWithTheGlyphIsLeftAlone() {
        let entries = SymbolFallback.map(family: "Menlo", size: 14)
        #expect(!entries.contains { $0.family == "Menlo" })
        #expect(!entries.contains { $0.codepoints.contains(0x25B1) || $0.codepoints.contains(0x25B0) })
    }

    @Test("A symbol keeps libghostty's own pick wherever that pick fits and steals no script", arguments: offeredHere)
    func ownPickKept(family: String) throws {
        let planner = try #require(SymbolFallback.Planner(family: family, size: 14))
        var kept = 0
        for (cp, mapped) in mappedFamilies(family) {
            let choice = try #require(planner.choice(cp))
            #expect(choice.mapped == mapped)
            guard let natural = choice.natural, let face = planner.face(natural), planner.isSafe(face), planner.overflow(face, cp) == 0 else { continue }
            #expect(mapped == natural, "\(family) \(SymbolFallback.hex(cp)): \(mapped) instead of \(natural)")
            kept += 1
        }
        #expect(kept > 50, "\(family): \(kept)")
    }

    @Test("Emoji-capable symbols are never mapped: a map entry would also take \"⤴️\" from the emoji font")
    func emojiCapableSymbols() {
        for family in offeredHere {
            let mapped = Set(SymbolFallback.map(family: family, size: 14).flatMap(\.codepoints))
            for character in "⤴⤵⏺⏸⏹◼◻▶◀▪▫‼⁉⬆⬇⬅⬛⭐✅" {
                #expect(!mapped.contains(scalar(character)), "\(family) \(character)")
            }
        }
        #expect(!SymbolFallback.codepoints.contains { Unicode.Scalar($0)!.properties.isEmoji })
        #expect(SymbolFallback.codepoints.contains(scalar("▱")) && SymbolFallback.codepoints.contains(scalar("⧉")))
    }

    @Test("What libghostty draws itself, takes from its own fonts or shrinks to the cell is never in the list")
    func engineRangesAreLeftOut() {
        let list = Set(SymbolFallback.codepoints)
        // Sprites.
        for cp in [0x2500, 0x256D, 0x2588, 0x2591, 0x259F, 0x25E2, 0x25F8, 0x25FF, 0x2800, 0x280B, 0xE0B0, 0x1FB00] as [UInt32] {
            #expect(!list.contains(cp), "\(SymbolFallback.hex(cp))")
        }
        // Its own JetBrains Mono and Symbols Nerd Font, and the blocks it shrinks (Arrows, Dingbats, Misc Symbols, Enclosed
        // Alphanumerics).
        for character in "⏻⏼⌘⌥⎋△▸◦⋯❯✻✶✢✗✓→⇧★☐①" {
            #expect(!list.contains(scalar(character)), "\(character)")
        }
        for character in "▱▰⎿⏵⧉※⬢⬡∮" {
            #expect(list.contains(scalar(character)), "\(character)")
        }
    }

    @Test("A glyph wider than the cell is not taken when a narrower one exists; none fitting gives the least spill")
    func fitDecides() throws {
        let family = try #require(offeredHere.first { !SymbolFallback.Face(family: $0, size: 14)!.has(scalar("⧉")) })
        // ⧉: STIX Two Math (libghostty's own pick) runs most of a cell into the next one; Apple Symbols less.
        let planner = try #require(SymbolFallback.Planner(family: family, size: 14))
        #expect(planner.choice(scalar("⧉"))?.natural == "STIX Two Math")
        #expect(mappedFamilies(family)[scalar("⧉")] == "Apple Symbols")
        let apple = try #require(planner.face("Apple Symbols")), stix = try #require(planner.face("STIX Two Math"))
        #expect(planner.overflow(apple, scalar("⧉")) < planner.overflow(stix, scalar("⧉")))
        // ⎿ (Claude Code's tool-result connector): libghostty's own pick Hiragino Sans runs over, STIX Two Math (what Claude
        // Code shows once ⏺ has loaded it) fits and comes before Apple Symbols.
        if let mapped = mappedFamilies(family)[scalar("⎿")] { #expect(mapped == "STIX Two Math", "\(family) ⎿") }
    }

    @Test("A mapped font never has a script the chosen font lacks unless libghostty draws that script with it anyway",
          arguments: offeredHere)
    func scriptsStayWithTheirFonts(family: String) throws {
        let planner = try #require(SymbolFallback.Planner(family: family, size: 14))
        #expect(!SymbolFallback.candidates.contains("Arial Unicode MS"))
        for name in Set(SymbolFallback.map(family: family, size: 14).map(\.family)) {
            let face = try #require(planner.face(name))
            for cp in SymbolFallback.scripts where face.has(cp) && !planner.primary.has(cp) {
                #expect(SymbolFallback.Catalogue.shared.natural(cp, primary: planner.primary) == name, "\(family): \(name) has \(SymbolFallback.hex(cp))")
            }
        }
        // Arial Unicode MS has 中 한 ก …: never safe next to a font without them.
        if let arial = planner.face("Arial Unicode MS"), !planner.primary.has(0x4E2D) { #expect(!planner.isSafe(arial)) }
    }

    @Test("Overflow: inside the cell is 0, half a pixel of slack, beyond counts at the worse of 1× and 2×; wide ones get two cells")
    func overflowMeasure() throws {
        let menlo = try #require(SymbolFallback.Face(family: "Menlo", size: 14))
        #expect(menlo.overflow((0, menlo.faceWidth), scaledBy: 1) == 0)
        #expect(menlo.overflow((0.1, 8), scaledBy: 1) == 0)
        #expect(menlo.overflow((0, menlo.faceWidth + 2), scaledBy: 1) > 1.5)
        #expect(menlo.overflow((-1.5, 5), scaledBy: 1) > 0.9)
        #expect(menlo.overflow((0, 7), scaledBy: 1.5) > 0)
        #expect(menlo.overflow((0, 0), scaledBy: 1) == 0)
        #expect(menlo.overflow((0, menlo.faceWidth * 1.8), scaledBy: 1, cells: 2) == 0)
        #expect(menlo.overflow((0, menlo.faceWidth * 1.8), scaledBy: 1) > 0)
        // 〈 〉 are two cells wide in libghostty: the planner measures them against two.
        let planner = try #require(SymbolFallback.Planner(family: "PT Mono", size: 14))
        if let stix = planner.face("STIX Two Math"), stix.has(0x2329) {
            #expect(planner.overflow(stix, 0x2329) == planner.primary.overflow(stix.ink(0x2329), scaledBy: stix.scale(against: planner.primary), cells: 2))
        }
    }

    @Test("Unknown family: no map, so libghostty's own fallback stays; a family is opened by its family name")
    func unknownFamily() {
        #expect(SymbolFallback.map(family: "No Such Family Anywhere", size: 14).isEmpty)
        #expect(SymbolFallback.Face(family: "Menlo", size: 14)?.family == "Menlo")
        // A font's own name is not a family name.
        #expect(SymbolFallback.Face(family: "Menlo-Bold", size: 14) == nil)
    }

    /// CI's Fira Code reaches the run this way (`TestFonts`); without the variable there is nothing to register.
    @Test("The run's own fonts (ZEMBIL_TEST_FONTS) are registered for this process and open by their family name")
    func runFontsAreRegistered() throws {
        let registration = TestFonts.registration
        #expect(registration.failures.isEmpty, "\(TestFonts.note)")
        guard let folder = TestFonts.folder else {
            #expect(registration.registered.isEmpty)
            return
        }
        #expect(!registration.registered.isEmpty, "\(TestFonts.note)")
        for name in registration.registered {
            let url = URL(fileURLWithPath: folder).appendingPathComponent(name)
            let descriptors = try #require(CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor], "\(name)")
            #expect(!descriptors.isEmpty, "\(name)")
            for descriptor in descriptors {
                let family = try #require(CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute) as? String, "\(name)")
                #expect(SymbolFallback.Face(family: family, size: 14) != nil, "\(name): \(family) does not open by its family name")
                #expect(offeredHere.contains(family) || !(["Fira Code"] + systemMonospaced).contains(family), "\(name): \(family)")
            }
        }
    }

    /// Cost: about 100 ms in a debug build on its own (the font catalogue loaded), about 15 ms in release; with the other
    /// tests running in parallel several times that. The bound catches a build that walks every font for every codepoint.
    @Test("Built once per font and size, and cheap")
    func cached() throws {
        let family = try #require(offeredHere.last)
        let size = 13.75
        _ = SymbolFallback.Catalogue.shared
        #expect(!SymbolFallback.isCached(family: family, size: size))
        let clock = ContinuousClock()
        var built: [SymbolFallback.Entry] = []
        let cold = clock.measure { built = SymbolFallback.build(family: family, size: size) }
        let first = SymbolFallback.map(family: family, size: size)
        #expect(SymbolFallback.isCached(family: family, size: size))
        var second: [SymbolFallback.Entry] = []
        let warm = clock.measure { second = SymbolFallback.map(family: family, size: size) }
        #expect(first == built && first == second)
        #expect(cold < .seconds(1.5), "built in \(cold)")
        #expect(warm < .milliseconds(5), "cache hit in \(warm)")
        print("SymbolFallback \(family) \(size): built in \(cold), cache hit in \(warm)")
    }

    @Test("prewarm builds the maps off the main thread")
    func prewarm() async throws {
        let family = try #require(offeredHere.first)
        let sizes = [11.25, 11.5]
        #expect(sizes.allSatisfy { !SymbolFallback.isCached(family: family, size: $0) })
        SymbolFallback.prewarm(family: family, sizes: sizes)
        for _ in 0 ..< 100 where !sizes.allSatisfy({ SymbolFallback.isCached(family: family, size: $0) }) {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(sizes.allSatisfy { SymbolFallback.isCached(family: family, size: $0) })
        #expect(SymbolFallback.map(family: family, size: 11.25) == SymbolFallback.build(family: family, size: 11.25))
    }

    @Test("Consecutive codepoints become ranges; config values are U+XXXX-U+YYYY,…=family, split into lines")
    func configValues() {
        let entry = SymbolFallback.Entry(family: "Menlo", codepoints: [0x25B1, 0x25B0, 0x2192, 0x2190, 0x2191, 0x23FA])
        #expect(entry.ranges == [0x2190 ... 0x2192, 0x23FA ... 0x23FA, 0x25B0 ... 0x25B1])
        #expect(SymbolFallback.configValues([entry]) == ["U+2190-U+2192,U+23FA,U+25B0-U+25B1=Menlo"])
        let other = SymbolFallback.Entry(family: "Apple Symbols", codepoints: [0x29C9])
        #expect(SymbolFallback.configValues([entry, other], perLine: 2)
            == ["U+2190-U+2192,U+23FA=Menlo", "U+25B0-U+25B1=Menlo", "U+29C9=Apple Symbols"])
        #expect(SymbolFallback.configValues([]).isEmpty)
    }

    @Test("Both engine configurations carry the map, for the app and for benches", arguments: offeredHere)
    @MainActor
    func engineConfiguration(family: String) {
        let font = EngineFont(family: family, size: 14, lineHeight: 1.4)
        let expected = SymbolFallback.configValues(SymbolFallback.map(family: family, size: 14)).map { "font-codepoint-map = \($0)" }
        for rendered in [EngineAppearance.overrides(font: font).rendered, EngineAppearance.isolatedOverrides(font: font).rendered] {
            let lines = rendered.split(separator: "\n").map(String.init).filter { $0.hasPrefix("font-codepoint-map") }
            #expect(lines == expected)
            #expect(rendered.contains("font-family = \(family)"))
        }
        if !SymbolFallback.Face(family: family, size: 14)!.has(0x25B1) {
            // ▰ ▱ sit in a Menlo range (U+25B0-U+25B1, or a longer one when the font lacks their neighbours too).
            let covered = expected.filter { $0.hasSuffix("=Menlo") }.flatMap { line in
                line.dropFirst("font-codepoint-map = ".count).split(separator: "=")[0].split(separator: ",").map { item in
                    let ends = item.split(separator: "-").compactMap { UInt32($0.dropFirst(2), radix: 16) }
                    return ends[0] ... ends[ends.count - 1]
                }
            }
            #expect(covered.contains { $0.contains(0x25B0) } && covered.contains { $0.contains(0x25B1) }, "\(family)")
        }
    }

    /// `engineFonts` against the fonts GhosttyKit carries: JetBrains Mono and Symbols Nerd Font, found in libghostty.a by
    /// their sfnt headers. A libghostty update that changes them fails here.
    @Test("engineFonts is exactly what libghostty's own fonts have in the blocks", .enabled(if: EmbeddedFonts.archive != nil))
    func engineFontsMatchLibghostty() throws {
        let fonts = try EmbeddedFonts.load()
        let jetbrains = try #require(fonts.first { CTFontCopyFamilyName($0) as String == "JetBrains Mono" && !CTFontGetSymbolicTraits($0).contains(.traitItalic) })
        let nerd = try #require(fonts.first { CTFontCopyFamilyName($0) as String == "Symbols Nerd Font" })
        let sets = [jetbrains, nerd].map { CTFontCopyCharacterSet($0) }
        let have = Set(SymbolFallback.blocks.flatMap { $0 }.filter { cp in sets.contains { CFCharacterSetIsLongCharacterMember($0, cp) } })
        let table = Set(SymbolFallback.engineFonts.flatMap { $0 })
        #expect(have == table, "missing \(have.subtracting(table).sorted().map(SymbolFallback.hex)), extra \(table.subtracting(have).sorted().map(SymbolFallback.hex))")
        // None of them has the scripts the safety rule probes (they never answer before a mapped font there).
        for cp in SymbolFallback.scripts { #expect(!sets.contains { CFCharacterSetIsLongCharacterMember($0, cp) }, "\(SymbolFallback.hex(cp))") }
    }
}

/// The fonts built into libghostty.a (GhosttyKit.xcframework in the package's build folder).
enum EmbeddedFonts {
    static let archive: URL? = {
        let preview = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let url = preview.appendingPathComponent(".build/artifacts/libghostty-spm/libghostty/GhosttyKit.xcframework/macos-arm64_x86_64/libghostty.a")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }()

    /// Every TrueType font in the archive: an sfnt header (version 1.0, a sane table count, readable table tags, a cmap)
    /// whose tables CoreText can open.
    static func load() throws -> [CTFont] {
        guard let archive else { return [] }
        let data = try Data(contentsOf: archive, options: .alwaysMapped)
        var fonts: [CTFont] = [], seen = Set<String>()
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let bytes = raw.bindMemory(to: UInt8.self)
            func u16(_ at: Int) -> Int { Int(bytes[at]) << 8 | Int(bytes[at + 1]) }
            func u32(_ at: Int) -> Int { u16(at) << 16 | u16(at + 2) }
            var offset = 0
            while offset + 12 < bytes.count {
                guard let hit = memchr(raw.baseAddress! + offset, 0x01, bytes.count - offset) else { break }
                let at = raw.baseAddress!.distance(to: UnsafeRawPointer(hit)) - 1
                offset = at + 2
                guard at >= 0, at + 12 < bytes.count, bytes[at] == 0, bytes[at + 2] == 0, bytes[at + 3] == 0 else { continue }
                let tables = u16(at + 4)
                guard (8 ... 40).contains(tables), at + 12 + tables * 16 < bytes.count else { continue }
                var end = 0, tags = Set<String>(), readable = true
                for index in 0 ..< tables {
                    let record = at + 12 + index * 16
                    let tag = String(bytes: (0 ..< 4).map { bytes[record + $0] }, encoding: .ascii) ?? ""
                    guard tag.count == 4, tag.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "/" || $0 == " " }) else { readable = false; break }
                    tags.insert(tag)
                    end = max(end, u32(record + 8) + u32(record + 12))
                }
                guard readable, tags.contains("cmap"), tags.contains("name"), at + end <= bytes.count else { continue }
                let blob = Data(bytes: raw.baseAddress! + at, count: end) as CFData
                guard let descriptor = CTFontManagerCreateFontDescriptorFromData(blob) else { continue }
                let font = CTFontCreateWithFontDescriptor(descriptor, 14, nil)
                if seen.insert(CTFontCopyPostScriptName(font) as String).inserted { fonts.append(font) }
                offset = at + end
            }
        }
        return fonts
    }
}

// l10n-scan: on
