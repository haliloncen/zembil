// Theme and background opacity through libghostty's update-config path
// (TerminalController.setTheme / setTerminalConfiguration -> ghostty_app_update_config).

import AppKit
import Foundation
import GhosttyTerminalFixed

public struct EngineTheme: Sendable, Equatable {
    public var name: String
    public var background: String
    public var foreground: String
    public var cursor: String
    public var palette: [String]

    public init(name: String, background: String, foreground: String, cursor: String, palette: [String]) {
        self.name = name
        self.background = background
        self.foreground = foreground
        self.cursor = cursor
        self.palette = palette
    }

    var configuration: TerminalConfiguration {
        TerminalConfiguration { builder in
            builder.withBackground(background)
            builder.withForeground(foreground)
            builder.withCursorColor(cursor)
            for (index, color) in palette.enumerated() { builder.withPalette(index, color: color) }
        }
    }

    /// Same colors in light and dark appearance (the panel does not follow the system scheme).
    public var terminalTheme: TerminalTheme { TerminalTheme(light: configuration, dark: configuration) }

    /// The default theme (`ThemeCatalog` has the same colours).
    // Theme names stay in every language. l10n-scan: off
    public static let wombat = EngineTheme(
        name: "Wombat", background: "171717", foreground: "cacaca", cursor: "bbbbbb",
    // l10n-scan: on
        palette: [
            "#000000", "#ff615a", "#b1e969", "#ebd99c", "#5da9f6", "#e86aff", "#82fff7", "#dedacf",
            "#313131", "#f58c80", "#ddf88f", "#eee5b2", "#a5c7ff", "#ddaaff", "#b7fff9", "#ffffff",
        ]
    )
}

/// The font and its row height. `cellHeightAdjust` is a percentage, so it means the same on 1x and 2x displays.
public struct EngineFont: Sendable, Equatable {
    public var family: String
    public var size: Float
    public var cellHeightAdjust: Double

    public init(family: String, size: Float, cellHeightAdjust: Double) {
        self.family = family
        self.size = size
        self.cellHeightAdjust = cellHeightAdjust
    }

    /// `lineHeight` is a multiple of the font size, as the settings show it (1.4 means 20 pt rows for 14 pt text).
    /// libghostty wants the difference to the font's own height, in percent.
    public init(family: String, size: Float, lineHeight: Double) {
        let natural = Self.naturalHeight(family: family, size: Double(size))
        let wanted = max(natural * 0.8, (Double(size) * lineHeight).rounded())
        self.init(family: family, size: size, cellHeightAdjust: ((wanted / natural - 1) * 1000).rounded() / 10)
    }

    /// Row height in points before any adjustment: libghostty rounds ascent + descent + line gap to whole pixels.
    static func naturalHeight(family: String, size: Double) -> Double {
        let descriptor = NSFontDescriptor(fontAttributes: [.family: family])
        let font = NSFont(descriptor: descriptor, size: size) ?? .monospacedSystemFont(ofSize: size, weight: .regular)
        return max(1, ((font.ascender - font.descender + font.leading) * 2).rounded() / 2)
    }

    /// Fira Code 14 is 17 pt high by itself; design B's rows are 20 pt.
    // A font's family name, not a word. l10n-scan: off
    public static let firaCode14 = EngineFont(family: "Fira Code", size: 14, cellHeightAdjust: 17.6)
    // l10n-scan: on
}

@MainActor
public enum EngineAppearance {
    /// One controller (one ghostty app) shared by every tab.
    ///
    /// The engine draws text only: its own background is fully transparent, because the panel draws the
    /// theme colour at the user's opacity below it. Drawing both would apply the opacity twice.
    public static func makeController(theme: EngineTheme, font: EngineFont = .firaCode14) -> TerminalController {
        TerminalController(
            configSource: .generated(TerminalConfiguration.default.rendered),
            theme: theme.terminalTheme,
            terminalConfiguration: overrides(font: font)
        )
    }

    @discardableResult
    public static func apply(theme: EngineTheme, to controller: TerminalController) -> Bool {
        controller.setTheme(theme.terminalTheme)
    }

