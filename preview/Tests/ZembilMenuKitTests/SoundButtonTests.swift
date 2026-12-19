import AccountViewKit
import AppKit
import LocaleKit
import NotchKit
import Testing
@testable import ZembilMenuKit

@MainActor
private func state(soundsOn: Bool?, tabs n: Int = 2, problem: String? = nil) -> ZembilMenuState {
    var s = state(tabs: n, problem: problem)
    s.soundsOn = soundsOn
    return s
}

/// The sounds' mute (feat/v2-sounds, pack9): a speaker at the right of the panel's header, and "Mute Sounds" / "Unmute
/// Sounds" after Settings in the classic menu. Both do what the settings' "Play sounds" does.
@Suite("Zembil menu: sounds", .serialized, .language("en"))
@MainActor
struct SoundButtonTests {
    @Test func theSpeakerSitsAtTheHeadersRightAndMutes() throws {
        let rig = Rig(state(soundsOn: true))
        rig.clickItem()
        let view = rig.controller.view
        view.layoutSubtreeIfNeeded()
        #expect(view.describe().contains("· sounds on"))
        #expect(view.sound.toolTip == "Mute Sounds" && view.sound.accessibilityLabel() == "Mute Sounds")
        // Level with the bat, at the right edge, and the hint stops short of it.
        #expect(abs(view.sound.frame.maxX - (view.bounds.width - ZembilMenuView.pad + 4)) < 0.5)
        #expect(view.sound.frame.minY >= 14 && view.sound.frame.maxY <= 14 + 36)
        #expect(view.state.lines.first == [.toggleSounds], "the first item in reading order")
        #expect(view.press(.toggleSounds))
        #expect(rig.chosen == [.toggleSounds])
    }

    /// Owner, 2026-12-19: a press on the speaker mutes and the panel stays open, the speaker struck at once; a second
    /// press brings the sounds back. Another choice still closes the panel.
    @Test func theSpeakerKeepsThePanelOpen() throws {
        let rig = Rig(state(soundsOn: true))
        rig.controller.onAction = { [unowned rig] action in
            rig.chosen.append(action)
            if action == .toggleSounds { rig.current.soundsOn?.toggle() }
        }
        rig.clickItem()
        let view = rig.controller.view
        #expect(rig.controller.isOpen)
        #expect(view.press(.toggleSounds))
        #expect(rig.controller.isOpen, "the speaker leaves the panel open")
        #expect(!view.sound.on && view.sound.toolTip == "Unmute Sounds", "the struck speaker shows at once")
        #expect(view.press(.toggleSounds))
        #expect(rig.controller.isOpen && view.sound.on && view.sound.toolTip == "Mute Sounds")
        #expect(rig.chosen == [.toggleSounds, .toggleSounds])
        #expect(view.press(.settings))
        #expect(!rig.controller.isOpen, "any other choice closes it")
    }

    @Test func mutedShowsAStruckSpeakerAndOffersUnmute() {
        let view = ZembilMenuView(state: state(soundsOn: false), look: PanelLook(theme: .dark, motion: true))
        #expect(view.describe().contains("· sounds off"))
        #expect(view.sound.toolTip == "Unmute Sounds" && !view.sound.on)
        view.apply(state(soundsOn: true), animated: false)
        #expect(view.sound.toolTip == "Mute Sounds" && view.sound.on, "it follows the setting while the panel is open")
    }

    @Test func aCopyWithoutSoundsHasNoSpeaker() {
        let view = ZembilMenuView(state: state(soundsOn: nil), look: PanelLook(theme: .dark, motion: true))
        #expect(view.sound.isHidden && !view.describe().contains("sounds"))
        #expect(!view.state.actions.contains(.toggleSounds))
        let without = view.preferredHeight()
        view.apply(state(soundsOn: true), animated: false)
        #expect(view.preferredHeight() == without, "the speaker takes no height of its own")
    }

    @Test func theClassicMenuSaysMuteOrUnmuteAfterSettings() {
        let words = ZembilClassicMenu.Words(showPanel: "Show Panel", hidePanel: "Hide Panel", settings: "Settings…", agents: "Show Agents", tour: "Zembil Tour",
                                            about: "About Zembil", quit: "Quit Zembil", muteSounds: "Mute Sounds", unmuteSounds: "Unmute Sounds")
        for on in [true, false] as [Bool?] + [nil] {
            var chosen: [ZembilMenuAction] = []
            let menu = ZembilClassicMenu.make(items: [], panelShown: false, hotKeyLabel: "F1", hotKeyProblem: nil, soundsOn: on, words: words) { chosen.append($0) }
            let titles = menu.items.map(\.title)
            let settings = titles.firstIndex(of: "Settings…")!
            switch on {
            case true?: #expect(titles[settings + 1] == "Mute Sounds")
            case false?: #expect(titles[settings + 1] == "Unmute Sounds")
            case nil: #expect(!titles.contains("Mute Sounds") && !titles.contains("Unmute Sounds"))
            }
            if on != nil {
                #expect(ZembilClassicMenu.choose(.toggleSounds, in: menu))
                #expect(chosen == [.toggleSounds])
                // The panel offers the same.
                #expect(state(soundsOn: on).actions.contains(.toggleSounds))
            }
        }
    }
}

@Suite("Zembil menu: sounds in Turkish", .language("tr"))
@MainActor
struct SoundButtonTurkishTests {
    @Test func theSpeakerSpeaksTurkish() {
        let view = ZembilMenuView(state: state(soundsOn: true), look: PanelLook(theme: .dark, motion: true))
        #expect(view.sound.toolTip == "Sesleri kapat")
        view.apply(state(soundsOn: false), animated: false)
        #expect(view.sound.accessibilityLabel() == "Sesleri aç")
    }
}

/// With the speaker the header's words have a little less room: nothing is cut in any language, with the key's hint, and
/// with the key's problem in its place.
@Suite("Zembil menu: sounds fit", .serialized)
@MainActor
struct SoundButtonFitTests {
    @Test func theHeaderFitsBesideTheSpeakerInEveryLanguage() {
        for code in AppLanguages.codes {
            LanguageScope.$code.withValue(code) {
                for problem in [nil, "F1 is in use by another app"] as [String?] {
                    let view = ZembilMenuView(state: state(soundsOn: true, problem: problem), look: PanelLook(theme: .dark, motion: true))
                    view.frame = NSRect(x: 0, y: 0, width: ZembilMenuView.width, height: view.preferredHeight())
                    view.layoutSubtreeIfNeeded()
                    #expect(view.cutTexts().isEmpty, "\(code): \(view.cutTexts())")
                }
            }
        }
    }
}
