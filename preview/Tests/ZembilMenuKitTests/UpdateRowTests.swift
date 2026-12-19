import AccountViewKit
import AppKit
import LocaleKit
import NotchKit
import Testing
import UpdateKit
@testable import ZembilMenuKit

/// The updater in the panel and the classic menu (pack9, docs/v2/zembilpanel.md): an update that waits is one clear row
/// under the header with its pill (Restart Now, View Update); otherwise "Check for Updates…" sits calm under the hairline.
/// The words are the updater's own (`UpdateKitStrings`), as the app gives them.
@MainActor
func updateWords(_ kind: ZembilMenuUpdate.Notice.Kind?, version: String = "0.3", canCheck: Bool = true) -> ZembilMenuUpdate {
    let notice = kind.map { kind -> ZembilMenuUpdate.Notice in
        switch kind {
        case .ready:
            ZembilMenuUpdate.Notice(kind: .ready, headline: UpdateKitStrings.ready(version), detail: UpdateKitStrings.installsOnQuit,
                                    button: UpdateKitStrings.restartNow, menuTitle: UpdateKitStrings.restartToInstall(version))
        case .available:
            ZembilMenuUpdate.Notice(kind: .available, headline: UpdateKitStrings.available(version), detail: UpdateKitStrings.installWhenYouLike,
                                    button: UpdateKitStrings.viewUpdate, menuTitle: UpdateKitStrings.available(version))
        }
    }
    return ZembilMenuUpdate(check: UpdateKitStrings.checkForUpdates, canCheck: canCheck && kind != .ready, notice: notice)
}

@MainActor
private func state(update: ZembilMenuUpdate?, tabs n: Int = 2) -> ZembilMenuState {
    var s = state(tabs: n)
    s.update = update
    return s
}

@Suite("Zembil menu: updates", .serialized, .language("en"))
@MainActor
struct UpdateRowTests {
    @Test func aReadyUpdateIsOneRowUnderTheHeaderWithRestartNow() throws {
        let rig = Rig(state(update: updateWords(.ready)))
        rig.clickItem()
        let view = rig.controller.view
        view.layoutSubtreeIfNeeded()
        #expect(view.describe().contains("update: Zembil 0.3 is ready [Restart Now]"))
        #expect(!view.describe().contains("check:"), "no check while an update waits for the quit")
        #expect(view.state.lines.first == [.restartToUpdate], "the row comes first, before Show Zembil")
        // One line: the words and the pill side by side, under the header and above the large button.
        #expect(view.update.frame.height == UpdateBox.lineHeight)
        #expect(view.update.frame.maxY < view.primary.frame.minY)
        #expect(view.update.pill.frame.maxX <= view.update.bounds.width - 7.5)
        #expect(view.update.accessibilityLabel() == "Zembil 0.3 is ready" && view.update.accessibilityHelp() == "It installs when you quit.")
        // The keys reach the pill first, and Return chooses it.
        view.keyDown(with: key(125))
        #expect(view.focusedForTesting == .restartToUpdate)
        view.keyDown(with: key(36, "\r"))
        #expect(rig.chosen == [.restartToUpdate])
    }

    @Test func anAvailableUpdateOffersViewUpdate() throws {
        let rig = Rig(state(update: updateWords(.available)))
        rig.clickItem()
        let view = rig.controller.view
        #expect(view.describe().contains("update: Zembil 0.3 is available [View Update]"))
        // Sparkle can still look: the classic menu's "Check for Updates…" stays in the panel too.
        #expect(view.describe().contains("check: Check for Updates…"))
        #expect(view.press(.viewUpdate))
        #expect(rig.chosen == [.viewUpdate])
        #expect(!view.press(.restartToUpdate), "the other pill is not there")
    }

    @Test func checkForUpdatesSitsCalmUnderTheHairline() throws {
        let rig = Rig(state(update: updateWords(nil)))
        rig.clickItem()
        let view = rig.controller.view
        view.layoutSubtreeIfNeeded()
        #expect(view.update.isHidden)
        #expect(view.describe().contains("check: Check for Updates…"))
        #expect(view.state.lines.suffix(2).first == [.checkForUpdates], "right above About, Tour and Quit")
        // Under the hairline, above the footer's words, left-aligned with them.
        let about = try #require(view.item(.about))
        #expect(view.check.frame.maxY <= about.frame.minY && view.check.frame.minX == about.frame.minX)
        #expect(view.check.frame.width < view.bounds.width / 2, "a quiet line, not a full-width button")
        #expect(view.press(.checkForUpdates))
        #expect(rig.chosen == [.checkForUpdates])
    }

