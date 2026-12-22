import AppKit
import LocaleKit
import Testing
@testable import SettingsKit

/// What the settings window's layout tests share: the made-up Mac they run on and the budgets of the pane.
@MainActor enum SettingsRig {
    static let screen = SettingsScreen(size: CGSize(width: 1728, height: 1117), menuBarHeight: 33, notchSize: CGSize(width: 185, height: 32))
    static let widths: [CGFloat] = [SettingsWindowMetrics.minimumSize.width, SettingsWindowMetrics.defaultSize.width, SettingsWindowMetrics.maximumSize.width]
    /// The app's cast (`MascotKind.offered`: four, and "None"), the bat that hangs, so that Notch shows its place and
    /// motion rows.
    static let mascots = [MascotChoice(id: "bat", name: "Yarasa", canHang: true), MascotChoice(id: "cat", name: "Tekir"),
                          MascotChoice(id: "flame", name: "Alev"), MascotChoice(id: "zembil", name: "Zembil", canHang: true)]
    /// Where a section stands at three widths is tried in these; that no word is cut, in every language, is each
    /// section's `…FitsTheFirstSize`.
    nonisolated static let someLanguages = ["en", "tr", "de", "ru", "pseudo"]

    /// The pseudo language runs with English's formats and words of other modules.
    static func inLanguage(_ code: String, _ body: () throws -> Void) throws {
        let language = try #require(code == "pseudo" ? PseudoLanguage.make() : SettingsKitStrings.Language.shipped(code))
        try LanguageScope.$code.withValue(code == "pseudo" ? "en" : code) { try SettingsKitStrings.$language.withValue(language) { try body() } }
    }

    /// The pane's controls (not the sidebar's list, not its foot), from the window's top left.
    static func paneControls(_ view: SettingsWindowView) -> [(label: String, frame: CGRect)] {
        view.focusOrder().filter { $0.surface.voice.role != .tabGroup && $0.readingGroup != .sidebarFoot }
            .map { ($0.accessibilityLabel() ?? "", $0.convert($0.bounds, to: view.host)) }
    }

    static func lowest(_ view: SettingsWindowView) -> CGFloat { paneControls(view).map(\.frame.maxY).max() ?? 0 }

    /// Where the page's sight ends: the pane's lower margin and the fade above it.
    static func bottom(_ view: SettingsWindowView) -> CGFloat { view.bounds.height - SettingsWindowMetrics.inset - SettingsWindowMetrics.fade }

    /// The page needs no scrolling (the scroll view says so) and its lowest control stands clear of the fade at its
    /// lower edge.
    static func expectNoScrolling(_ view: SettingsWindowView, _ note: Comment) {
        #expect(!view.nav.paneScrolls, note)
        #expect(lowest(view) <= bottom(view), "\(note): lowest \(lowest(view)) under \(bottom(view))")
    }

    /// Every control inside the pane's column (centred between the sidebar's card and the window's edge), under the title
    /// strip.
    static func expectInsideTheColumn(_ view: SettingsWindowView, _ note: Comment) {
        let left = SettingsWindowMetrics.columnLeft(window: view.bounds.width), column = SettingsWindowMetrics.contentWidth(window: view.bounds.width)
        for (label, frame) in paneControls(view) {
            #expect(frame.minX >= left - 1 && frame.maxX <= left + column + 1, "\(note): \(label) \(frame) in \(left)…\(left + column)")
            #expect(frame.minY >= SettingsWindowMetrics.titleBar - 0.5, "\(note): \(label) \(frame)")
        }
    }
}
