// The real engine draws symbols off screen; each glyph's ink is measured against its own cell.
// Every symbol is drawn twice side by side, the first in pure red and the second in pure green, between spaces:
// a glyph that is wider than its cell puts red ink into the green cell (or green into the next space) and shows here.
// A run of the same symbol (a progress bar) is drawn in red, green and blue in turn, so each glyph is told from its
// neighbours.
import AppKit
@testable import EngineKit
import Foundation
@testable import GhosttyTerminalFixed
import SmartBench
import TestWaits

/// How far one drawn glyph reaches outside its cell, in pixels of the engine's frame.
struct Spill: CustomStringConvertible {
    var character: Character
    var left: Int
    var right: Int
    var inked: Bool
    var worst: Int { max(left, right) }
    var description: String {
        let hex = character.unicodeScalars.map { String(format: "U+%04X", $0.value) }.joined(separator: " ")
        return "\(character) \(hex) left \(left) right \(right)\(inked ? "" : " (no ink)")"
    }
}

@MainActor
enum GlyphRender {
    /// The symbols Claude Code draws in its interface (status marks, spinner frames, bars, keys, frames), collected from the
    /// strings of version 2.1.353, plus the owner's progress bar ▱▰ and a few that other TUIs use. Box drawing, blocks and
    /// braille are in it too, though the engine draws them itself: they must stay inside their cells as well.
    // Symbols, not words. l10n-scan: off
    static let sample: [Character] = Array(
        "▱▰▭▯▮▢▣◻◼■□▪▫◆◇●○◯◉◐◔▸▶▼▾◀▲⏺⎿⏵⏸⏹⏻⏼⏎⌘⌥⌃⇧✻✳✶✢✽✦★☐☑☒✓✔✗✘✕⚠⧉※…→←↑↓↔⤴·•∙⋯❯›≈≤≥×█░▒▓▐▛▜▌▝▘│─╭╮╰╯├└⠋⠹"
    )
    /// A progress bar and the marks around it, as Claude Code draws them, for the pictures.
    static let showcase = "▱▱▱▱▰▰▰ █ ■□▪▫◆◇●○ ⏺ ⎿ ✻ ✳ ✶ ★ ☐ ☑ ✓ ✗ → ← ↑ ↓ ⏵⏵ … │ ─ ╭╮╰╯"

    /// The owner's screen (Claude Code 2.1.353, a workflow running): Claude Code's ⏺ comes first, then the workflow's line
    /// with its bar of 20 ▱.
    static let ownerFirstLine = "⏺ Running 1 workflow…"
    static let ownerBar = String(repeating: "▱", count: 20)
    static let ownerLine = "○ zembil-account-history  \(ownerBar) 0/1 · 21m29s · ↓ 222.3k tokens"
    /// Where the bar starts in `ownerLine`.
    static let ownerBarColumn = 26
    // l10n-scan: on

    static let columns = 80
    static let perRow = 16

    static let red = (255, 0, 0), green = (0, 255, 0), blue = (0, 0, 255)

    /// A controller of its own per call (one ghostty app, so one font grid), so nothing leaks into the shared bench
    /// controller or between calls. `symbols: false` drops the symbol map, which is the engine as it was before it.
    static func controller(font: EngineFont, symbols: Bool = true) -> TerminalController {
        let controller = EngineAppearance.makeController(theme: .wombat, font: font)
        controller.setTerminalConfiguration(configuration(font: font, symbols: symbols))
        return controller
    }

    static func configuration(font: EngineFont, symbols: Bool = true) -> TerminalConfiguration {
        var commands = EngineAppearance.isolatedOverrides(font: font).commands
        if !symbols { commands.removeAll { if case .custom("font-codepoint-map", _) = $0 { true } else { false } } }
        return TerminalConfiguration(commands: commands)
    }

    /// Where the red one of a pair sits (row, column from 0); the green one is right of it, spaces around both.
    static func place(_ index: Int) -> (row: Int, column: Int) { (2 + (index / perRow) * 2, (index % perRow) * 5 + 1) }

    static func color(_ rgb: (Int, Int, Int)) -> String { "\u{1B}[38;2;\(rgb.0);\(rgb.1);\(rgb.2)m" }

    static func at(_ row: Int, _ column: Int) -> String { "\u{1B}[\(row + 1);\(column + 1)H" }

