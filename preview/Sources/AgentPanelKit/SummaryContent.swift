import AgentKit
import AppKit
import Charts
import SwiftUI

/// What the summary compares the agents by, and the totals table's columns, in this order.
enum SummaryRange: Hashable, CaseIterable {
    case today, window, allTime
}

/// An agent's (or every agent's) numbers in a range.
extension AgentSnapshot {
    func tokens(_ range: SummaryRange) -> TokenCounts {
        switch range {
        case .today: today
        case .window: window
        case .allTime: allTime
        }
    }

    func sessions(_ range: SummaryRange) -> Int {
        switch range {
        case .today: sessionsToday
        case .window: sessionsWindow
        case .allTime: sessionsTotal
        }
    }

    func active(_ range: SummaryRange) -> TimeInterval {
        switch range {
        case .today: activeToday
        case .window: activeWindow
        case .allTime: activeAllTime
        }
    }

    func cost(_ range: SummaryRange) -> CostEstimate {
        switch range {
        case .today: costToday
        case .window: costWindow
        case .allTime: costAllTime
        }
    }
}

/// Every agent together: the totals of today, of the chart's days and of all time, the agents side by side (their days
/// stacked, a row each with its share and a link to its own tab), the sessions running now and the estimate. Its numbers
/// are the sum of the agents' own (`AgentSnapshot.tools`).
struct SummaryContent: View {
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    var body: some View {
        TotalsTable(snapshot: snapshot, palette: palette, format: format, width: model.width)
        CompareSection(snapshot: snapshot, model: model, palette: palette, format: format)
        RunningList(snapshot: snapshot, model: model, palette: palette, format: format)
        CostNote(snapshot: snapshot, palette: palette, format: format)
    }
}

/// Today, the chart's days and all time side by side, a row per number. Without token counts (Cursor's tab) only sessions
/// and time. Where a label's longest word would not fit beside the three figures (a narrow pane, a long language), each
/// label stands on its own line with its figures under it; where even the figures would not fit side by side, a line per
/// range under the label (`SummaryLayout.totals`).
struct TotalsTable: View {
    let snapshot: AgentSnapshot
    let palette: Palette
    let format: Format
    var tokens = true
    let width: CGFloat

    typealias Row = SummaryLayout.Row

    /// The rows as they are shown, in the language shown.
    var rows: [Row] {
        let s = snapshot
        func row(_ label: String, strong: Bool = false, _ figure: (SummaryRange) -> String) -> Row {
            Row(label: label, today: figure(.today), window: figure(.window), allTime: figure(.allTime), strong: strong)
        }
        var rows: [Row] = []
        if tokens {
            rows.append(row(AgentPanelKitStrings.tokens, strong: true) { format.tokens(s.tokens($0).total) })
            rows.append(row(AgentPanelKitStrings.input) { format.tokens(s.tokens($0).input) })
            rows.append(row(AgentPanelKitStrings.output) { format.tokens(s.tokens($0).output) })
            rows.append(row(AgentPanelKitStrings.cacheReads) { format.tokens(s.tokens($0).cacheRead) })
            rows.append(row(AgentPanelKitStrings.cacheWrites) { format.tokens(s.tokens($0).cacheWrite) })
            rows.append(row(AgentPanelKitStrings.cacheHit) { s.tokens($0).cacheHitRatio.map(format.percent) ?? "–" })
        }
        rows.append(row(AgentPanelKitStrings.sessionsRow) { s.sessions($0).formatted(.number.locale(format.locale)) })
        rows.append(row(AgentPanelKitStrings.activeTime) { format.hours(s.active($0)) })
        if tokens, s.costAllTime.dollars > 0 {
            rows.append(row(AgentPanelKitStrings.estimate) { cost(s.cost($0)) })
        }
        return rows
    }

    var headings: SummaryLayout.Headings {
        SummaryLayout.Headings(today: AgentPanelKitStrings.today, window: AgentPanelKitStrings.days(snapshot.days.count), allTime: AgentPanelKitStrings.allTime)
    }

    var shape: SummaryLayout.Totals { SummaryLayout.totals(rows, headings: headings, width: width) }

