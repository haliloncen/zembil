import AboutKit
import AppKit
import SettingsKit

/// "About Zembil": the settings window's last section (feat/v2-sw-wire), from both menus, the update's notice and the
/// sidebar. The panel has no About surface any more. AboutKit's page, in the window's colours: light or dark by the
/// system's appearance, the theme's accent as the window shows it.
extension AppController {
    /// The page's colours as the window gives them.
    static func aboutTheme(_ colors: SettingsPageColors) -> AboutTheme {
        AboutTheme(isDark: colors.isDark, background: colors.background, foreground: colors.foreground, accent: colors.accent, accent2: colors.accent2)
    }

    /// The settings window on About; it stays as it is (the panel too).
    func showAbout() { openSettings(.about) }

    /// The About section's page at the pane's width, in the window's colours; made the first time it is shown and kept.
    /// Asked again whenever the window's colours or its width change, and when the page's own height changes (its
    /// update rows), so that it is never dark in a light window and never cut.
    func aboutSection(width: CGFloat, colors: SettingsPageColors) -> (view: NSView, height: CGFloat) {
        Self.aboutSection(aboutPage ?? makeAboutPage(), width: width, colors: colors)
    }

    /// The page in the window's colours (restyled only when they changed) and its height at `width`.
    static func aboutSection(_ page: AboutView, width: CGFloat, colors: SettingsPageColors) -> (view: NSView, height: CGFloat) {
        let theme = aboutTheme(colors)
        if page.theme != theme { page.theme = theme }
        // One page in the pane's scrolling page: no scroll view of its own, the light faded at its edges.
        if !page.hostedInPage { page.hostedInPage = true }
        return (page, page.preferredSize(width: width).height)
    }

    private func makeAboutPage() -> AboutView {
        if agentRun {
            // Agent runs open no browser and leave the clipboard alone: they only say what they would do.
            AboutLinks.open = { Log.life("about link: \($0.absoluteString)") }
            AboutLinks.copy = { Log.life("about copy: \($0)") }
        }
        let page = AboutView(theme: .dark)
        page.hostedInPage = true
        page.onEvent = { Log.life("about: \($0)") }
        page.onUpdateAction = { [weak self] in self?.aboutUpdateAction($0) }
        page.update = aboutUpdate
        // Later, the update rows came or went, or the thanks' list opened or closed: the pane asks the page's height again.
        page.onLayoutChange = { [weak self] in self?.settingsLink.controller?.view.pageChanged() }
        aboutPage = page
        return page
    }

    /// The settings window is open on About.
    var isAboutOpen: Bool { isSettingsOpen && settingsLink.controller?.view.section == .about }

    /// About's update rows as the updater has them now (the window opens on About, or the updater changed).
    func refreshAboutRows() {
        guard let page = aboutPage else { return }
        page.update = aboutUpdate
        page.refreshUpdateRows()
    }
}
