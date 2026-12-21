import SwiftUI

/// What is written on a tab, with an example of a tab in which a program runs: at a prompt several of the ways look alike.
struct TabTitleRow: View {
    var model: SettingsModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Caption(text: SettingsKitStrings.tabTitle, trailing: Self.example(model.tabTitle))
            LensSegments(title: SettingsKitStrings.tabTitle, choices: SettingsTabTitle.allCases.map { ($0, $0.label) }, selection: model.tabTitle,
                         textSize: 12, height: 30) { model.tabTitle = $0 }
        }
    }

    /// A made-up tab in which `claude` runs: the program's name stays, the folder and the session's topic (which names the
    /// tab by itself in Automatic) are in the language shown.
    static func example(_ style: SettingsTabTitle) -> String {
        switch style {
        case .automatic: SettingsKitStrings.sampleTopic
        case .folder: SettingsKitStrings.sampleFolder
        case .path: SettingsKitStrings.samplePath
        case .program: SettingsKitStrings.dotted("claude", SettingsKitStrings.sampleFolder)
        }
    }
}
