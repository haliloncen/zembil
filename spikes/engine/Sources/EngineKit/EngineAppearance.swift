// Theme and background opacity through libghostty's update-config path
// (TerminalController.setTheme / setTerminalConfiguration -> ghostty_app_update_config).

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

    static let basePalette = [
        "#1d1f21", "#cc6666", "#b5bd68", "#f0c674", "#81a2be", "#b294bb", "#8abeb7", "#c5c8c6",
        "#666666", "#d54e53", "#b9ca4a", "#e7c547", "#7aa6da", "#c397d8", "#70c0b1", "#eaeaea",
    ]

    public static let black = EngineTheme(name: "black", background: "000000", foreground: "e6e6e6", cursor: "e6e6e6", palette: basePalette)
    public static let navy = EngineTheme(name: "navy", background: "0b1e3f", foreground: "dfe7f5", cursor: "ffcc00", palette: basePalette)
    public static let paper = EngineTheme(name: "paper", background: "ffffff", foreground: "1d1f21", cursor: "1d1f21", palette: basePalette)
    public static let all = [black, navy, paper]
}

@MainActor
public enum EngineAppearance {
    /// One controller (one ghostty app) shared by every tab.
    public static func makeController(theme: EngineTheme, opacity: Double, fontSize: Float = 14) -> TerminalController {
        TerminalController(
            configSource: .generated(TerminalConfiguration.default.rendered),
            theme: theme.terminalTheme,
            terminalConfiguration: overrides(opacity: opacity, fontSize: fontSize)
        )
    }

    @discardableResult
    public static func apply(theme: EngineTheme, to controller: TerminalController) -> Bool {
        controller.setTheme(theme.terminalTheme)
    }

    @discardableResult
    public static func apply(opacity: Double, fontSize: Float = 14, to controller: TerminalController) -> Bool {
        controller.setTerminalConfiguration(overrides(opacity: opacity, fontSize: fontSize))
    }

    static func overrides(opacity: Double, fontSize: Float) -> TerminalConfiguration {
        TerminalConfiguration { builder in
            builder.withFontSize(fontSize)
            builder.withBackgroundOpacity(min(1, max(0, opacity)))
            // Our own PTY: libghostty must not inject its shell integration or change the env.
            builder.withCustom("shell-integration", "none")
            // Copy-on-select to the system pasteboard, like Tabby. ("true" would only fill
            // Ghostty's selection clipboard, which the wrapper ignores on macOS.)
            builder.withCustom("copy-on-select", "clipboard")
            builder.withCustom("macos-option-as-alt", "false")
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
