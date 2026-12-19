import AppKit
import PanelKit
import SwiftUI

/// Panel's scales, grid and contrast, shared with the settings window's section (`WidePanelSection`); the surface's
/// column layout went with the surface (feat/v2-settings-window).
enum PanelSection {
    static let cornerScale = SliderScale(SettingsLimits.cornerRadius, step: 1, magnets: [18, 26])
    static let opacityScale = SliderScale(SettingsLimits.opacity, step: 0.01, magnets: [0.7, 0.8, 0.9], reach: 0.03)

    static func sizeScale(_ own: Double) -> SliderScale {
        SliderScale(SettingsLimits.size, step: 0.1, keyStep: 1, magnets: Set([50, own, 100]).sorted(), reach: 0.03)
    }

    /// Columns and rows of the panel: the app's real ones, else worked out from the font.
    @MainActor static func grid(_ model: SettingsModel, _ context: SettingsContext, screen: SettingsScreen) -> GridEstimate {
        if let real = context.grid?() { return GridEstimate(columns: real.columns, rows: real.rows) }
        let placement = PanelPlacement(screen: screen.size, menuBar: screen.menuBarHeight)
        let font = NSFont(name: model.fontFamily, size: model.fontSize) ?? .monospacedSystemFont(ofSize: model.fontSize, weight: .regular)
        let cell = ("0" as NSString).size(withAttributes: [.font: font]).width
        return GridEstimate(panel: placement.frame(model.position, model.size).size, cellWidth: cell, fontSize: model.fontSize, lineHeight: model.lineHeight)
    }

    @MainActor static func contrast(_ model: SettingsModel, _ context: SettingsContext) -> Double {
        context.contrast?(model) ?? Contrast.text(model.theme, backdrop: model.backdrop, opacity: model.opacity)
    }
}
