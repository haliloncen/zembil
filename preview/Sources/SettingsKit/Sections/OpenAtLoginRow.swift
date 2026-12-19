import LoginItemKit
import SwiftUI

/// "Open at login" (feat/v2-open-at-login): one switch for the system's login item, under the language. It shows what the
/// system says (`LoginItemPreference.status`), read again whenever Genel appears, so a login item removed in System
/// Settings → General → Login Items turns it off. Turning it registers or unregisters at once. While the system waits
/// for the user's approval a line says so, with a button that opens Login Items; a turn the system did not follow leaves
/// one short line instead. Not a setting of the model: it is the Mac's state, never in a settings file.
///
/// While it waits for approval and the settings are shown, the row reads the status every 1.5 s
/// (`LoginItemPreference.followApproval`): the user answers in System Settings while the panel stays in view, and
/// nothing else tells Zembil. VoiceOver reads the line as the switch's help, so the line itself is hidden from it.
struct OpenAtLoginRow: View {
    @Environment(\.look) private var look
    @Environment(\.surface) private var surface
    var preference: LoginItemPreference

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // What it does, under its name as the language's caption is over its button (review round 2: the switch stood
            // alone without a word); VoiceOver reads the line under it instead while there is one.
            GlassToggle(title: SettingsKitStrings.openAtLogin, detail: SettingsKitStrings.openAtLoginHelp, help: Self.line(preference)?.text, isOn: preference.isOn) {
                preference.turn($0)
            }
            .alignmentGuide(.firstControl) { $0[VerticalAlignment.center] }
            if let line = Self.line(preference) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    if line.warns {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 10.5)).foregroundStyle(look.warning)
                    }
                    Text(line.text).font(.system(size: 12)).foregroundStyle(line.warns ? look.warning : look.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // The switch's help says it already: read once, with the switch.
                .accessibilityHidden(true)
                .padding(.top, 2)
                .transition(.opacity)
            }
            if preference.needsApproval {
                GlassButton(title: SettingsKitStrings.openLoginItems, height: 28) { preference.openSystemSettings() }
                    .padding(.top, 8)
                    .transition(.opacity)
            }
        }
        .animation(look.fade, value: preference.status)
        .animation(look.fade, value: preference.problem)
        // Genel shown again (another section, the settings opened): the user may have changed it in System Settings.
        .onAppear { preference.refresh() }
        // Leaving Genel ends the task with the row; closing the settings takes the surface out of its window, which ends it
        // too (measured in `whileWaitingForApprovalTheRowReadsTheStatusByItself`). The surface's `isShown`, read at each
        // turn, is the second guard, should SwiftUI ever keep a task of a view out of its window.
        .task(id: preference.needsApproval) {
            guard preference.needsApproval else { return }
            await preference.followApproval { [surface] in surface?.isShown != false }
        }
    }

    /// The line under the switch: a failed turn first, then the wait for approval; nil when all is as the switch shows.
    static func line(_ preference: LoginItemPreference) -> (text: String, warns: Bool)? {
        switch preference.problem {
        case .couldNotTurnOn: return (SettingsKitStrings.loginItemNotAdded, true)
        case .couldNotTurnOff: return (SettingsKitStrings.loginItemNotRemoved, true)
        case nil: return preference.needsApproval ? (SettingsKitStrings.loginItemNeedsApproval, false) : nil
        }
    }
}