    /// The screen: the showcase line, then the sample in red-green pairs, 16 per row, each pair placed by the cursor.
    /// `bold` draws the pairs in bold cells.
    static func screen(_ sample: [Character], bold: Bool = false) -> String {
        var text = "\u{1B}[?25l\u{1B}[2J" + at(0, 1) + showcase
        for (index, character) in sample.enumerated() {
            let (row, column) = place(index)
            text += at(row, column) + (bold ? "\u{1B}[1m" : "") + color(red) + "\(character)" + color(green) + "\(character)\u{1B}[0m"
        }
        return text
    }

    /// The owner's screen in two frames, as Claude Code draws it: ⏺ first (a frame of its own: Claude Code prints its ⏺
    /// lines long before a workflow starts), then the workflow line in the theme's grey and below it the same bar in red,
    /// green and blue, for measuring.
    static let ownerFirstFrame = "\u{1B}[?25l\u{1B}[2J" + at(0, 0) + ownerFirstLine

    static func ownerSecondFrame(bold: Bool = false) -> String {
        var text = at(2, 0) + ownerLine + at(4, ownerBarColumn) + (bold ? "\u{1B}[1m" : "")
        for index in 0 ..< ownerBar.count { text += color([red, green, blue][index % 3]) + "▱" }
        return text + "\u{1B}[0m"
    }

    struct Result {
        var image: CGImage
        var spills: [Spill]
        var cellWidth: Int
        var cellHeight: Int
        /// Pixels per point of the engine's frame (2 on a Retina display, 1 on a 1x one).
        var scale: Double
    }

    /// Draws `text` with `host` (already set up with the font under test) and returns the frame and the cell size.
    static func draw(_ host: BenchHost, _ text: String) throws -> (image: CGImage, pixels: RGBA, cellWidth: Int, cellHeight: Int, scale: Double) {
        guard let grid = host.view.gridMetrics else { throw GlyphRenderError.noGrid }
        // Whole pixels: the engine's frame is thrown away when its size is not the layer's (BenchHost adds half a point).
        let scale = host.window.backingScaleFactor
        let size = NSSize(width: Double(grid.columns) * Double(grid.cellWidthPixels) / scale, height: Double(grid.rows) * Double(grid.cellHeightPixels) / scale)
        if host.view.frame.size != size {
            host.window.setContentSize(size)
            host.view.frame = NSRect(origin: .zero, size: size)
        }
        // The text ends with a cell in the draw's own colour, in a corner no test looks at: a frame that shows it shows
        // everything before it, so the picture is waited for, not a time.
        draws += 1
        let mark = [red, green, blue][draws % 3], markRow = Int(grid.rows) - 1, markColumn = Int(grid.columns) - 2
        host.feed(Data((text + at(markRow, markColumn) + "\u{1B}[48;2;\(mark.0);\(mark.1);\(mark.2)m \u{1B}[0m").utf8))
        var drawn: (image: CGImage, pixels: RGBA, cellWidth: Int, cellHeight: Int)?
        runLoopUntil {
            // A window that is never on screen gets no frames from the display link: draw one now, on this thread, as
            // upstream's main-thread draw does (same renderer, same glyphs; the render thread builds the cells).
            host.view.core.surface?.draw()
            guard let metrics = host.view.gridMetrics, let image = host.picture(background: CGColor(gray: 0, alpha: 1)),
                  let pixels = try? RGBA(image) else { return false }
            let cw = Int(metrics.cellWidthPixels), ch = Int(metrics.cellHeightPixels)
            let x = markColumn * cw + cw / 2, y = markRow * ch + ch / 2
            guard x < pixels.width, y < pixels.height, pixels.isInk(x, y, mark) else { return false }
            drawn = (image, pixels, cw, ch)
            return true
        }
        guard let drawn else { throw GlyphRenderError.noFrame }
        return (drawn.image, drawn.pixels, drawn.cellWidth, drawn.cellHeight, Double(scale))
    }

    /// Draws so far; the next one's mark has another colour than the last one's.
    private static var draws = 0

    /// Ink of `rgb` in `row`, between columns `from` and `to` (inclusive).
    static func extent(_ pixels: RGBA, _ rgb: (Int, Int, Int), row: Int, from: Int, to: Int, cellWidth cw: Int, cellHeight ch: Int) -> ClosedRange<Int>? {
        let band = (row * ch) ..< min(pixels.height, (row + 1) * ch)
        let window = max(0, from * cw) ..< min(pixels.width, (to + 1) * cw)
        var low = Int.max, high = Int.min
        for y in band {
            for x in window where pixels.isInk(x, y, rgb) { low = min(low, x); high = max(high, x) }
        }
        return low <= high ? low ... high : nil
    }