    @Test func aCheckThatMayNotStartIsDimmedAndChoosesNothing() throws {
        let rig = Rig(state(update: updateWords(nil, canCheck: false)))
        rig.clickItem()
        let view = rig.controller.view
        #expect(view.describe().contains("check: Check for Updates… (dimmed)"))
        #expect(!view.state.actions.contains(.checkForUpdates), "the keys pass over it")
        _ = view.check.accessibilityPerformPress()
        #expect(rig.chosen.isEmpty)
        #expect(!view.check.isAccessibilityEnabled())
    }

    @Test func noUpdaterNoRows() {
        let view = ZembilMenuView(state: state(update: nil), look: PanelLook(theme: .dark, motion: true))
        #expect(view.update.isHidden && view.check.isHidden)
        #expect(!view.describe().contains("update:") && !view.describe().contains("check:"))
        let without = view.preferredHeight()
        view.apply(state(update: updateWords(nil)), animated: false)
        #expect(view.preferredHeight() == without + 27, "the check's line only")
        view.apply(state(update: updateWords(.ready)), animated: false)
        #expect(view.preferredHeight() == without + UpdateBox.lineHeight + 10)
        view.apply(state(update: updateWords(.available)), animated: false)
        #expect(view.preferredHeight() == without + UpdateBox.lineHeight + 10 + 27)
    }

    /// The classic menu keeps its own words for the update: "Restart to Install Zembil 0.3", and "Check for Updates…"
    /// disabled while a check may not start; every enabled choice of it is in the panel too.
    @Test func theClassicMenuHasTheUpdatesItemsAndThePanelOffersThemToo() {
        let words = ZembilClassicMenu.Words(showPanel: "Show Panel", hidePanel: "Hide Panel", settings: "Settings…", agents: "Show Agents", tour: "Zembil Tour",
                                            about: "About Zembil", quit: "Quit Zembil")
        for kind in [nil, .ready, .available] as [ZembilMenuUpdate.Notice.Kind?] {
            let update = updateWords(kind)
            let menu = ZembilClassicMenu.make(items: [], panelShown: false, hotKeyLabel: "F1", hotKeyProblem: nil, update: update, words: words) { _ in }
            let titles = menu.items.map { $0.isSeparatorItem ? "—" : $0.title }
            switch kind {
            case .ready?: #expect(Array(titles.suffix(5)) == ["About Zembil", "Restart to Install Zembil 0.3", "Check for Updates…", "—", "Quit Zembil"])
            case .available?: #expect(Array(titles.suffix(5)) == ["About Zembil", "Zembil 0.3 is available", "Check for Updates…", "—", "Quit Zembil"])
            case nil: #expect(Array(titles.suffix(4)) == ["About Zembil", "Check for Updates…", "—", "Quit Zembil"])
            }
            #expect(menu.items.first { $0.title == "Check for Updates…" }?.isEnabled == update.canCheck)
            let panel = state(update: update)
            for action in menu.items.compactMap({ $0 as? ActionItem }).filter(\.isEnabled).map(\.choice) {
                #expect(panel.actions.contains(action), "\(action) is not in the panel")
            }
        }
    }
}

@Suite("Zembil menu: updates in Turkish", .language("tr"))
@MainActor
struct UpdateRowTurkishTests {
    @Test func theRowSpeaksTurkish() {
        let view = ZembilMenuView(state: state(update: updateWords(.ready)), look: PanelLook(theme: .dark, motion: true))
        #expect(view.update.text.stringValue == UpdateKitStrings.ready("0.3"))
        #expect(UpdateKitStrings.ready("0.3") != "Zembil 0.3 is ready", "the updater's catalog has Turkish")
    }
}

/// The update's row and "Check for Updates…" never cut a word, in any language, with the longest name the row gets: a
/// development build's version with its build number.
@Suite("Zembil menu: updates fit", .serialized)
@MainActor
struct UpdateFitTests {
    @Test func theUpdateRowsFitInEveryLanguage() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for kind in [nil, .ready, .available] as [ZembilMenuUpdate.Notice.Kind?] {
                    for version in ["0.3", "0.3 (202612181430)"] {
                        let view = ZembilMenuView(state: state(update: updateWords(kind, version: version)), look: PanelLook(theme: .dark, motion: true))
                        view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
                        view.layoutSubtreeIfNeeded()
                        #expect(view.cutTexts().isEmpty, "\(code) \(String(describing: kind)) \(version): \(view.cutTexts())")
                        if !view.update.isHidden {
                            #expect(view.update.pill.frame.maxX <= view.update.bounds.width + 0.5 && view.update.pill.frame.maxY <= view.update.bounds.height + 0.5,
                                    "\(code): the pill lies inside its row")
                        }
                    }
                }
            }
        }
    }
}
