import AppKit
import SoundKit
import SwiftUI

/// The island's sounds (feat/v2-sounds), the settings window's Sounds section: the main switch, the volume, one line per
/// event with its sound chip and switch, and "Also when I'm looking". "Default Sounds", on the events' caption line,
/// brings the sounds back as they came. Every control is the window's own glass.
struct SoundsPage: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext

    private static let volumeScale = SliderScale(SettingsLimits.soundVolume, step: 0.01, keyStep: 0.05, magnets: [SoundSettings.defaultVolume], reach: 0.03)

    /// The account switch only while Claude accounts are on: it can happen only then. The update notice's sound has no
    /// row (2026-12-19: a seventh row does not fit the page's default height in every language); it plays while "Play
    /// sounds" is on, and its choice travels in a settings file as `soundUpdateReady`.
    static func events(accounts: Bool) -> [SoundEvent] {
        SoundEvent.allCases.filter { $0 != .updateReady && ($0 != .accountSwitched || accounts) }
    }

    private var events: [SoundEvent] { Self.events(accounts: model.claudeAccounts) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GlassToggle(title: SettingsKitStrings.playSounds, detail: SettingsKitStrings.playSoundsDetail, isOn: model.soundsEnabled) { model.soundsEnabled = $0 }
            VStack(alignment: .leading, spacing: 0) {
                SliderRow(title: SettingsKitStrings.volume, value: model.soundVolume, scale: Self.volumeScale, defaultValue: SoundSettings.defaultVolume, unit: 0.01,
                          format: { Readout.percent($0 * 100) }) { value, phase in
                    model.write(.soundVolume, phase, value, to: \.soundVolume)
                    // As the Mac's own volume does: the level is heard once it is set.
                    if phase != .drag { previewLevel() }
                }
                // "Default Sounds" on the events' line, right, where it costs the page no line of its own (review round 2:
                // alone on a row above everything it left a dead band). Off, it rests with the rest.
                HStack(spacing: 8) {
                    Caption(text: SettingsKitStrings.events)
                    GlassButton(title: SettingsKitStrings.defaultSounds, symbol: nil, height: 24) { model.resetSounds() }
                        .fixedSize()
                        .opacity(model.soundsAreDefault ? 0.45 : 1)
                        .allowsHitTesting(!model.soundsAreDefault)
                        .animation(look.fade, value: model.soundsAreDefault)
                }
                .padding(.top, 10).padding(.bottom, 2)
                ForEach(events, id: \.self) { event in
                    SoundEventRow(event: event, model: model, context: context)
                }
                GlassToggle(title: SettingsKitStrings.alsoWhenLooking, detail: SettingsKitStrings.alsoWhenLookingDetail, isOn: model.soundsWhenLooking) {
                    model.soundsWhenLooking = $0
                }
                .padding(.top, 6)
            }
            // Off, the rest stays readable but does nothing, as the notch's states do while the status is off.
            .opacity(model.soundsEnabled ? 1 : 0.4)
            .allowsHitTesting(model.soundsEnabled)
        }
        .animation(look.fade, value: model.soundsEnabled)
        .animation(look.fade, value: model.claudeAccounts)
    }

    /// The first event that has a sound, at the new volume.
    private func previewLevel() {
        guard let name = SoundEvent.allCases.map({ model[sound: $0] }).first(where: \.plays)?.name else { return }
        context.previewSound?(name)
    }
}

/// One event: its name and a short line of when it plays, its sound chip, its switch.
struct SoundEventRow: View {
    @Environment(\.look) private var look
    var event: SoundEvent
    var model: SettingsModel
    var context: SettingsContext

    var body: some View {
        let choice = model[sound: event]
        let name = SettingsKitStrings.name(of: event)
        let line = SettingsKitStrings.line(of: event, minimum: model.notchMinimumSeconds > 0 ? Readout.seconds(model.notchMinimumSeconds) : nil)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                // Two lines rather than an ellipsis in a long language.
                Text(name).font(.system(size: 13)).foregroundStyle(choice.isOn ? look.label : look.label2).lineLimit(2).minimumScaleFactor(0.9)
                    .fixedSize(horizontal: false, vertical: true)
                Text(line).font(.system(size: 11)).foregroundStyle(look.label3).lineLimit(2).minimumScaleFactor(0.9)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
            SoundChip(event: event, eventName: name, choice: choice, catalog: context.sounds) { picked in
                // A sound chosen for an event that was off turns it on: that is what choosing one asks for.
                model[sound: event] = EventSound(isOn: picked.isEmpty ? choice.isOn : true, name: picked)
                if !picked.isEmpty { context.previewSound?(picked) }
            } play: {
                context.previewSound?(choice.name)
            }
            .opacity(choice.isOn ? 1 : 0.55)
            GlassToggle(title: name, help: line, showsTitle: false, isOn: choice.isOn) { model[sound: event].isOn = $0 }
                .fixedSize()
        }
        .padding(.vertical, 4)
    }
}