    static func spill(_ character: Character, _ ink: ClosedRange<Int>?, column: Int, cellWidth cw: Int) -> Spill {
        guard let ink else { return Spill(character: character, left: 0, right: 0, inked: false) }
        return Spill(character: character, left: max(0, column * cw - ink.lowerBound), right: max(0, ink.upperBound + 1 - (column + 1) * cw), inked: true)
    }

    /// Draws `sample` with `host` and measures every pair.
    static func measure(_ host: BenchHost, sample: [Character] = sample, bold: Bool = false) throws -> Result {
        let (image, pixels, cw, ch, scale) = try draw(host, screen(sample, bold: bold))
        var spills: [Spill] = []
        for (index, character) in sample.enumerated() {
            let (row, first) = place(index)
            let a = spill(character, extent(pixels, red, row: row, from: first - 1, to: first + 3, cellWidth: cw, cellHeight: ch), column: first, cellWidth: cw)
            let b = spill(character, extent(pixels, green, row: row, from: first - 1, to: first + 3, cellWidth: cw, cellHeight: ch), column: first + 1, cellWidth: cw)
            spills.append(Spill(character: character, left: max(a.left, b.left), right: max(a.right, b.right), inked: a.inked && b.inked))
        }
        return Result(image: image, spills: spills, cellWidth: cw, cellHeight: ch, scale: scale)
    }

    /// Draws the owner's screen and measures every box of the coloured bar (row 4) against its own cell: a box that
    /// reaches into the next box's cell shows as its colour there.
    static func measureOwnerBar(_ host: BenchHost, bold: Bool = false) throws -> Result {
        _ = try draw(host, ownerFirstFrame)
        let (image, pixels, cw, ch, scale) = try draw(host, ownerSecondFrame(bold: bold))
        var spills: [Spill] = []
        for index in 0 ..< ownerBar.count {
            let column = ownerBarColumn + index
            // One cell either side (the neighbours, of the other two colours), so a spill counts up to one cell. A box of the
            // same colour is three cells away; STIX Two Math's ▱ (about two cells wide) reaches a pixel into this window.
            let ink = extent(pixels, [red, green, blue][index % 3], row: 4, from: column - 1, to: column + 1, cellWidth: cw, cellHeight: ch)
            spills.append(spill("▱", ink, column: column, cellWidth: cw))
        }
        return Result(image: image, spills: spills, cellWidth: cw, cellHeight: ch, scale: scale)
    }

    /// Only the first `rows` rows, cropped for a picture.
    static func crop(_ result: Result, rows: Int) -> CGImage {
        let height = min(result.image.height, rows * result.cellHeight)
        let width = min(result.image.width, columns * result.cellWidth)
        return result.image.cropping(to: CGRect(x: 0, y: 0, width: width, height: height)) ?? result.image
    }
}

enum GlyphRenderError: Error { case noGrid, noFrame }

/// The picture's pixels, top row first.
struct RGBA {
    let width: Int, height: Int
    private let bytes: [UInt8]

    init(_ image: CGImage) throws {
        let width = image.width, height = image.height
        self.width = width
        self.height = height
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { throw BenchHost.BenchError.noSurface }
        bytes = buffer
    }

    func r(_ x: Int, _ y: Int) -> UInt8 { bytes[(y * width + x) * 4] }
    func g(_ x: Int, _ y: Int) -> UInt8 { bytes[(y * width + x) * 4 + 1] }
    func b(_ x: Int, _ y: Int) -> UInt8 { bytes[(y * width + x) * 4 + 2] }

    /// Whether the pixel is ink of the pure colour `rgb` (one channel at 255, the others 0): that channel clearly
    /// stronger than the other two.
    func isInk(_ x: Int, _ y: Int, _ rgb: (Int, Int, Int)) -> Bool {
        // Asked for every pixel of every glyph: no arrays here.
        let red = Int(r(x, y)), green = Int(g(x, y)), blue = Int(b(x, y))
        let (main, other) = rgb.0 > 0 ? (red, max(green, blue)) : rgb.1 > 0 ? (green, max(red, blue)) : (blue, max(red, green))
        return main > 90 && main > other + 60
    }

    /// The pixels of a rectangle, for comparing two frames.
    func region(x: Range<Int>, y: Range<Int>) -> [UInt8] {
        var out: [UInt8] = []
        for row in y where row < height {
            for column in x where column < width { out += [r(column, row), g(column, row), b(column, row)] }
        }
        return out
    }
}
