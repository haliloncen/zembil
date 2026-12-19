import AgentKit
import AppKit
import LocaleKit
import Charts
import SwiftUI

/// What the SwiftUI side reads. Changed only by `AgentDashboardView`.
@MainActor @Observable
final class DashboardModel {
    var snapshot: AgentSnapshot?
    var theme = AgentPanelTheme.standard
    var width: CGFloat = 320
    var markImage: ((AgentKind) -> NSImage?)?
    var reduceMotion = false
    /// Numbers, shares, tokens and hours as the shown language writes them, whatever the Mac's region (pack9: it was the
    /// region's, so a Turkish dashboard said "6.5 sa."); dates with the region's order too.
    var locale = AppLocale.numbers
    var dateLocale = AppLocale.current
    /// The tab chosen last, and the tabs there are (summary first).
    var chosen = DashboardTab.summary
    var tabs: [DashboardTab] = [.summary]
    var shown: DashboardTab { DashboardTabs.shown(chosen, among: tabs) }
    /// What the summary compares the agents by: today, or the chart's days.
    var range = SummaryRange.window
    /// The strip shows the tabs' names; when it shows marks only, an agent's tab names its agent over its numbers.
    var namesInStrip = true
    /// A row of the summary asks for its agent's tab.
    @ObservationIgnored var onChoose: ((DashboardTab) -> Void)?
    /// Measured from the tiles' labels in the language shown, so none is cut.
    let compactBelow = DashboardLayout.compactBelow(labels: DashboardModel.tileLabels)

    var isCompact: Bool { width < compactBelow }
    /// In a row, a label takes two lines here; all of them keep room for two then.
    var labelsWrap: Bool { !isCompact && DashboardLayout.labelsWrap(Self.tileLabels, width: width) }

    static var tileLabels: [String] { [AgentPanelKitStrings.tokensToday, AgentPanelKitStrings.cacheHit, AgentPanelKitStrings.sessionsNow] }
}

struct DashboardContent: View {
    let model: DashboardModel

    var body: some View {
        let palette = Palette(theme: model.theme)
        let format = Format(locale: model.locale, dates: model.dateLocale)
        let shown = model.shown
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 20) {
                if case let .tool(kind) = shown, !model.namesInStrip {
                    // The strip shows marks only: whose numbers these are, in words.
                    ToolHeading(kind: kind, running: model.snapshot?.tools[kind]?.running.count ?? 0, model: model, palette: palette)
                }
                Progress(model: model, palette: palette)
                if let s = model.snapshot, !s.agents.isEmpty {
                    switch shown {
                    case .summary:
                        SummaryContent(snapshot: s, model: model, palette: palette, format: format)
                    case let .tool(kind):
                        if let tool = s.tools[kind] {
                            ToolContent(kind: kind, snapshot: tool, model: model, palette: palette, format: format)
                        } else if s.progress.isFinished {
                            Text(AgentPanelKitStrings.empty).font(.system(size: 13)).foregroundStyle(palette.ink3).padding(.top, 8)
                        }
                        // While the first scan runs the stored tab waits for its agent's files, under the progress line.
                    }
                } else if model.snapshot?.progress.isFinished == true {
                    Text(AgentPanelKitStrings.empty).font(.system(size: 13)).foregroundStyle(palette.ink3).padding(.top, 8)
                }
            }
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // Each tab starts at its top.
        .id(shown)
        .scrollIndicators(.automatic)
        .scrollContentBackground(.hidden)
        .environment(\.colorScheme, model.theme.isDark ? .dark : .light)
        .environment(\.locale, model.locale)
        .animation(model.reduceMotion ? nil : .smooth(duration: 0.45), value: model.snapshot)
        .transition(.opacity)
        .animation(.easeOut(duration: model.reduceMotion ? 0.12 : 0.2), value: shown)
    }
}