    var body: some View {
        let rows = rows, headings = headings
        Group {
            switch SummaryLayout.totals(rows, headings: headings, width: width) {
            case .table: table(rows, headings)
            case .stacked: stacked(rows, headings)
            case .listed: listed(rows, headings)
            }
        }
        .padding(.horizontal, SummaryLayout.totalsPadding)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(palette.well))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(palette.hairline, lineWidth: palette.theme.increaseContrast ? 1 : 0))
        .accessibilityElement(children: .contain)
    }

    private func table(_ rows: [Row], _ headings: SummaryLayout.Headings) -> some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: SummaryLayout.totalsSpacing, verticalSpacing: 6) {
            GridRow {
                Color.clear.frame(width: 1, height: 1).gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(headings.all.indices, id: \.self) { i in heading(headings.all[i]).gridColumnAlignment(.trailing) }
            }
            .accessibilityHidden(true)
            ForEach(rows, id: \.label) { row in
                GridRow {
                    // Wraps between words when it must; the table stands only where the longest word fits.
                    label(row).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(SummaryRange.allCases.indices, id: \.self) { i in figure(row, i, headings) }
                }
            }
        }
    }

    /// Each label on its line, its three figures under it, each column at its heading's right edge.
    private func stacked(_ rows: [Row], _ headings: SummaryLayout.Headings) -> some View {
        let columns = SummaryLayout.figureColumns(rows, headings: headings)
        return VStack(alignment: .leading, spacing: 7) {
            across(columns) { heading(headings.all[$0]) }.accessibilityHidden(true)
            ForEach(rows, id: \.label) { row in
                VStack(alignment: .leading, spacing: 1) {
                    label(row).fixedSize(horizontal: false, vertical: true)
                    across(columns) { figure(row, $0, headings) }
                }
            }
        }
    }

    /// Three cells across the table, each in its column, the columns spread over the width.
    private func across<Cell: View>(_ columns: [CGFloat], @ViewBuilder _ cell: @escaping (Int) -> Cell) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            ForEach(columns.indices, id: \.self) { i in
                if i > 0 { Spacer(minLength: SummaryLayout.stackedGap) }
                cell(i).frame(minWidth: columns[i], alignment: .trailing)
            }
        }
    }

    /// Each label on its line and under it a line per range: its name at the left, its figure at the right.
    private func listed(_ rows: [Row], _ headings: SummaryLayout.Headings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.label) { row in
                VStack(alignment: .leading, spacing: 1) {
                    label(row).fixedSize(horizontal: false, vertical: true)
                    ForEach(headings.all.indices, id: \.self) { i in
                        HStack(alignment: .firstTextBaseline, spacing: SummaryLayout.stackedGap) {
                            Text(headings.all[i]).font(.system(size: SummaryLayout.headingSize, weight: .medium)).foregroundStyle(palette.ink3)
                                .fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
                            Spacer(minLength: 0)
                            figure(row, i, headings)
                        }
                    }
                }
            }
        }
    }

    /// The row's label says it is an estimate; no "≈" in front (it would cost the narrow pane its room).
    private func cost(_ c: CostEstimate) -> String { c.dollars > 0 ? format.dollars(c.dollars) : "–" }

    private func heading(_ text: String) -> some View {
        Text(text).font(.system(size: SummaryLayout.headingSize, weight: .semibold)).foregroundStyle(palette.ink2).lineLimit(1).fixedSize()
    }

    private func label(_ row: Row) -> some View {
        Text(row.label).font(.system(size: SummaryLayout.labelSize, weight: row.strong ? .medium : .regular)).foregroundStyle(row.strong ? palette.ink : palette.ink2)
            .accessibilityHidden(true)
    }

    /// A figure whole, in the range's column (`index` in `SummaryRange.allCases`); today's and the strong row's in full ink.
    private func figure(_ row: Row, _ index: Int, _ headings: SummaryLayout.Headings) -> some View {
        let text = row.figures[index]
        return Text(text)
            .font(.system(size: row.strong ? SummaryLayout.strongFigureSize : SummaryLayout.figureSize, weight: row.strong ? .semibold : .regular))
            .monospacedDigit().foregroundStyle(index == 0 || row.strong ? palette.ink : palette.ink2).lineLimit(1).fixedSize()
            .accessibilityLabel(row.label + ", " + headings.all[index])
            .accessibilityValue(text)
    }
}

/// The agents side by side: their days stacked in their colours, then a row each, by today, the chart's days or all time.
/// The rows are the agents with a tab; for all time also those whose work is all older (their row opens nothing), so the
/// rows add up to the totals above.
struct CompareSection: View {
    let snapshot: AgentSnapshot
    let model: DashboardModel
    let palette: Palette
    let format: Format

    /// The agents with a row in `range`.
    static func kinds(_ snapshot: AgentSnapshot, range: SummaryRange) -> [AgentKind] {
        guard range == .allTime else { return snapshot.tabs }
        let tabs = snapshot.tabs
        return snapshot.agents.map(\.kind).filter { kind in
            guard let tool = snapshot.tools[kind] else { return false }
            return tabs.contains(kind) || tool.sessionsTotal > 0 || tool.allTime.total > 0
        }
    }

