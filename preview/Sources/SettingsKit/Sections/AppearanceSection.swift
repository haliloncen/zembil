import SwiftUI

/// Appearance's scales, shared with the settings window's section (`WideAppearanceSection`); the surface's column layout
/// went with the surface (feat/v2-settings-window).
enum AppearanceSection {
    static let fontScale = SliderScale.stops(SettingsLimits.fontSize, step: 1)
    static let lineScale = SliderScale(SettingsLimits.lineHeight, step: 0.05, magnets: [1.2, 1.4, 1.6])
}

extension SettingsModel {
    func write(_ setting: SettingsChange.Setting, _ phase: ControlPhase, _ value: Double, to path: ReferenceWritableKeyPath<SettingsModel, Double>) {
        switch phase {
        case .drag: drag { $0[keyPath: path] = value }
        case .end: endDrag(setting)
        case .jump: self[keyPath: path] = value
        }
    }
}