/// One agent alone: today's tiles, its totals for today, 30 days and all time, its days, its sessions, models, projects and cost. An agent without token counts on
/// disk (Cursor) shows its sessions and time.
struct ToolContent: View {
    let kind: AgentKind
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    var body: some View {
        let s = snapshot
        if s.agents.first?.hasTokens == false {
            Text(AgentPanelKitStrings.noTokens(kind.name))
                .font(.system(size: 11.5)).foregroundStyle(palette.ink3).fixedSize(horizontal: false, vertical: true)
            TotalsTable(snapshot: s, palette: palette, format: format, tokens: false, width: model.width)
        } else {
            Tiles(snapshot: s, palette: palette, format: format, compact: model.isCompact, labelsWrap: model.labelsWrap)
            // Today, 30 days and all time for this agent alone, as the summary shows them for all (owner, 2026-12-18).
            TotalsTable(snapshot: s, palette: palette, format: format, width: model.width)
            DaysChart(snapshot: s, palette: palette, format: format, compact: model.isCompact, width: model.width, tint: palette.tint(kind))
        }
        RunningList(snapshot: s, model: model, palette: palette, format: format)
        if !s.models.isEmpty { ModelList(snapshot: s, model: model, palette: palette, format: format) }
        if !s.projects.isEmpty { ProjectList(snapshot: s, palette: palette, format: format) }
        if !s.longest.isEmpty { LongestList(snapshot: s, model: model, palette: palette, format: format) }
        CostNote(snapshot: s, palette: palette, format: format)
    }
}

// MARK: - Parts

/// An agent's tab while the strip shows marks only: its mark, its name and how many of its sessions run.
struct ToolHeading: View {
    let kind: AgentKind
    let running: Int
    let model: DashboardModel
    let palette: Palette

    var body: some View {
        let mark = AgentMark(kind: kind, tint: palette.tint(kind), size: 14, image: model.markImage?(kind)).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1.5 }
        let name = Text(kind.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(palette.ink).lineLimit(1).fixedSize()
        // The running count goes first when the pane is too narrow for it; the name stays whole.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                mark
                name
                if running > 0 {
                    Circle().fill(palette.live).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 1 }
                    Text(AgentPanelKitStrings.running(running)).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3).lineLimit(1).fixedSize()
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                mark
                name
                if running > 0 { Circle().fill(palette.live).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 1 } }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(running > 0 ? kind.name + ", " + AgentPanelKitStrings.running(running) : kind.name)
        .accessibilityAddTraits(.isHeader)
    }
}

struct DashSection<Content: View>: View {
    let title: String
    var detail: String?
    let palette: Palette
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(palette.ink2)
                Spacer(minLength: 8)
                if let detail { Text(detail).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3).lineLimit(1) }
            }
            content
        }
        .accessibilityElement(children: .contain)
    }
}

/// While the first scan runs: how far it is.
private struct Progress: View {
    let model: DashboardModel
    let palette: Palette