    var body: some View {
        let range = model.range
        let kinds = Self.kinds(snapshot, range: range)
        let tabs = snapshot.tabs
        let total = kinds.compactMap { snapshot.tools[$0].map { $0.tokens(range).total } }.reduce(0, +)
        let rows = kinds.compactMap { kind in snapshot.tools[kind].map { (kind, $0) } }
        let words = rows.map { kind, tool in
            AgentRow.words(kind: kind, tool: tool, range: range, share: share(tool, total, range), format: format)
        }
        let plan = SummaryLayout.rows(words, link: AgentRow.linkText, width: model.width)
        let title = Text(AgentPanelKitStrings.byAgent).font(.system(size: 12, weight: .semibold)).foregroundStyle(palette.ink2)
        let header = SummaryLayout.header(title: AgentPanelKitStrings.byAgent, choices: RangeToggle.choices(days: snapshot.days.count), width: model.width)
        let toggle = RangeToggle(model: model, days: snapshot.days.count, palette: palette, column: header == .column)
        VStack(alignment: .leading, spacing: 10) {
            if header == .inline {
                HStack(alignment: .center) {
                    title
                    Spacer(minLength: SummaryLayout.titleGap)
                    toggle
                }
            } else {
                // Too narrow for both on a line: the switch under the title, whole.
                VStack(alignment: .leading, spacing: 6) {
                    title
                    toggle
                }
            }
            if snapshot.tabs.contains(where: { (snapshot.tools[$0]?.window.total ?? 0) > 0 }) {
                StackedDays(snapshot: snapshot, kinds: snapshot.tabs, palette: palette, format: format, compact: model.isCompact, width: model.width)
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(rows, id: \.0) { kind, tool in
                    AgentRow(kind: kind, tool: tool, range: range, share: share(tool, total, range), plan: plan, opens: tabs.contains(kind),
                             model: model, palette: palette, format: format)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func share(_ tool: AgentSnapshot, _ total: Int64, _ range: SummaryRange) -> Double {
        total > 0 ? Double(tool.tokens(range).total) / Double(total) : 0
    }
}

/// Today, the chart's days or all time: three words in a small capsule. The words are never cut: where the switch does not
/// fit beside the title it goes under it, and where its row would not fit at all its choices stand a line each
/// (`SummaryLayout.header`).
struct RangeToggle: View {
    let model: DashboardModel
    let days: Int
    let palette: Palette
    var column = false

    static func choices(days: Int) -> [String] { [AgentPanelKitStrings.today, AgentPanelKitStrings.days(days), AgentPanelKitStrings.allTime] }

    var body: some View {
        let titles = Self.choices(days: days)
        let choices = ForEach(Array(zip(SummaryRange.allCases, titles)), id: \.0) { range, title in choice(range, title) }
        Group {
            if column {
                VStack(alignment: .leading, spacing: 0) { choices }
                    .padding(SummaryLayout.rangeInset)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.well))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.hairline, lineWidth: palette.theme.increaseContrast ? 1 : 0.5))
            } else {
                HStack(spacing: 0) { choices }
                    .padding(SummaryLayout.rangeInset)
                    .background(Capsule().fill(palette.well))
                    .overlay(Capsule().strokeBorder(palette.hairline, lineWidth: palette.theme.increaseContrast ? 1 : 0.5))
            }
        }
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(AgentPanelKitStrings.range)
    }

