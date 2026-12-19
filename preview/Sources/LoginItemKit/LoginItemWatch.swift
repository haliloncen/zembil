import AppKit

/// When the app reads the login item again because the user may have changed it in System Settings → General → Login
/// Items while Zembil ran:
/// - Zembil becomes the active app (`NSApplication.didBecomeActiveNotification`);
/// - while the settings are shown, another app comes forward (`NSWorkspace.didActivateApplicationNotification`): the
///   user went to System Settings, or came back from it to some other app;
/// - while the settings are shown, Zembil's panel becomes key (`NSWindow.didBecomeKeyNotification`). The panel is
///   non-activating and stays in view above System Settings: a click back into it makes it key without making Zembil
///   active, so neither of the others is posted for exactly the way back from "Open Login Items…".
/// The row also reads it on its own while it waits for approval (`LoginItemPreference.followApproval`).
@MainActor
public final class LoginItemWatch {
    private let preference: LoginItemPreference
    private let settingsShown: @MainActor () -> Bool
    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []

    /// `panel` is the window the settings are shown in; `center` and `workspace` are the app's and NSWorkspace's
    /// notification centers, others in tests.
    public init(preference: LoginItemPreference, panel: NSWindow, settingsShown: @escaping @MainActor () -> Bool,
                center: NotificationCenter = .default, workspace: NotificationCenter = NSWorkspace.shared.notificationCenter) {
        self.preference = preference
        self.settingsShown = settingsShown
        observe(center, NSApplication.didBecomeActiveNotification, object: nil, always: true)
        observe(workspace, NSWorkspace.didActivateApplicationNotification, object: nil, always: false)
        observe(center, NSWindow.didBecomeKeyNotification, object: panel, always: false)
    }

    isolated deinit {
        for observer in observers { observer.center.removeObserver(observer.token) }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, object: AnyObject?, always: Bool) {
        let token = center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.seen(always: always) }
        }
        observers.append((center, token))
    }

    private func seen(always: Bool) {
        guard always || settingsShown() else { return }
        preference.refresh()
    }
}
