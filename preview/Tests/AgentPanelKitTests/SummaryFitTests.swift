import AgentKit
@testable import AgentPanelKit
import AppKit
import Foundation
import SwiftUI
import Testing

/// The checker's must-fix (feat/v2-agent-tabs): in Turkish at the pane's narrow widths the totals table broke
/// "Önbell|ek" and "Oturu|m", the Today | 14 days switch read "Bu… | 14…" and an agent's amount "1,32…". Since
/// feat/v2-agentranges the table has three columns (Today | 30 days | All time) and the switch three choices. The summary's
/// decisions (`SummaryLayout`) are made from NSFont measurements; these tests check them against SwiftUI's own measure of
/// the same words (a `Text` in an `NSHostingView`), in every shipped language, with large figures, from the narrowest
/// pane the split allows to a wide one.
@MainActor
@Suite struct SummaryFitTests {
    static let widths: [CGFloat] = [180, 190, 209, 260, 300, 372, 440]

    nonisolated static var languages: [String] {
        AgentPanelKitStrings.bundle.localizations.filter { $0 != "Base" }.sorted()
    }

    /// The summary's words and figures in one language, read from its compiled catalog.
    struct Words {
        var totals: [SummaryLayout.Row]
        var headings: SummaryLayout.Headings
        var title: String
        var choices: [String]
        var rows: [SummaryLayout.AgentWords]
        var link: String
    }

    static func words(_ code: String) throws -> Words {
        let bundle = try #require(AgentPanelKitStrings.bundle.path(forResource: code, ofType: "lproj").flatMap(Bundle.init(path:)), "\(code)")
        let locale = Locale(identifier: code)
        let format = Format(locale: locale)
        func t(_ key: String) -> String { bundle.localizedString(forKey: key, value: nil, table: nil) }
        func f(_ key: String, _ args: CVarArg...) -> String { String(format: t(key), locale: locale, arguments: args) }
        let days = f("%lld days", AgentSnapshot.windowDays)
        func n(_ x: Int) -> String { x.formatted(.number.locale(locale)) }
        // Large figures: a heavy month, and years of it for all time.
        let totals = [
            SummaryLayout.Row(label: t("Tokens"), today: format.tokens(1_320_000_000), window: format.tokens(34_500_000_000), allTime: format.tokens(412_000_000_000), strong: true),
            SummaryLayout.Row(label: t("Input"), today: format.tokens(12_345_678), window: format.tokens(360_400_000), allTime: format.tokens(4_870_000_000)),
            SummaryLayout.Row(label: t("Output"), today: format.tokens(4_560_000), window: format.tokens(158_700_000), allTime: format.tokens(1_980_000_000)),
            SummaryLayout.Row(label: t("Cache reads"), today: format.tokens(1_290_000_000), window: format.tokens(33_100_000_000), allTime: format.tokens(398_000_000_000)),
            SummaryLayout.Row(label: t("Cache writes"), today: format.tokens(23_400_000), window: format.tokens(811_000_000), allTime: format.tokens(9_870_000_000)),
            SummaryLayout.Row(label: t("Cache hits"), today: format.percent(0.985), window: format.percent(0.986), allTime: format.percent(0.977)),
            SummaryLayout.Row(label: t("Sessions"), today: n(38), window: n(1234), allTime: n(12_345)),
            SummaryLayout.Row(label: t("Active time"), today: format.hours(11.5 * 3600), window: format.hours(361 * 3600), allTime: format.hours(4321 * 3600)),
            SummaryLayout.Row(label: t("Estimate"), today: format.dollars(1234), window: format.dollars(32_345), allTime: format.dollars(456_789)),
        ]
        func stats(sessions: Int, perSession: Int64, hits: Double, dollars: Double) -> String {
            [f("%lld sessions", sessions), f("%@ per session", format.tokens(perSession)), f("%@ cache hits", format.percent(hits)), "≈ " + format.dollars(dollars)]
                .joined(separator: " · ")
        }
        let rows = [
            SummaryLayout.AgentWords(name: "Claude Code", running: true, amount: format.tokens(14_500_000_000), percent: format.percent(0.876),
                                     stats: stats(sessions: 412, perSession: 35_200_000, hits: 0.986, dollars: 12_345)),
            SummaryLayout.AgentWords(name: "Codex", running: true, amount: format.tokens(1_480_000_000), percent: format.percent(0.089),
                                     stats: stats(sessions: 96, perSession: 15_400_000, hits: 0.825, dollars: 0.01)),
            SummaryLayout.AgentWords(name: "OpenCode", running: false, amount: format.tokens(298_000_000), percent: format.percent(0.018),
                                     stats: stats(sessions: 4, perSession: 74_500_000, hits: 0.9, dollars: 88.5)),
            SummaryLayout.AgentWords(name: "Gemini CLI", running: true, amount: format.tokens(278_000_000), percent: format.percent(0.017),
                                     stats: stats(sessions: 3, perSession: 92_700_000, hits: 0.645, dollars: 0.01)),
            SummaryLayout.AgentWords(name: "Cursor", running: false, amount: nil, percent: nil,
                                     stats: [f("%lld sessions", 5), f("%@ active", format.hours(6.5 * 3600))].joined(separator: " · ")),
        ]
        return Words(totals: totals, headings: SummaryLayout.Headings(today: t("Today"), window: days, allTime: t("All time")), title: t("By agent"),
                     choices: [t("Today"), days, t("All time")], rows: rows, link: t("Details") + " ›")
    }

