import AccountKit
import AccountViewKit
import SwiftUI

// Claude accounts laid out for the settings window's pane (feat/v2-sw-sections-b, docs/v2/settingswindow.md, "The pane"
// and phase 3). The controls are the settings' own family; only the rules are new here, moved from the accounts panel's
// rules page (AccountViewKit's `PanelRulesView` in its editor mode, which is gone; the panel keeps its summary and "Rules ›"
// opens this section).

/// The feature's switch; while it is on, the accounts as cards (`AccountCardsSlot`, feat/acct-settings), the accounts' own
/// menu bar item (shown or not, with the account's name or not, what it shows) and auto-switch as a card with every rule.
///
/// Where each value lives, as before the move: the switch, the menu bar item and the rules are settings (the model:
/// `claudeAccounts`, `accountsMenuBar…`, `accountRules`, which the app hands to the service as it did from the panel's
/// editor); auto-switch's own switch and what it would do next are the service's (`SettingsContext.accountService`), as in
/// the accounts panel.
struct WideAccountsSection: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var context: SettingsContext
    var width: CGFloat

    @State private var showsMore = false

    static let columnGap: CGFloat = 24

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        let column = split ? ((width - Self.columnGap) / 2).rounded(.down) : width
        VStack(alignment: .leading, spacing: 0) {
            // Not the section's name again (it stands over the pane): what the switch turns on. Its sentence shows while it
            // is off; while it is on, the rows under it say it (VoiceOver reads it as the switch's help either way).
            GlassToggle(title: AccountStrings.switchingTitle, detail: model.claudeAccounts ? nil : AccountStrings.settingsDetail,
                        help: AccountStrings.settingsDetail, isOn: model.claudeAccounts) { model.claudeAccounts = $0 }
            if model.claudeAccounts {
                // The accounts themselves (feat/acct-settings: here, no longer in the agents dashboard): the banner when
                // something needs saying, a card per account, the two ways to add one, the way to the priority order.
                // Only while the feature runs (never in an agent run): the service is the app's.
                if let service = context.accountService, service.settings.enabled {
                    AccountCardsSlot(service: service, context: context, width: width)
                        .padding(.top, 12)
                        .padding(.bottom, 10)
                        .transition(.opacity)
                }
                menuBar(column: column, split: split)
                    .padding(.top, 6)
                    .transition(.opacity)
                AutoSwitchCard(model: model, service: context.accountService, width: width, showsMore: $showsMore)
                    .padding(.top, 16)
                    .transition(.opacity)
            }
        }
        .animation(look.fade, value: model.claudeAccounts)
    }

    /// The accounts' own menu bar item: whether it shows and whether it names the account, side by side; what it shows
    /// across under them. While the item is off, what shapes it stays in sight, dimmed.
    private func menuBar(column: CGFloat, split: Bool) -> some View {
        let shown = model.accountsMenuBar
        let show = GlassToggle(title: AccountStrings.menuBarTitle, isOn: shown) { model.accountsMenuBar = $0 }
        let name = GlassToggle(title: AccountStrings.showAccountName, isOn: model.accountsMenuBarName) { model.accountsMenuBarName = $0 }
            .opacity(shown ? 1 : 0.4)
            .allowsHitTesting(shown)
        return VStack(alignment: .leading, spacing: 0) {
            if split {
                HStack(alignment: .top, spacing: Self.columnGap) {
                    show.frame(width: column)
                    name.frame(width: column)
                }
            } else {
                show
                name
            }
            Caption(text: AccountStrings.menuBarShows).padding(.top, 8).padding(.bottom, 6)
            LensSegments(title: AccountStrings.menuBarShows, choices: MenuBarDisplay.allCases.map { ($0, $0.label) }, selection: model.accountsMenuBarShows,
                         textSize: 12, height: 30) { model.accountsMenuBarShows = $0 }
                .opacity(shown ? 1 : 0.4)
                .allowsHitTesting(shown)
        }
        .animation(look.fade, value: shown)
    }
}

/// Auto-switch as a card: its switch with what it would do next beside it; how the next account is chosen (and going back
/// to priority) beside the two lines; "More" with the note on the lines beside it; behind "More", the rarely needed rules.
/// Every rule keeps the sentence it had on the accounts panel's rules page. Two columns from
/// `SettingsWindowMetrics.twoColumns`, read one after the other (`ReadingGroup`); one below, each part under the last.
struct AutoSwitchCard: View {
    @Environment(\.look) private var look
    var model: SettingsModel
    var service: AccountService?
    var width: CGFloat
    @Binding var showsMore: Bool