    private func choice(_ range: SummaryRange, _ title: String) -> some View {
        let chosen = model.range == range
        return Button {
            model.range = range
        } label: {
            Text(title).font(.system(size: SummaryLayout.rangeSize, weight: chosen ? .semibold : .medium)).lineLimit(1).fixedSize()
                .foregroundStyle(chosen ? palette.ink : palette.ink3)
                .padding(.horizontal, SummaryLayout.rangeChoicePadding).padding(.vertical, 2.5)
                // A line each: every choice as wide as the widest.
                .frame(maxWidth: column ? .infinity : nil, alignment: .leading)
                .background(Capsule().fill(chosen ? palette.lens : .clear))
                .overlay(Capsule().strokeBorder(chosen ? palette.hairline : .clear, lineWidth: 0.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// One agent in the summary: its mark and name, its tokens and share, a bar, and its sessions; the whole row opens its tab.
/// Every row follows one plan (`SummaryLayout.rows`), so the figures and "Details ›" stand in the same place in each.
struct AgentRow: View {
    let kind: AgentKind
    let tool: AgentSnapshot
    let range: SummaryRange
    let share: Double
    let plan: SummaryLayout.Rows
    /// False for an agent without a tab (its work all older than the chart's days, shown for all time): no link.
    var opens = true
    let model: DashboardModel
    let palette: Palette
    let format: Format
    @State private var hovered = false

    static var linkText: String { AgentPanelKitStrings.details + " ›" }

    /// The row's words, for the plan.
    static func words(kind: AgentKind, tool: AgentSnapshot, range: SummaryRange, share: Double, format: Format) -> SummaryLayout.AgentWords {
        let tokens = tool.tokens(range)
        let has = hasTokens(tool)
        return SummaryLayout.AgentWords(name: kind.name, running: !tool.running.isEmpty, amount: has ? format.tokens(tokens.total) : nil,
                                        percent: has ? format.percent(share) : nil, stats: stats(tool: tool, range: range, format: format))
    }

    static func hasTokens(_ tool: AgentSnapshot) -> Bool { tool.agents.first?.hasTokens != false }

    var body: some View {
        let tokens = tool.tokens(range)
        let sessions = tool.sessions(range)
        let hasTokens = Self.hasTokens(tool)
        let tint = palette.tint(kind)
        let stats = Self.stats(tool: tool, range: range, format: format)
        Button {
            model.onChoose?(.tool(kind))
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: SummaryLayout.rowSpacing) {
                    AgentMark(kind: kind, tint: tint, size: SummaryLayout.markSize, image: model.markImage?(kind)).alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1 }
                    Text(kind.name).font(.system(size: SummaryLayout.nameSize, weight: .medium)).foregroundStyle(palette.ink).lineLimit(1).fixedSize()
                    if !tool.running.isEmpty {
                        Circle().fill(palette.live).frame(width: SummaryLayout.dot, height: SummaryLayout.dot).alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                    }
                    Spacer(minLength: SummaryLayout.spacerMin)
                    if hasTokens, !plan.amountBelow { figures(tokens) }
                }
                if hasTokens, plan.amountBelow { figures(tokens) }
                if hasTokens {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.well)
                            Capsule().fill(tint.opacity(palette.theme.increaseContrast ? 1 : 0.85)).frame(width: share > 0 ? max(3, g.size.width * min(1, share)) : 0)
                        }
                    }
                    .frame(height: 4)
                }
                Group {
                    if plan.linkInline {
                        HStack(alignment: .firstTextBaseline, spacing: SummaryLayout.statsSpacing) {
                            Text(stats).fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: SummaryLayout.spacerMin)
                            if opens { link }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(stats).fixedSize(horizontal: false, vertical: true)
                            if opens { link }
                        }
                    }
                }
                .font(.system(size: SummaryLayout.statsSize)).monospacedDigit().foregroundStyle(palette.ink3)
            }
            .padding(.horizontal, SummaryLayout.rowPadding)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(hovered ? palette.well : .clear))
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .allowsHitTesting(opens)
        .onHover { on in
            if model.reduceMotion { hovered = on } else { withAnimation(.easeOut(duration: 0.12)) { hovered = on } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.name)
        .accessibilityValue(spoken(sessions: sessions, tokens: tokens, hasTokens: hasTokens, stats: stats))
        .accessibilityHint(opens ? AgentPanelKitStrings.opensTab(kind.name) : "")
        .accessibilityAddTraits(opens ? .isButton : [])
    }

    /// The amount, and beside it the share's percent when the plan has room for it.
    private func figures(_ tokens: TokenCounts) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: SummaryLayout.rowSpacing) {
            Text(format.tokens(tokens.total)).font(.system(size: SummaryLayout.amountSize, weight: .medium)).monospacedDigit().foregroundStyle(palette.ink2).lineLimit(1).fixedSize()
            if plan.percent {
                Text(format.percent(share)).font(.system(size: SummaryLayout.percentSize)).monospacedDigit().foregroundStyle(palette.ink3).lineLimit(1).fixedSize()
            }
        }
    }

    private var link: some View {
        Text(Self.linkText).font(.system(size: SummaryLayout.statsSize, weight: .medium)).foregroundStyle(palette.accent).lineLimit(1).fixedSize()
    }

    static func stats(tool: AgentSnapshot, range: SummaryRange, format: Format) -> String {
        let tokens = tool.tokens(range)
        let sessions = tool.sessions(range)
        var parts = [AgentPanelKitStrings.sessions(sessions)]
        if hasTokens(tool) {
            if sessions > 0, tokens.total > 0 { parts.append(AgentPanelKitStrings.perSession(format.tokens(tokens.total / Int64(sessions)))) }
            if let ratio = tokens.cacheHitRatio { parts.append(AgentPanelKitStrings.cacheShare(format.percent(ratio))) }
            let cost = tool.cost(range)
            // A no-break space: a narrow row wraps before "≈", never between it and the amount.
            if cost.dollars > 0 { parts.append("≈" + String(Character(Unicode.Scalar(UInt8(0xA0)))) + format.dollars(cost.dollars)) }
        } else {
            parts.append(AgentPanelKitStrings.active(format.hours(tool.active(range))))
        }
        return parts.joined(separator: " · ")
    }

    private func spoken(sessions: Int, tokens: TokenCounts, hasTokens: Bool, stats: String) -> String {
        var parts: [String] = []
        if hasTokens { parts += [AgentPanelKitStrings.tokensAmount(format.tokens(tokens.total)), format.percent(share)] }
        if !tool.running.isEmpty { parts.append(AgentPanelKitStrings.running(tool.running.count)) }
        parts.append(stats)
        if !hasTokens { parts.append(AgentPanelKitStrings.noTokens(kind.name)) }
        return parts.joined(separator: ", ")
    }
}

