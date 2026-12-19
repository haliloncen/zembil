import AppKit
import UniformTypeIdentifiers

/// The system's save and open panels for settings files (docs/v2/settings.md, "Ayar dosyası"), as sheets on the settings
/// window (feat/v2-sw-wire, docs/v2/settingswindow.md phase 1).
///
/// The settings window is a normal window that the app made active when it opened, so a sheet on it takes the keyboard as
/// any sheet does, stays on the window's Space and moves with it, and Esc in it belongs to it. Nothing is activated or
/// deactivated here, and nothing touches the quake panel: it neither shows nor hides for a file panel. One file panel at a
/// time; a second press brings the open one forward.
@MainActor
enum FilePanels {
    private static var current: NSSavePanel?

    static func save(name: String, sheetOn window: NSWindow, done: @escaping @MainActor (URL?) -> Void) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = [.json]
        panel.canCreateDirectories = true
        run(panel, on: window, done: done)
    }

    static func open(sheetOn window: NSWindow, done: @escaping @MainActor (URL?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        run(panel, on: window, done: done)
    }

    private static func run(_ panel: NSSavePanel, on window: NSWindow, done: @escaping @MainActor (URL?) -> Void) {
        if let current {
            current.makeKeyAndOrderFront(nil)
            return
        }
        current = panel
        panel.beginSheetModal(for: window) { response in
            MainActor.assumeIsolated {
                current = nil
                done(response == .OK ? panel.url : nil)
            }
        }
    }
}