    static let pad: CGFloat = 16
    static let columnGap: CGFloat = 24
    /// The panel's steps: a point, a point, a minute, five minutes; a tick at each default.
    static let fiveHourScale = SliderScale(SettingsLimits.accountsLine, step: 1, magnets: [AutoSwitchRules().fiveHourLine])
    static let weeklyScale = SliderScale(SettingsLimits.accountsLine, step: 1, magnets: [AutoSwitchRules().weeklyLine])
    static let gainScale = SliderScale(SettingsLimits.accountsGain, step: 1, magnets: [AutoSwitchRules().minimumGain])
    static let pauseScale = SliderScale(SettingsLimits.accountsPauseMinutes, step: 1, magnets: [0, AutoSwitchRules().cooldown / 60])
    static let staleScale = SliderScale.stops(SettingsLimits.accountsStaleMinutes, step: 5)

    var body: some View {
        let split = width >= SettingsWindowMetrics.twoColumns
        let inner = width - 2 * Self.pad
        let column = split ? ((inner - Self.columnGap) / 2).rounded(.down) : inner
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let moreCapsule = DisclosureCapsule(title: AccountStrings.more, isOpen: showsMore) { withAnimation(look.surface) { showsMore.toggle() } }
            .environment(\.readingGroup, .below)
        VStack(alignment: .leading, spacing: 0) {
            header(split: split, column: column)
            if split {
                HStack(alignment: .top, spacing: Self.columnGap) {
                    choice.frame(width: column, alignment: .leading).environment(\.readingGroup, .leftColumn)
                    lines.frame(width: column, alignment: .leading).environment(\.readingGroup, .rightColumn)
                }
                .padding(.top, 12)
                // The note under the lines, beside "More": a row of its own would have made the card the pane's height
                // and more in some languages.
                HStack(alignment: .top, spacing: Self.columnGap) {
                    moreCapsule.frame(width: column, alignment: .leading)
                    sentence(AccountStrings.linesOnlyWhatItHas).tellsWhere(AccountStrings.linesOnlyWhatItHas).frame(width: column, alignment: .leading)
                }
                .padding(.top, 10)
            } else {
                choice.padding(.top, 12).environment(\.readingGroup, .leftColumn)
                lines.padding(.top, 14).environment(\.readingGroup, .rightColumn)
                sentence(AccountStrings.linesOnlyWhatItHas).tellsWhere(AccountStrings.linesOnlyWhatItHas).padding(.top, 8)
                moreCapsule.padding(.top, 12)
            }
            if showsMore {
                more(split: split, column: column)
                    .padding(.top, 12)
                    .transition(.opacity)
            }
        }
        .padding(Self.pad)
        .frame(width: width, alignment: .leading)
        .background(shape.fill(look.raised))
        .overlay(Rim(shape: shape, strength: 0.55))
        .animation(look.fade, value: model.accountsStrategy)
    }

    /// Auto-switch's switch and, beside it (under it in one column), what it would do next with the accounts as they are
    /// (the panel's prediction, told again each minute for its times). Without a service, the name alone.
    @ViewBuilder private func header(split: Bool, column: CGFloat) -> some View {
        if let service {
            // claude-swap manages the accounts: the switch waits, as in the panel (a press from the keyboard too).
            let toggle = GlassToggle(title: AccountStrings.autoSwitch, isOn: service.settings.autoSwitch) { if !service.swapToolRunning { service.setAutoSwitch($0) } }
                .opacity(service.swapToolRunning ? 0.4 : 1)
                .allowsHitTesting(!service.swapToolRunning)
            if split {
                HStack(alignment: .center, spacing: Self.columnGap) {
                    toggle.frame(width: column)
                    prediction(service).frame(width: column, alignment: .leading)
                }
            } else {
                toggle
                prediction(service).padding(.top, 2)
            }
        } else {
            Caption(text: AccountStrings.autoSwitch)
        }
    }