    var body: some View {
        if let progress = model.snapshot?.progress, !progress.isFinished {
            HStack(alignment: .center, spacing: 8) {
                ProgressView(value: progress.fraction)
                    .progressViewStyle(.linear)
                    .tint(palette.accent)
                    .frame(width: model.isCompact ? 44 : 64)
                Text(AgentPanelKitStrings.reading(progress.filesDone, progress.filesTotal))
                    .font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
    }
}

struct Tiles: View {
    let snapshot: AgentSnapshot
    let palette: Palette
    let format: Format
    let compact: Bool
    let labelsWrap: Bool

    var body: some View {
        let today = snapshot.today
        let ratio = today.cacheHitRatio ?? snapshot.window.cacheHitRatio
        let tiles = Group {
            Tile(label: AgentPanelKitStrings.tokensToday, value: format.tokens(today.total),
                 detail: AgentPanelKitStrings.inOut(format.tokens(today.input), format.tokens(today.output)), palette: palette, compact: compact,
                 labelLines: labelsWrap ? 2 : 1, spoken: AgentPanelKitStrings.tokensAmount(format.tokens(today.total)))
            Tile(label: AgentPanelKitStrings.cacheHit, value: ratio.map(format.percent) ?? "–",
                 detail: AgentPanelKitStrings.written(format.tokens(today.cacheWrite)), palette: palette, compact: compact, labelLines: labelsWrap ? 2 : 1, ring: ratio)
            Tile(label: AgentPanelKitStrings.sessionsNow, value: snapshot.running.count.formatted(.number.locale(format.locale)),
                 detail: AgentPanelKitStrings.sessionsToday(snapshot.sessionsToday), palette: palette, compact: compact, labelLines: labelsWrap ? 2 : 1, live: !snapshot.running.isEmpty)
        }
        if compact {
            VStack(spacing: 8) { tiles }
        } else {
            HStack(alignment: .top, spacing: 8) { tiles }.fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct Tile: View {
    let label: String
    let value: String
    let detail: String
    let palette: Palette
    let compact: Bool
    /// Lines kept for the label, so the numbers of a row line up.
    var labelLines = 1
    var ring: Double?
    var live = false
    /// What VoiceOver says for the number, when the number alone is not enough.
    var spoken: String?

    var body: some View {
        let number = Text(value)
            .font(.system(size: compact ? 22 : 25, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(palette.ink)
            .contentTransition(.numericText())
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        let caption = Text(detail).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3)
        // The label on its own row, so a long word in any language is never cut; it may take two lines.
        VStack(alignment: .leading, spacing: compact ? 2 : 3) {
            heading
            HStack(alignment: .center, spacing: 7) {
                number
                if let ring { Ring(share: ring, palette: palette) }
            }
            .frame(height: compact ? 28 : 32, alignment: .leading)
            caption.lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 9 : 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.well))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(palette.hairline, lineWidth: palette.theme.increaseContrast ? 1 : 0))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue((spoken ?? value) + ", " + detail)
    }

    private var heading: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            if live { Circle().fill(palette.live).frame(width: 6, height: 6).alignmentGuide(.firstTextBaseline) { $0[.bottom] } }
            Text(label).font(.system(size: 11, weight: .medium)).foregroundStyle(palette.ink2)
                .lineLimit(2, reservesSpace: labelLines == 2).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct Ring: View {
    let share: Double
    let palette: Palette

    var body: some View {
        ZStack {
            Circle().stroke(palette.hairline, lineWidth: 3)
            Circle().trim(from: 0, to: max(0.001, min(1, share))).stroke(palette.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90))
        }
        .frame(width: 18, height: 18)
        .accessibilityHidden(true)
    }
}

/// Two charts on one row of days: every token (the cache is most of it), and below, on its own scale, the new tokens
/// that did not come from the cache. One scale each: the new ones would be a sliver on the first.
struct DaysChart: View {
    let snapshot: AgentSnapshot
    let palette: Palette
    let format: Format
    let compact: Bool
    let width: CGFloat
    /// An agent's tab draws its days in the agent's colour.
    var tint: Color?

    private struct Bar: Identifiable {
        let day: Date, noon: Date, tokens: Int64, isToday: Bool
        var id: Date { day }
    }

    private func bars(_ tokens: (TokenCounts) -> Int64) -> [Bar] {
        let calendar = Calendar.current, last = snapshot.days.last?.start
        return snapshot.days.map { Bar(day: $0.start, noon: calendar.date(byAdding: .hour, value: 12, to: $0.start) ?? $0.start, tokens: tokens($0.tokens), isToday: $0.start == last) }
    }

    var body: some View {
        let days = snapshot.days
        let all = bars(\.total), fresh = bars(\.fresh)
        let start = days.first?.start ?? snapshot.date
        let end = days.last.flatMap { Calendar.current.date(byAdding: .day, value: 1, to: $0.start) } ?? snapshot.date
        let axisWidth = DashboardLayout.axisWidth(peaks: [all.map(\.tokens).max() ?? 0, fresh.map(\.tokens).max() ?? 0], label: format.tokens)
        let axis = DayAxis.plan(days: days.count, plotWidth: width - axisWidth - 6,
                                todayWidth: DashboardLayout.width(AgentPanelKitStrings.today, DashboardLayout.dayFont), trailingRoom: axisWidth)
        DashSection(title: AgentPanelKitStrings.lastDays(days.count), detail: AgentPanelKitStrings.total(format.tokens(snapshot.window.total)), palette: palette) {
            VStack(alignment: .leading, spacing: 0) {
                chart(all, domain: start ... end, height: compact ? 84 : 100, ticks: 3, axis: nil, axisWidth: axisWidth)
                    .accessibilityLabel(AgentPanelKitStrings.lastDays(days.count))
                HStack(alignment: .firstTextBaseline) {
                    Text(AgentPanelKitStrings.fresh).font(.system(size: 11, weight: .medium)).foregroundStyle(palette.ink2)
                    Spacer(minLength: 6)
                    Text(format.tokens(snapshot.window.fresh)).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3)
                        .padding(.trailing, axisWidth + 6)
                }
                .padding(.top, 10)
                .padding(.bottom, 4)
                chart(fresh, domain: start ... end, height: compact ? 34 : 40, ticks: 2, axis: axis, axisWidth: axisWidth)
                    .accessibilityLabel(AgentPanelKitStrings.fresh)
            }
        }
    }

    private func chart(_ bars: [Bar], domain: ClosedRange<Date>, height: CGFloat, ticks: Int, axis: DayAxis?, axisWidth: CGFloat) -> some View {
        let labelled = Set(axis?.labelled.compactMap { bars.indices.contains($0) ? bars[$0].noon : nil } ?? [])
        let today = bars.last?.noon
        return Chart(bars) { bar in
            BarMark(x: .value(AgentPanelKitStrings.day, bar.day, unit: .day), y: .value(AgentPanelKitStrings.tokens, bar.tokens), width: .ratio(0.62))
                .foregroundStyle(bar.isToday ? palette.barToday(tint) : palette.barPast(tint))
                // Rounded at the data end only; flat on the baseline.
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2.5, topTrailingRadius: 2.5, style: .continuous))
        }
        .chartXScale(domain: domain)
        .chartLegend(.hidden)
        .chartXAxis {
            if axis != nil {
                // Labels sit at noon, the middle of each day's bar.
                AxisMarks(values: bars.map(\.noon).filter { labelled.contains($0) }) { value in
                    AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                        if let date = value.as(Date.self) {
                            let isToday = date == today
                            Text(isToday && axis?.todayAsWord == true ? AgentPanelKitStrings.today : date.formatted(.dateTime.day().locale(format.locale)))
                                .font(.system(size: 10, weight: isToday ? .semibold : .regular))
                                .foregroundStyle(isToday ? palette.ink : palette.ink3)
                        }
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: ticks)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(palette.hairline)
                AxisValueLabel {
                    // Zero is the baseline; the day labels need that corner.
                    if let n = value.as(Double.self), n > 0 || axis == nil {
                        Text(format.tokens(Int64(n))).font(.system(size: 10)).foregroundStyle(palette.ink3).lineLimit(1)
                            .frame(width: axisWidth, alignment: .leading)
                    } else {
                        Color.clear.frame(width: axisWidth, height: 1)
                    }
                }
            }
        }
        .frame(height: height + (axis == nil ? 0 : 16))
    }
}

/// A row with a name, a share bar and numbers at the end.
struct ShareRow<Leading: View>: View {
    let title: String
    var subtitle: String?
    let share: Double
    let value: String
    var note: String?
    let tint: Color
    let palette: Palette
    @ViewBuilder var leading: Leading

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                leading
                Text(title).font(.system(size: 12.5, weight: .medium)).foregroundStyle(palette.ink).lineLimit(1).truncationMode(.middle)
                if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundStyle(palette.ink3).lineLimit(1) }
                Spacer(minLength: 6)
                Text(value).font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(1)
                if let note { Text(note).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3).lineLimit(1) }
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.well)
                    Capsule().fill(tint.opacity(palette.theme.increaseContrast ? 1 : 0.85)).frame(width: max(3, g.size.width * min(1, max(0, share))))
                }
            }
            .frame(height: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue([AgentPanelKitStrings.tokensAmount(value), note].compactMap { $0 }.joined(separator: ", "))
    }
}