/// A sound's chip: a small play mark that plays it once, and a glass pop-up with its name that opens the list of sounds
/// (none, the Mac's own, the user's), wider than the chip and hanging from its right edge.
struct SoundChip: View {
    @Environment(\.look) private var look
    var event: SoundEvent
    var eventName: String
    var choice: EventSound
    var catalog: SoundCatalog
    var choose: (String) -> Void
    var play: () -> Void

    static let width: CGFloat = 96, height: CGFloat = 28, listWidth: CGFloat = 212

    var body: some View {
        let list = Self.items(catalog: catalog, chosen: choice.name)
        HStack(spacing: 4) {
            if choice.name.isEmpty {
                Color.clear.frame(width: Self.height, height: Self.height).accessibilityHidden(true)
            } else {
                GlassButton(title: SettingsKitStrings.playSound(choice.name), symbol: "play.fill", height: Self.height) { play() }
            }
            GlassPopUp(title: SettingsKitStrings.soundFor(eventName), items: list.items, selected: list.selected,
                       buttonHeight: Self.height, listWidth: Self.listWidth) { index in
                guard list.names.indices.contains(index) else { return }
                choose(list.names[index])
            }
            .frame(width: Self.width)
        }
    }

    /// The list's rows and the name each one stands for: "No sound", then (when this Mac lacks it) the chosen name, the
    /// Mac's sounds, the user's under their own caption.
    static func items(catalog: SoundCatalog, chosen: String) -> (items: [PopUpItem], names: [String], selected: Int) {
        var items = [PopUpItem(title: SettingsKitStrings.noSound, voice: SettingsKitStrings.noSound, keys: [SettingsKitStrings.noSound], endsGroup: true)]
        var names = [""]
        if !chosen.isEmpty, !catalog.contains(chosen) {
            items.append(PopUpItem(title: chosen, trailing: SettingsKitStrings.notOnThisMac, voice: chosen, keys: [chosen], endsGroup: true))
            names.append(chosen)
        }
        for (index, name) in catalog.system.enumerated() {
            // The Mac's own sounds under its name. l10n-scan: off
            items.append(PopUpItem(title: name, voice: name, keys: [name], endsGroup: index == catalog.system.count - 1 && !catalog.user.isEmpty,
                                   groupTitle: index == 0 ? "macOS" : nil))
            // l10n-scan: on
            names.append(name)
        }
        for (index, name) in catalog.user.enumerated() {
            items.append(PopUpItem(title: name, voice: name, keys: [name], groupTitle: index == 0 ? SettingsKitStrings.yourSounds : nil))
            names.append(name)
        }
        return (items, names, names.firstIndex(of: chosen) ?? 0)
    }
}

/// The island's sounds in the Notch section: a speaker capsule in the stage's lower right corner, where the island's news
/// are, saying whether they play ("🔊 Sounds · On ›", a struck speaker and "Off" while they are off) and opening their
/// page, for the pointer, the keyboard and VoiceOver alike ("Sounds, On, button"). pack9: it took over from the 40 pt
/// glass row under the stage's states, which brought Notch to 744 pt of the 688 with a mascot (the section scrolled);
/// on the stage it costs no height, and with the state written in it it reads as a control, not as part of the picture.
struct SoundsCapsule: View {
    @Environment(\.look) private var look
    var isOn: Bool
    var action: () -> Void

    @State private var isPressed = false
    @State private var isHovered = false
    @State private var isFocused = false

    static let height: CGFloat = 24

    var body: some View {
        let state = isOn ? SettingsKitStrings.on : SettingsKitStrings.off
        HStack(spacing: 5) {
            Image(systemName: isOn ? "speaker.wave.2.fill" : "speaker.slash.fill").font(.system(size: 10.5, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
            Text(SettingsKitStrings.sounds).font(.system(size: 11.5, weight: .semibold)).lineLimit(1).fixedSize()
            Text(state).font(.system(size: 11.5, weight: .medium)).lineLimit(1).fixedSize().opacity(0.72)
                .contentTransition(.opacity)
            Image(systemName: "chevron.right").font(.system(size: 8.5, weight: .bold)).opacity(0.8)
        }
        // On the stage's desktop picture: the colours of the island's own words, on a dark glass, in either theme.
        .foregroundStyle(.white.opacity(isHovered ? 1 : 0.9))
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .background(Capsule().fill(.black.opacity(isHovered ? 0.62 : 0.5)))
        .overlay(Capsule().strokeBorder(.white.opacity(isHovered ? 0.4 : 0.25), lineWidth: look.increasedContrast ? 1 : 0.5))
        .glassEffect(.clear, in: .capsule)
        .scaleEffect(isPressed ? 0.95 : 1)
        .animation(look.fade, value: isOn)
        .accessibilityHidden(true)
        .overlay { FocusHalo(shape: Capsule(), isOn: isFocused) }
        .overlay {
            PointerSurface(
                voice: ControlVoice(role: .button, label: SettingsKitStrings.sounds, value: state),
                onDown: { _ in withAnimation(look.swell) { isPressed = true } },
                onUp: { press in
                    withAnimation(look.swell) { isPressed = false }
                    if press.isInside { action() }
                },
                onHover: { point in withAnimation(look.fade) { isHovered = point != nil } },
                onFocus: { isFocused = $0 },
                onActivate: action
            )
        }
    }
}
