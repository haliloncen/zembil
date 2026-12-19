import AccountViewKit
import AppKit
import LocaleKit
import SmartKit
import Testing
@testable import SettingsKit

/// What is left of the surface's foot and Genel tests (feat/v2-titles, feat/v2-transfer, pack6, accounts2, smart-hints,
/// open-at-login) since feat/v2-settings-window retired the surface: the settings are a window whose sidebar holds
/// Export, Import and Tour, and General's rows of the surface are sections of their own. Each 688-pt budget went with the
/// surface; its twin in the window, one for one:
/// - `atTheDefaultHeightTheTitleRowAndTheFootAreBothInSight` → `SettingsWindowTests.appearanceFitsTheFirstSize` (the tab
///   title row without scrolling) and `theSidebarFootSpeaksEveryLanguage` (the foot);
/// - `hakkindaIsThereOnlyWhenTheAppGivesThePage` → About is a section (`SettingsWindowTests.theSectionsAndTheirKeys`;
///   the app's page: `SettingsWindowWiringTests`);
/// - `theTourButtonFitsTheFootBesideTheOthers`, `theFootSpeaksEveryLanguage` → `theSidebarFootSpeaksEveryLanguage`;
/// - `inASmallPanelTheTitleRowScrollsUpAboveTheFoot` → `SettingsWindowTests.aShortWindowScrolls`;
/// - `theAccountsSwitchFitsGenelBesideTheFoot`, `theMenuBarSwitchFitsGenelBesideTheFoot` →
///   `SettingsWindowSectionsBTests.accountsFitsTheFirstSize`, `theCardWithoutAServiceAndOff` and the switch's turn here;
/// - `theSmartRowFitsGenelBesideTheFoot`, `theHintsRowFitsEveryLook` → `SettingsWindowSectionsBTests.smartLinksFitsTheFirstSize`,
///   `smartLinksChoicesKeepTheirWords`, `theSmartSwitchAndItsChoices`;
/// - `genelFitsInEveryLanguage` → `SettingsWindowSectionsTests.generalFitsTheFirstSize` with the sections above.
@MainActor @Suite(.turkish) struct SettingsFootTests {
    /// One row of editor tiles always fits the room it is given: named tiles (76 pt) up to four, narrower icon tiles beyond.
    /// (SmartKit's own rule; the window's section lets the tiles wrap instead.)
    @Test func theEditorTilesStayInOneRow() {
        let width = SurfaceMetrics.contentWidth + 4
        for count in 1 ... EditorCatalog.known.count {
            let tile = SmartEditorTiles.tileWidth(count: count, within: width)
            #expect(CGFloat(count) * tile + CGFloat(count - 1) * 8 + 4 <= width, "\(count) editors")
            #expect((tile >= 76) == (count <= 4), "\(count) editors: \(tile) pt")
            #expect(tile >= 34, "\(count) editors: the icon still fits")
        }
    }

    /// accounts2's switch of the accounts' own menu bar item, now in the Claude accounts section: it turns the setting
    /// off and on, and with the feature off it goes.
    @Test func theMenuBarSwitchTurnsItsSetting() throws {
        var context = SettingsContext(fontFamilies: ["Menlo"], mascots: [])
        let model = SettingsModel()
        model.claudeAccounts = true
        let view = SettingsWindowView(model: model, context: context)
        view.reduceMotionOverride = true
        view.section = .accounts
        let size = SettingsWindowMetrics.defaultSize
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        view.frame = CGRect(origin: .zero, size: size)
        window.contentView?.addSubview(view)
        SettingsLanguageTests.settle(view)
        func toggle() -> PointerSurfaceView? { view.focusOrder().first { $0.accessibilityLabel() == AccountStrings.menuBarTitle } }
        #expect(model.accountsMenuBar)
        #expect(try #require(toggle()).accessibilityPerformPress())
        #expect(!model.accountsMenuBar)
        SettingsLanguageTests.settle(view)
        #expect(try #require(toggle()).accessibilityPerformPress() && model.accountsMenuBar)
        // Off with the feature: the row goes (it fades out before it leaves).
        model.claudeAccounts = false
        for _ in 0 ..< 10 where toggle() != nil { SettingsLanguageTests.settle(view) }
        #expect(toggle() == nil)
    }
}