    private func prediction(_ service: AccountService) -> some View {
        TimelineView(.everyMinute) { _ in
            let forecast = PanelForecast.make(service, now: service.now)
            // SF Symbol names. l10n-scan: off
            let symbol = forecast.warns ? "exclamationmark.triangle" : "arrow.triangle.branch"
            // l10n-scan: on
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).accessibilityHidden(true)
                Text(forecast.prediction).font(.system(size: 12, weight: .medium)).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(forecast.warns ? look.warning : look.accent)
        }
    }

    /// How the next account is chosen, its sentence, and (by priority) going back to a higher account.
    private var choice: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: AccountStrings.strategyTitle).padding(.bottom, 6)
            LensSegments(title: AccountStrings.strategyTitle, choices: [(SwitchStrategy.priority, AccountStrings.byPriority), (.mostRoom, AccountStrings.mostRoom)],
                         selection: model.accountsStrategy, textSize: 12, height: 30) { model.accountsStrategy = $0 }
            sentence(model.accountsStrategy == .priority ? AccountStrings.byPriorityDetail : AccountStrings.mostRoomDetail)
                .padding(.top, 6)
            if model.accountsStrategy == .priority {
                GlassToggle(title: AccountStrings.returnTitle, detail: AccountStrings.returnDetail, isOn: model.accountsReturnToPriority) {
                    model.accountsReturnToPriority = $0
                }
                .padding(.top, 6)
                .transition(.opacity)
            }
        }
    }

    /// The two lines (the note that a line counts only for a window the account has comes after them).
    private var lines: some View {
        let rules = AutoSwitchRules()
        return VStack(alignment: .leading, spacing: 0) {
            rule(AccountStrings.fiveHourLineTitle, AccountStrings.fiveHourLineDetail, value: model.accountsFiveHourLine, scale: Self.fiveHourScale,
                 defaultValue: rules.fiveHourLine, format: AutoSwitchRuleText.line, setting: .accountsFiveHourLine, path: \.accountsFiveHourLine)
            rule(AccountStrings.weeklyLineTitle, AccountStrings.weeklyLineDetail, value: model.accountsWeeklyLine, scale: Self.weeklyScale,
                 defaultValue: rules.weeklyLine, format: AutoSwitchRuleText.line, setting: .accountsWeeklyLine, path: \.accountsWeeklyLine)
                .padding(.top, 10)
        }
    }

    /// The minimum gain, the pause between switches and how long a reading counts.
    @ViewBuilder private func more(split: Bool, column: CGFloat) -> some View {
        let rules = AutoSwitchRules()
        let gain = rule(AccountStrings.gainTitle, AccountStrings.gainDetail, value: model.accountsMinimumGain, scale: Self.gainScale,
                        defaultValue: rules.minimumGain, format: AutoSwitchRuleText.gain, setting: .accountsMinimumGain, path: \.accountsMinimumGain)
        let pause = rule(AccountStrings.pauseTitle, AccountStrings.pauseDetail, value: model.accountsPauseMinutes, scale: Self.pauseScale,
                         defaultValue: rules.cooldown / 60, format: { AutoSwitchRuleText.pause(minutes: $0) }, setting: .accountsPauseMinutes,
                         path: \.accountsPauseMinutes)
        let stale = rule(AccountStrings.staleTitle, AccountStrings.staleDetail, value: model.accountsStaleMinutes, scale: Self.staleScale,
                         defaultValue: rules.staleAfter / 60, format: { AutoSwitchRuleText.stale(minutes: $0) }, setting: .accountsStaleMinutes,
                         path: \.accountsStaleMinutes)
        if split {
            // Read column by column: the gain, then how long a reading counts under it; the pause beside them.
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: Self.columnGap) {
                    gain.frame(width: column, alignment: .leading).environment(\.readingGroup, .below)
                    pause.frame(width: column, alignment: .leading).environment(\.readingGroup, .belowRight)
                }
                stale.frame(width: column, alignment: .leading).environment(\.readingGroup, .below)
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                gain
                pause
                stale
            }
            .environment(\.readingGroup, .below)
        }
    }

    /// A rule: its name and value over the track (`StackedSliderRow`'s, but the name may take a second line: some are long
    /// and stand in half the pane), its sentence under it.
    private func rule(_ title: String, _ detail: String, value: Double, scale: SliderScale, defaultValue: Double, format: @escaping (Double) -> String,
                      setting: SettingsChange.Setting, path: ReferenceWritableKeyPath<SettingsModel, Double>) -> some View {
        let set: (Double, ControlPhase) -> Void = { model.write(setting, $1, $0, to: path) }
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title).font(.system(size: 13)).foregroundStyle(look.label).lineLimit(2).minimumScaleFactor(0.9)
                    .fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
                Spacer(minLength: 4)
                ValueField(title: title, text: format(value), digits: Readout.plain(value, decimals: 0), decimals: 0) { set(scale.quantised($0), .jump) }
            }
            .frame(minHeight: 26)
            GlassSlider(title: title, value: value, scale: scale, defaultValue: defaultValue, format: format, set: set)
            sentence(detail).padding(.top, 2)
        }
    }

    private func sentence(_ text: String) -> some View {
        Text(text).font(.system(size: 11.5)).foregroundStyle(look.label3).fixedSize(horizontal: false, vertical: true)
    }
}