struct ModelList: View {
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    var body: some View {
        let top = Array(snapshot.models.prefix(5))
        let most = Double(top.first?.tokens.total ?? 1)
        DashSection(title: AgentPanelKitStrings.models, palette: palette) {
            ForEach(top) { m in
                ShareRow(title: m.displayName, share: Double(m.tokens.total) / max(1, most), value: format.tokens(m.tokens.total),
                         note: m.cost.map { "≈ " + format.dollars($0) }, tint: palette.tint(m.agent), palette: palette) {
                    AgentMark(kind: m.agent, tint: palette.tint(m.agent), size: 11, image: model.markImage?(m.agent)).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                }
            }
        }
    }
}

struct ProjectList: View {
    let snapshot: AgentSnapshot
    let palette: Palette
    let format: Format

    var body: some View {
        let top = Array(snapshot.projects.prefix(5))
        let most = Double(top.first?.tokens.total ?? 1)
        DashSection(title: AgentPanelKitStrings.projects, palette: palette) {
            ForEach(top) { p in
                ShareRow(title: p.name, subtitle: AgentPanelKitStrings.sessions(p.sessions), share: Double(p.tokens.total) / max(1, most),
                         value: format.tokens(p.tokens.total), tint: palette.accent, palette: palette) { EmptyView() }
            }
        }
    }
}