    /// SwiftUI's width of a text on one line.
    static func measured(_ text: String, _ size: CGFloat, _ weight: Font.Weight, digits: Bool = false) -> CGFloat {
        let base = Text(text).font(.system(size: size, weight: weight))
        let view = NSHostingView(rootView: (digits ? base.monospacedDigit() : base).fixedSize())
        return view.fittingSize.width
    }

    static func longestWord(_ text: String, _ size: CGFloat, _ weight: Font.Weight) -> CGFloat {
        text.split(whereSeparator: \.isWhitespace).map { measured(String($0), size, weight) }.max() ?? 0
    }

    @Test func everyLanguageIsChecked() {
        #expect(Self.languages.count >= 20 && Self.languages.contains("tr") && Self.languages.contains("de"))
    }

    /// The table only where every label's longest word fits beside the three figures; else each label over its figures,
    /// which fit side by side; else each label over a line per range (its name, then its figure). Never a word broken
    /// inside, never a figure cut.
    @Test(arguments: SummaryFitTests.languages)
    func theTotalsTableFits(language: String) throws {
        let w = try Self.words(language)
        let L = SummaryLayout.self
        func figure(_ row: SummaryLayout.Row, _ i: Int) -> CGFloat {
            Self.measured(row.figures[i], row.strong ? L.strongFigureSize : L.figureSize, row.strong ? .semibold : .regular, digits: true)
        }
        let columns = w.headings.all.indices.map { i in max(Self.measured(w.headings.all[i], L.headingSize, .semibold), w.totals.map { figure($0, i) }.max() ?? 0) }
        let word = w.totals.map { Self.longestWord($0.label, L.labelSize, $0.strong ? .medium : .regular) }.max() ?? 0
        var shapes: [SummaryLayout.Totals] = []
        for width in Self.widths {
            let shape = L.totals(w.totals, headings: w.headings, width: width)
            shapes.append(shape)
            let inner = width - 2 * L.totalsPadding
            switch shape {
            case .table:
                #expect(word <= inner - columns.reduce(0, +) - 3 * L.totalsSpacing, "\(language) \(width): a label's word is cut beside the figures")
            case .stacked:
                #expect(columns.reduce(0, +) + 2 * L.stackedGap <= inner, "\(language) \(width): the figures do not fit side by side: \(columns) in \(inner)")
                #expect(word <= inner, "\(language) \(width)")
            case .listed:
                #expect(word <= inner, "\(language) \(width)")
                for (i, heading) in w.headings.all.enumerated() {
                    let name = Self.longestWord(heading, L.headingSize, .semibold)
                    for row in w.totals {
                        #expect(name + L.stackedGap + figure(row, i) <= inner, "\(language) \(width): \(heading) \(row.figures[i]) is cut")
                    }
                }
            }
        }
        // Wider panes never go back to a narrower form.
        let order: [SummaryLayout.Totals] = [.listed, .stacked, .table]
        let ranks = shapes.compactMap { order.firstIndex(of: $0) }
        #expect(ranks == ranks.sorted(), "\(language) \(shapes)")
        // The opening width of a pane beside a terminal keeps the table in the shorter languages.
        if ["en", "tr", "ja", "ko"].contains(language) { #expect(shapes[Self.widths.firstIndex(of: 372)!] == .table, "\(language) \(shapes)") }
    }

    /// At the narrowest pane the split gives (`AgentDashboardView.minimumWidth`), in every language: the totals in a form
    /// that holds them, the switch whole (its choices a line each if need be), the agent rows whole.
    @Test(arguments: SummaryFitTests.languages)
    func everythingFitsAtTheNarrowestPane(language: String) throws {
        let w = try Self.words(language)
        let L = SummaryLayout.self
        let width = AgentDashboardView.minimumWidth
        let inner = width - 2 * L.totalsPadding
        switch L.totals(w.totals, headings: w.headings, width: width) {
        case .table, .stacked: break // checked against SwiftUI's measure in `theTotalsTableFits`
        case .listed:
            let widest = w.totals.flatMap { row in row.figures.map { Self.measured($0, row.strong ? L.strongFigureSize : L.figureSize, row.strong ? .semibold : .regular, digits: true) } }.max() ?? 0
            let name = w.headings.all.map { Self.longestWord($0, L.headingSize, .semibold) }.max() ?? 0
            #expect(name + L.stackedGap + widest <= inner, "\(language)")
        }
        let header = L.header(title: w.title, choices: w.choices, width: width)
        let choice = w.choices.map { Self.measured($0, L.rangeSize, .semibold) + 2 * L.rangeChoicePadding }
        switch header {
        case .inline, .below: #expect(2 * L.rangeInset + choice.reduce(0, +) <= width, "\(language)")
        case .column: #expect(2 * L.rangeInset + (choice.max() ?? 0) <= width, "\(language)")
        }
        let plan = L.rows(w.rows, link: w.link, width: width)
        for row in w.rows where plan.amountBelow {
            #expect(Self.measured(row.amount ?? "", L.amountSize, .medium, digits: true) <= width - 2 * L.rowPadding, "\(language) \(row.name)")
        }
    }

    /// "By agent" and the switch on a line where both fit whole; else the switch, whole, under the title; else its three
    /// choices a line each.
    @Test(arguments: SummaryFitTests.languages)
    func theRangeSwitchIsNeverCut(language: String) throws {
        let w = try Self.words(language)
        let L = SummaryLayout.self
        #expect(w.choices.count == 3 && Set(w.choices).count == 3, "\(language) \(w.choices)")
        let choice = w.choices.map { Self.measured($0, L.rangeSize, .semibold) + 2 * L.rangeChoicePadding }
        let toggle = 2 * L.rangeInset + choice.reduce(0, +)
        let title = Self.measured(w.title, 12, .semibold)
        var shapes: [SummaryLayout.Header] = []
        for width in Self.widths {
            let header = L.header(title: w.title, choices: w.choices, width: width)
            shapes.append(header)
            switch header {
            case .inline: #expect(title + L.titleGap + toggle <= width, "\(language) \(width): the switch is cut beside the title")
            case .below: #expect(toggle <= width && title <= width, "\(language) \(width)")
            case .column: #expect(2 * L.rangeInset + (choice.max() ?? 0) <= width && title <= width, "\(language) \(width)")
            }
        }
        let order: [SummaryLayout.Header] = [.column, .below, .inline]
        let ranks = shapes.compactMap { order.firstIndex(of: $0) }
        #expect(ranks == ranks.sorted(), "\(language) \(shapes)")
        // The usual opening width keeps them on one line in English and Turkish.
        if ["en", "tr"].contains(language) { #expect(L.header(title: w.title, choices: w.choices, width: 372) == .inline) }
    }

    /// One plan for every agent row: the name whole, the amount whole (beside the name or under it), the percent only
    /// with room, "Details ›" at the end of the stats line in every row or on its own line in every row.
    @Test(arguments: SummaryFitTests.languages)
    func theAgentRowsFit(language: String) throws {
        let w = try Self.words(language)
        let L = SummaryLayout.self
        let link = Self.measured(w.link, L.statsSize, .medium)
        for width in Self.widths {
            let plan = L.rows(w.rows, link: w.link, width: width)
            let inner = width - 2 * L.rowPadding
            for row in w.rows {
                let name = L.markSize + L.rowSpacing + Self.measured(row.name, L.nameSize, .medium) + (row.running ? L.rowSpacing + L.dot : 0)
                #expect(name <= inner, "\(language) \(width) \(row.name)")
                if let amount = row.amount.map({ Self.measured($0, L.amountSize, .medium, digits: true) }) {
                    let percent = row.percent.map { L.rowSpacing + Self.measured($0, L.percentSize, .regular, digits: true) } ?? 0
                    let figures = amount + (plan.percent ? percent : 0)
                    if plan.amountBelow {
                        #expect(figures <= inner, "\(language) \(width) \(row.name)")
                    } else {
                        #expect(name + 2 * L.rowSpacing + L.spacerMin + figures <= inner, "\(language) \(width) \(row.name): the amount is cut")
                    }
                }
                let stats = Self.measured(row.stats, L.statsSize, .regular, digits: true)
                if plan.linkInline {
                    #expect(stats + 2 * L.statsSpacing + L.spacerMin + link <= inner, "\(language) \(width) \(row.name)")
                } else {
                    #expect(link <= inner && Self.longestWord(row.stats, L.statsSize, .regular) <= inner, "\(language) \(width) \(row.name)")
                }
            }
        }
        // Wide enough, everything on its line.
        #expect(L.rows(w.rows, link: w.link, width: 640) == SummaryLayout.Rows(), "\(language)")
    }

    /// Where the checker saw Turkish cut (187 pt), three figures do not fit side by side: a line per range under each
    /// label (it was `.stacked` with two columns); at the opening width the table stands.
    @Test func turkishAtTheNarrowWidths() throws {
        let w = try Self.words("tr")
        #expect(SummaryLayout.totals(w.totals, headings: w.headings, width: 187) == .listed)
        #expect(SummaryLayout.totals(w.totals, headings: w.headings, width: 260) == .stacked)
        #expect(SummaryLayout.totals(w.totals, headings: w.headings, width: 372) == .table)
        #expect(w.headings.all == ["Bugün", "30 gün", "Tüm zamanlar"])
        let en = try Self.words("en")
        #expect(SummaryLayout.totals(en.totals, headings: en.headings, width: 372) == .table)
        // Every row alike: the link's place is one for all.
        let plan = SummaryLayout.rows(w.rows, link: w.link, width: 209)
        #expect(!plan.linkInline)
    }

    /// The view follows the plan (its rows and headings are those the plan is made of).
    @Test func theTableUsesItsOwnPlan() throws {
        let snapshot = DashboardTabTests.snapshot()
        let palette = Palette(theme: .standard), format = Format(locale: Locale(identifier: "en"))
        let narrow = TotalsTable(snapshot: snapshot, palette: palette, format: format, width: 120)
        let wide = TotalsTable(snapshot: snapshot, palette: palette, format: format, width: 640)
        #expect(narrow.shape == .listed && wide.shape == .table)
        #expect(wide.headings.all == [AgentPanelKitStrings.today, AgentPanelKitStrings.days(30), AgentPanelKitStrings.allTime])
        // Each row's figures are today's, the window's and all time's, in that order.
        let tokens = try #require(wide.rows.first)
        #expect(tokens.figures == [snapshot.today.total, snapshot.window.total, snapshot.allTime.total].map(format.tokens))
        let sessions = try #require(wide.rows.first { $0.label == AgentPanelKitStrings.sessionsRow })
        #expect(sessions.figures == [snapshot.sessionsToday, snapshot.sessionsWindow, snapshot.sessionsTotal].map { $0.formatted(.number.locale(format.locale)) })
        #expect(wide.rows.first?.strong == true && wide.rows.map(\.label).contains(AgentPanelKitStrings.cacheReads))
        // Cursor's tab: sessions and time only.
        let cursor = TotalsTable(snapshot: snapshot, palette: palette, format: format, tokens: false, width: 640)
        #expect(cursor.rows.map(\.label) == [AgentPanelKitStrings.sessionsRow, AgentPanelKitStrings.activeTime])
    }
}