/// The chart's days with every agent's tokens stacked in its colour; today in full colour, the days before softer.
struct StackedDays: View {
    let snapshot: AgentSnapshot
    let kinds: [AgentKind]
    let palette: Palette
    let format: Format
    let compact: Bool
    let width: CGFloat

    private struct Piece: Identifiable {
        let day: Date, noon: Date, kind: AgentKind, tokens: Int64, isToday: Bool
        var id: String { kind.rawValue + "\(day.timeIntervalSince1970)" }
    }

    var body: some View {
        let days = snapshot.days
        let calendar = Calendar.current
        let last = days.last?.start
        let pieces = days.flatMap { d in
            kinds.compactMap { k -> Piece? in
                let n = d.byAgent[k] ?? 0
                return n > 0 ? Piece(day: d.start, noon: calendar.date(byAdding: .hour, value: 12, to: d.start) ?? d.start, kind: k, tokens: n, isToday: d.start == last) : nil
            }
        }
        let peak = days.map { d in kinds.map { d.byAgent[$0] ?? 0 }.reduce(0, +) }.max() ?? 0
        let axisWidth = DashboardLayout.axisWidth(peaks: [peak], label: format.tokens)
        let axis = DayAxis.plan(days: days.count, plotWidth: width - axisWidth - 6,
                                todayWidth: DashboardLayout.width(AgentPanelKitStrings.today, DashboardLayout.dayFont), trailingRoom: axisWidth)
        let noons = days.map { calendar.date(byAdding: .hour, value: 12, to: $0.start) ?? $0.start }
        let labelled = Set(axis.labelled.compactMap { noons.indices.contains($0) ? noons[$0] : nil })
        let start = days.first?.start ?? snapshot.date
        let end = days.last.flatMap { calendar.date(byAdding: .day, value: 1, to: $0.start) } ?? snapshot.date
        Chart(pieces) { piece in
            BarMark(x: .value(AgentPanelKitStrings.day, piece.day, unit: .day), y: .value(AgentPanelKitStrings.tokens, piece.tokens), width: .ratio(0.62))
                .foregroundStyle(palette.tint(piece.kind).opacity(piece.isToday ? 1 : (palette.theme.increaseContrast ? 0.8 : 0.62)))
        }
        .chartXScale(domain: start ... end)
        .chartLegend(.hidden)
        .chartXAxis {
            AxisMarks(values: noons.filter { labelled.contains($0) }) { value in
                AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                    if let date = value.as(Date.self) {
                        let isToday = date == noons.last
                        Text(isToday && axis.todayAsWord ? AgentPanelKitStrings.today : date.formatted(.dateTime.day().locale(format.locale)))
                            .font(.system(size: 10, weight: isToday ? .semibold : .regular))
                            .foregroundStyle(isToday ? palette.ink : palette.ink3)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(palette.hairline)
                AxisValueLabel {
                    if let n = value.as(Double.self), n > 0 {
                        Text(format.tokens(Int64(n))).font(.system(size: 10)).foregroundStyle(palette.ink3).lineLimit(1)
                            .frame(width: axisWidth, alignment: .leading)
                    } else {
                        Color.clear.frame(width: axisWidth, height: 1)
                    }
                }
            }
        }
        .frame(height: (compact ? 70 : 84) + 16)
        .accessibilityLabel(AgentPanelKitStrings.lastDays(days.count))
    }
}