struct RunningList: View {
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    var body: some View {
        DashSection(title: AgentPanelKitStrings.runningSessions, palette: palette) {
            if snapshot.running.isEmpty {
                Text(AgentPanelKitStrings.nothingRunning).font(.system(size: 12)).foregroundStyle(palette.ink3)
            }
            ForEach(snapshot.running.prefix(8)) { r in
                HStack(alignment: .center, spacing: 9) {
                    ZStack(alignment: .bottomTrailing) {
                        AgentMark(kind: r.kind, tint: palette.tint(r.kind), size: 16, image: model.markImage?(r.kind))
                        Circle().fill(palette.live).frame(width: 6, height: 6)
                            .overlay(Circle().stroke(palette.background, lineWidth: 1.5)).offset(x: 3, y: 2)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.folder.isEmpty ? r.kind.name : r.folder).font(.system(size: 12.5, weight: .medium)).foregroundStyle(palette.ink).lineLimit(1).truncationMode(.middle)
                        // Wraps between words in a narrow pane rather than cutting "started 8 min ago".
                        Text(([AgentPanelKitStrings.started(format.duration(snapshot.date.timeIntervalSince(r.since)))] + [r.model.map(ModelName.display)].compactMap { $0 }).joined(separator: " · "))
                            .font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 6)
                    if let tokens = r.tokensToday, tokens > 0 {
                        Text(format.tokens(tokens)).font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(1).fixedSize()
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct LongestList: View {
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    var body: some View {
        DashSection(title: AgentPanelKitStrings.longest, palette: palette) {
            ForEach(snapshot.longest.prefix(3)) { session in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    AgentMark(kind: session.kind, tint: palette.tint(session.kind), size: 11, image: model.markImage?(session.kind)).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.project ?? session.kind.name).font(.system(size: 12.5, weight: .medium)).foregroundStyle(palette.ink).lineLimit(1).truncationMode(.middle)
                        Text(AgentPanelKitStrings.over(format.duration(session.seconds))).font(.system(size: 11)).monospacedDigit().foregroundStyle(palette.ink3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 6)
                    // The time whole; the project's name gives way (cut in its middle) in a narrow pane.
                    Text(AgentPanelKitStrings.active(format.duration(session.activeSeconds))).font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(1).fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct CostNote: View {
    let snapshot: AgentSnapshot
    let palette: Palette
    let format: Format

    var body: some View {
        let cost = snapshot.costWindow
        if cost.dollars > 0 || cost.unpricedTokens > 0 {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(AgentPanelKitStrings.estimate)
                        .font(.system(size: 10, weight: .semibold)).foregroundStyle(palette.ink2)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(palette.well))
                    if cost.dollars > 0 {
                        Text("≈ " + AgentPanelKitStrings.costWindow(format.dollars(cost.dollars), snapshot.days.count) + " · " + AgentPanelKitStrings.costToday(format.dollars(snapshot.costToday.dollars)))
                            .font(.system(size: 11.5, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(2)
                    } else {
                        // Nothing with a known price (an agent's own tab: the table has Claude's prices only): no "≈ $0.00".
                        Text(AgentPanelKitStrings.unpriced(format.tokens(cost.unpricedTokens)))
                            .font(.system(size: 11.5, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(2)
                    }
                }
                if cost.dollars > 0 {
                    Text(AgentPanelKitStrings.priceList(format.day(cost.tableDate)) + (cost.unpricedTokens > 0 ? " · " + AgentPanelKitStrings.unpriced(format.tokens(cost.unpricedTokens)) : ""))
                        .font(.system(size: 10.5)).foregroundStyle(palette.ink3).fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}
