import AccountKit
import AccountViewKit
import AppKit
import SwiftUI

// The Claude accounts' cards in the settings window's pane (feat/acct-settings; the owner, 2026-12-19: "show the account
// cards in the settings window's Claude accounts section instead of the agents dashboard"). The cards are AccountViewKit's
// own (`AccountsSectionView` in its `.settingsWindow` presentation, its `AccountCardView`s), hosted as AppKit views, as
// the dashboard's slot hosted them: sized by width, measured again when cards or the banner come and go.

/// The cards, the banner over them and the ways to add an account, at the pane's width, in the window's colours. As tall
/// as the section asks at that width: asked again when it says its height changed (`pageRevision`), as About's page is.
struct AccountCardsSlot: View {
    @Environment(\.look) private var look
    /// A hosted page changed its height (`SettingsWindowView.pageChanged`): the slot is measured again.
    @Environment(\.pageRevision) private var revision
    @Environment(\.readingGroup) private var group
    /// The one view for the slot while it is shown (made in `body`, kept across updates).
    @State private var holder = AccountCardsHolder()
    var service: AccountService
    var context: SettingsContext
    var width: CGFloat

    var body: some View {
        // Read, so that a change of the section's height measures it again.
        let _ = revision
        let view = holder.view(for: service, theme: Self.theme(look))
        AccountCardsHost(view: view, signIn: context.signInAccount, openPanel: context.openAccountsPanel, theme: Self.theme(look),
                         look: look, group: group)
            .frame(width: width, height: ceil(view.section.preferredHeight(width: width)), alignment: .topLeading)
    }

    /// The window's look, not the terminal's: light or dark as the window is drawn, its accent (the theme's, lifted onto
    /// the window's palette), its background, and the window's cards' shape.
    static func theme(_ look: Look) -> AccountTheme {
        AccountTheme(isDark: look.dark, accent: look.accentHex, background: look.base.background, surface: .settingsWindow)
    }
}

@MainActor
private final class AccountCardsHolder {
    private var made: AccountCardsView?

    func view(for service: AccountService, theme: AccountTheme) -> AccountCardsView {
        if let made, made.section.service === service { return made }
        let view = AccountCardsView(service: service, theme: theme)
        made = view
        return view
    }
}

private struct AccountCardsHost: NSViewRepresentable {
    var view: AccountCardsView
    var signIn: (@MainActor (AccountService.SignInLaunch) -> Void)?
    var openPanel: (@MainActor (NSRect) -> Void)?
    var theme: AccountTheme
    var look: Look
    var group: ReadingGroup

    func makeNSView(context _: Context) -> AccountCardsView {
        update(view)
        return view
    }

    func updateNSView(_ view: AccountCardsView, context _: Context) { update(view) }

    private func update(_ view: AccountCardsView) {
        view.readingGroup = group
        view.setDoors(signIn: signIn, openPanel: openPanel)
        view.apply(theme: theme, dark: look.dark, contrast: look.increasedContrast, transparency: look.reducedTransparency, motion: look.reduceMotion)
    }
}

/// Something the settings window's Tab walks into that is not one of its own controls: an AppKit view whose keyboard stops
/// it names in reading order. The window places it among its controls by its frame and reading group.
@MainActor
protocol SettingsKeyBlock: NSView {
    var keyViews: [NSView] { get }
    var readingGroup: ReadingGroup { get }
}

/// Holds the accounts section in the pane. Tab from one of its buttons or switches goes on in the window's reading order
/// (the switch above it, the menu bar rows below); the window's own keys (Esc, ⌘W, ⌘1–9) pass by as they do from any
/// control.
final class AccountCardsView: NSView, SettingsKeyBlock, KeyViewOrder {
    let section: AccountsSectionView
    var readingGroup = ReadingGroup.pane
    private var options: [Bool]?
    private var doors: (signIn: Bool, openPanel: Bool)?

    init(service: AccountService, theme: AccountTheme) {
        section = AccountsSectionView(service: service, theme: theme, presentation: .settingsWindow)
        super.init(frame: .zero)
        // Two columns of cards from the pane's width at the window's first size (one below it: long words need the room).
        section.twoColumnsFrom = SettingsWindowMetrics.cardColumns
        addSubview(section)
        section.onHeightChange = { [weak self] _ in self?.heightChanged() }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override func isAccessibilityElement() -> Bool { false }

    override func layout() {
        super.layout()
        if section.frame != bounds { section.frame = bounds }
        // Given a height the section does not ask at this width (it changed while the slot was not yet in the window, as
        // when the app's doors bring "Change order…" before the first layout): the pane measures it again, once per height.
        let wanted = ceil(section.preferredHeight(width: bounds.width))
        if bounds.width > 0, abs(wanted - bounds.height) > 0.5, wanted != askedFor {
            askedFor = wanted
            heightChanged()
        }
    }

    /// The last height asked for by `layout`, so that a slot the pane cannot make taller asks once, not at every layout.
    private var askedFor: CGFloat = -1

    var keyViews: [NSView] { section.keyViews }

    /// The app's doors: the sign-in in a terminal tab, the accounts panel for the order. Set again only when one comes or
    /// goes (setting `onOpenRules` lays the section out again).
    func setDoors(signIn: (@MainActor (AccountService.SignInLaunch) -> Void)?, openPanel: (@MainActor (NSRect) -> Void)?) {
        let now = (signIn != nil, openPanel != nil)
        if let doors, doors == now { return }
        doors = now
        section.onSignIn = signIn.map { run in { launch in run(launch) } }
        section.onOpenRules = openPanel.map { run in { rect in run(rect) } }
    }

    /// The window's light or dark, its colours and its accessibility settings; the section is styled again only when
    /// something changed.
    func apply(theme: AccountTheme, dark: Bool, contrast: Bool, transparency: Bool, motion: Bool) {
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        if self.appearance?.name != appearance?.name { self.appearance = appearance }
        let wanted = [contrast, transparency, motion]
        if options != wanted {
            options = wanted
            section.setDisplayOptions(contrast: contrast, transparency: transparency, motion: motion)
        }
        if section.theme != theme { section.theme = theme }
    }

    /// Cards or the banner came or went: the pane measures the slot again on the run loop's next turn.
    private func heightChanged() {
        var view: NSView? = superview
        while let next = view, !(next is SettingsWindowView) { view = next.superview }
        (view as? SettingsWindowView)?.pageChanged()
    }

    // MARK: keys

    /// Tab and Shift-Tab from a button or switch of the cards: the window's next or previous stop.
    override func keyDown(with event: NSEvent) {
        guard event.keyCode == 48, event.modifierFlags.isDisjoint(with: [.command, .control, .option]),
              let current = window?.firstResponder as? NSView, let host = enclosingHost else { return super.keyDown(with: event) }
        host.moveFocus(from: current, backwards: event.modifierFlags.contains(.shift))
    }

    /// One of the cards' buttons or switches hid with the keyboard on it (a card's "Switch" once its account is the active
    /// one, "Keep" once pressed): AppKit gives the keyboard to the stop that reads next in the window's order.
    func keyView(after view: NSView) -> NSView? { enclosingHost?.stop(after: view, backwards: false) }

    private var enclosingHost: (any SettingsControlHost)? {
        var view: NSView? = superview
        while let next = view, !(next is any SettingsControlHost) { view = next.superview }
        return view as? any SettingsControlHost
    }
}