    @discardableResult
    public static func apply(font: EngineFont, to controller: TerminalController) -> Bool {
        controller.setTerminalConfiguration(overrides(font: font))
    }

    /// Upstream's second draw on the main thread (PATCHES.md, 5); for before/after measurements only.
    public static var drawsOnMainThread: Bool {
        get { AppTerminalView.drawsOnMainThread }
        set { AppTerminalView.drawsOnMainThread = newValue }
    }

    /// The app's configuration for benches and pictures: an opaque background and no pasteboard in either direction,
    /// so that a test never touches the owner's clipboard.
    public static func isolatedOverrides(font: EngineFont = .firaCode14) -> TerminalConfiguration {
        TerminalConfiguration { builder in
            builder.withFontFamily(font.family)
            builder.withFontSize(font.size)
            builder.withCustom("adjust-cell-height", "\(font.cellHeightAdjust)%")
            builder.withBackgroundOpacity(1)
            builder.withWindowPaddingX(0)
            builder.withWindowPaddingY(0)
            builder.withCustom("shell-integration", "none")
            builder.withCustom("copy-on-select", "false")
            builder.withCustom("clipboard-write", "deny")
            builder.withCustom("clipboard-read", "deny")
            builder.withCustom("macos-option-as-alt", "false")
            builder.withCustom("clipboard-paste-protection", "false")
            for value in symbolMap(font) { builder.withCustom("font-codepoint-map", value) }
        }
    }

    /// Symbols the font lacks come from a font whose glyph fits a cell (`SymbolFallback`); cached per font and size.
    static func symbolMap(_ font: EngineFont) -> [String] {
        SymbolFallback.configValues(SymbolFallback.map(family: font.family, size: Double(font.size)))
    }

    /// Builds the symbol map for `font`, then for its family at `otherSizes`, off the main thread: the first terminal and
    /// the size slider then find it ready instead of building it on the main thread.
    public nonisolated static func prewarm(font: EngineFont, otherSizes: [Float] = []) {
        SymbolFallback.prewarm(family: font.family, sizes: ([font.size] + otherSizes).map(Double.init))
    }

    static func overrides(font: EngineFont) -> TerminalConfiguration {
        TerminalConfiguration { builder in
            builder.withFontFamily(font.family)
            builder.withFontSize(font.size)
            builder.withCustom("adjust-cell-height", "\(font.cellHeightAdjust)%")
            builder.withBackgroundOpacity(0)
            // The panel gives the margins.
            builder.withWindowPaddingX(0)
            builder.withWindowPaddingY(0)
            // Our own PTY: libghostty must not inject its shell integration or change the env.
            builder.withCustom("shell-integration", "none")
            // Copy-on-select to the system pasteboard, like Tabby. ("true" would only fill
            // Ghostty's selection clipboard, which the wrapper ignores on macOS.)
            builder.withCustom("copy-on-select", "clipboard")
            // The clipboard is the user's. A program may ask to put a text on it (EngineTab.onProgramCopy); without an
            // answer nothing is copied. No program reads it. A selection, ⌘C and ⌘V are the user's own and never ask.
            builder.withCustom("clipboard-write", "ask")
            builder.withCustom("clipboard-read", "deny")
            builder.withCustom("macos-option-as-alt", "false")
            // Ghostty asks before an "unsafe" paste; the wrapper denies it silently when nobody shows the
            // question, so a multi-line paste into a program without bracketed paste would just vanish.
            builder.withCustom("clipboard-paste-protection", "false")
            for value in symbolMap(font) { builder.withCustom("font-codepoint-map", value) }
        }
    }
}

/// Our own process's memory, from task_info.
public enum ProcessMemory {
    public struct Sample: Sendable {
        public var residentBytes: UInt64
        public var physFootprintBytes: UInt64
    }

    public static func current() -> Sample? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return Sample(residentBytes: info.resident_size, physFootprintBytes: info.phys_footprint)
    }
}

/// The shared libghostty app (one per process), without importing the wrapper module.
public typealias EngineKitController = TerminalController
