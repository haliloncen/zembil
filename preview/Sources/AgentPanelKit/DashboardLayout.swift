import AppKit

/// Sizes the dashboard decides from its words, so that no label is cut in any language.
enum DashboardLayout {
    /// The tiles' labels: 11 pt medium.
    static var labelFont: NSFont { .systemFont(ofSize: 11, weight: .medium) }
    /// Day labels under the chart: 10 pt semibold for today.
    static var dayFont: NSFont { .systemFont(ofSize: 10, weight: .semibold) }
    /// Least room for the token labels at the right of the charts ("200M"); `axisWidth(peaks:label:)` widens it for
    /// longer words ("200 Mio.", "200 млн"). Both charts keep the same, so their bars line up.
    static let axisWidth: CGFloat = 38
    /// The token labels' font.
    static var axisFont: NSFont { .systemFont(ofSize: 10) }

    /// Room for the token labels: the widest label the charts can show (the scale's top, rounded up as the chart rounds
    /// it, and the ticks below it) on one line, never less than `axisWidth`.
    static func axisWidth(peaks: [Int64], label: (Int64) -> String) -> CGFloat {
        let widest = peaks.flatMap { peak -> [Int64] in
            let top = niceCeiling(peak)
            return [top, top / 2, top * 4 / 5]
        }.map { width(label($0), axisFont) }.max() ?? 0
        return max(axisWidth, widest + 2)
    }

    /// The smallest of 1, 2, 5 × 10ⁿ at or above `n`, as the charts' scales end.
    static func niceCeiling(_ n: Int64) -> Int64 {
        guard n > 1 else { return max(n, 0) }
        var unit: Int64 = 1
        while unit <= n / 10 { unit *= 10 }
        return [1, 2, 5, 10].map { $0 * unit }.first { $0 >= n } ?? 10 * unit
    }
    /// A tile's inner margins (12 pt each side) and the gap between two tiles.
    static let tilePadding: CGFloat = 24, tileGap: CGFloat = 8
    /// Below this the three tiles stand in a column whatever the words are; long words in a language raise it.
    static let compactFloor: CGFloat = 330

    /// The live dot in front of a label, with its gap.
    static let dotWidth: CGFloat = 11

    static func width(_ text: String, _ font: NSFont) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }

    /// True when a label needs a second line in a row of three tiles; then every tile keeps room for two, so the
    /// numbers stay on one line across.
    static func labelsWrap(_ labels: [String], width: CGFloat, font: NSFont = labelFont) -> Bool {
        let inner = tileInner(width: width)
        return labels.contains { self.width($0, font) + dotWidth > inner }
    }

    /// Width below which the tiles stand in a column: three side by side must hold every label in at most two lines
    /// without breaking a word.
    static func compactBelow(labels: [String], font: NSFont = labelFont) -> CGFloat {
        let need = labels.map { label in
            let longestWord = label.split(whereSeparator: \.isWhitespace).map { width(String($0), font) }.max() ?? 0
            // Two lines rarely split evenly; 0.62 of the whole leaves room for that. The live dot comes first.
            return dotWidth + max(longestWord, ceil(width(label, font) * 0.62))
        }.max() ?? 0
        return max(compactFloor, 3 * (need + tilePadding) + 2 * tileGap)
    }

    /// Inner width of one of three tiles in a row.
    static func tileInner(width: CGFloat) -> CGFloat { (width - 2 * tileGap) / 3 - tilePadding }

    /// The widest word of a text, for text that may wrap between words but never inside one.
    static func longestWord(_ text: String, _ font: NSFont) -> CGFloat {
        text.split(whereSeparator: \.isWhitespace).map { width(String($0), font) }.max() ?? 0
    }

    /// What the measured decisions keep free for SwiftUI's own rounding of text widths.
    static let slack: CGFloat = 3
}

// MARK: - The summary

/// The summary's own decisions, made from its words and figures in the language shown, so that no word and no number is
/// cut at any width the pane can have (the split lets it go down to about 180 pt).
enum SummaryLayout {
    // The totals table: a label column beside the figures of today, the chart's days and all time.

    /// One row of the totals table.
    struct Row: Equatable {
        var label: String
        var today: String
        var window: String
        var allTime: String
        var strong = false

        /// The figures in the ranges' order (`SummaryRange.allCases`).
        var figures: [String] { [today, window, allTime] }
    }

    /// The ranges' names over the figures, in their order.
    struct Headings: Equatable {
        var today: String
        var window: String
        var allTime: String

        var all: [String] { [today, window, allTime] }
    }

    /// `table`: a label beside its three figures, the label wrapping between words when it must; `stacked`: each label on
    /// its own line with its three figures under it, when the longest word of a label would not fit beside the figures;
    /// `listed`: each label on its own line and under it a line per range (its name, its figure), when even the three
    /// figures do not fit side by side (the narrowest panes, long languages).
    enum Totals: Equatable { case table, stacked, listed }

    static let totalsPadding: CGFloat = 12, totalsSpacing: CGFloat = 12
    /// Least room between two figures when they stand under their label.
    static let stackedGap: CGFloat = 8
    static let labelSize: CGFloat = 11.5, headingSize: CGFloat = 11, figureSize: CGFloat = 11.5, strongFigureSize: CGFloat = 13
    /// Labels are measured in the heavier of their two weights.
    static var labelFont: NSFont { .systemFont(ofSize: labelSize, weight: .medium) }
    static var headingFont: NSFont { .systemFont(ofSize: headingSize, weight: .semibold) }
    static func figureFont(strong: Bool) -> NSFont {
        .monospacedDigitSystemFont(ofSize: strong ? strongFigureSize : figureSize, weight: strong ? .semibold : .regular)
    }

    /// The three figure columns: each as wide as its widest figure or its heading.
    static func figureColumns(_ rows: [Row], headings: Headings) -> [CGFloat] {
        headings.all.indices.map { i in
            max(DashboardLayout.width(headings.all[i], headingFont), rows.map { DashboardLayout.width($0.figures[i], figureFont(strong: $0.strong)) }.max() ?? 0)
        }
    }

    /// Room left for the labels beside the figures in a table `width` wide.
    static func labelRoom(_ rows: [Row], headings: Headings, width: CGFloat) -> CGFloat {
        let columns = figureColumns(rows, headings: headings)
        return width - 2 * totalsPadding - columns.reduce(0, +) - CGFloat(columns.count) * totalsSpacing
    }

    static func totals(_ rows: [Row], headings: Headings, width: CGFloat) -> Totals {
        let word = rows.map { DashboardLayout.longestWord($0.label, labelFont) }.max() ?? 0
        if word + DashboardLayout.slack <= labelRoom(rows, headings: headings, width: width) { return .table }
        let columns = figureColumns(rows, headings: headings)
        let across = columns.reduce(0, +) + CGFloat(columns.count - 1) * stackedGap
        return across + DashboardLayout.slack <= width - 2 * totalsPadding ? .stacked : .listed
    }

    // The compare section's header: "By agent" and the Today | 30 days | All time switch.

    static var titleFont: NSFont { .systemFont(ofSize: 12, weight: .semibold) }
    static let rangeSize: CGFloat = 10.5
    /// The chosen choice is semibold; every choice is measured so.
    static var rangeFont: NSFont { .systemFont(ofSize: rangeSize, weight: .semibold) }
    static let rangeChoicePadding: CGFloat = 8, rangeInset: CGFloat = 2, titleGap: CGFloat = 8

    /// The switch's width with its words whole, its choices in a row.
    static func rangeWidth(_ choices: [String]) -> CGFloat {
        2 * rangeInset + choices.map { DashboardLayout.width($0, rangeFont) + 2 * rangeChoicePadding }.reduce(0, +)
    }

    /// `inline`: the switch beside the title; `below`: under it, its choices in a row; `column`: under it, a choice a line
    /// (the row would not fit whole: the narrowest panes in long languages).
    enum Header: Equatable { case inline, below, column }

    static func header(title: String, choices: [String], width: CGFloat) -> Header {
        let range = rangeWidth(choices)
        if DashboardLayout.width(title, titleFont) + titleGap + range + DashboardLayout.slack <= width { return .inline }
        return range + DashboardLayout.slack <= width ? .below : .column
    }

    // An agent's row: mark, name (and the live dot), its tokens and share; a bar; its stats and "Details ›".

    struct AgentWords: Equatable {
        var name: String
        var running: Bool
        /// nil for an agent without token counts (Cursor).
        var amount: String?
        var percent: String?
        var stats: String
    }

    /// One plan for every row, so that the rows look alike: whether the share's percent stands beside the amount, whether
    /// the amount fits on the name's line or goes under it, and whether "Details ›" ends the stats line or has its own.
    struct Rows: Equatable {
        var percent = true
        var amountBelow = false
        var linkInline = true
    }

    static let rowPadding: CGFloat = 8, rowSpacing: CGFloat = 7, markSize: CGFloat = 12, dot: CGFloat = 6, spacerMin: CGFloat = 6
    static let nameSize: CGFloat = 12.5, amountSize: CGFloat = 12, percentSize: CGFloat = 11, statsSize: CGFloat = 11
    static var nameFont: NSFont { .systemFont(ofSize: nameSize, weight: .medium) }
    static var amountFont: NSFont { .monospacedDigitSystemFont(ofSize: amountSize, weight: .medium) }
    static var percentFont: NSFont { .monospacedDigitSystemFont(ofSize: percentSize, weight: .regular) }
    static var statsFont: NSFont { .monospacedDigitSystemFont(ofSize: statsSize, weight: .regular) }
    static var linkFont: NSFont { .systemFont(ofSize: statsSize, weight: .medium) }
    static let statsSpacing: CGFloat = 6

    /// The name's line without the figures: mark, name, the dot, the least room before the figures.
    static func nameLine(_ row: AgentWords) -> CGFloat {
        markSize + rowSpacing + DashboardLayout.width(row.name, nameFont) + (row.running ? rowSpacing + dot : 0) + 2 * rowSpacing + spacerMin
    }

    static func figures(_ row: AgentWords, percent: Bool) -> CGFloat {
        guard let amount = row.amount else { return 0 }
        let a = DashboardLayout.width(amount, amountFont)
        guard percent, let p = row.percent else { return a }
        return a + rowSpacing + DashboardLayout.width(p, percentFont)
    }

    static func rows(_ rows: [AgentWords], link: String, width: CGFloat) -> Rows {
        let inner = width - 2 * rowPadding - DashboardLayout.slack
        var plan = Rows()
        plan.percent = rows.allSatisfy { $0.amount == nil || nameLine($0) + figures($0, percent: true) <= inner }
        plan.amountBelow = !plan.percent && !rows.allSatisfy { $0.amount == nil || nameLine($0) + figures($0, percent: false) <= inner }
        // Under the name there is room for the percent again.
        if plan.amountBelow { plan.percent = true }
        let linkWidth = DashboardLayout.width(link, linkFont)
        plan.linkInline = rows.allSatisfy { DashboardLayout.width($0.stats, statsFont) + 2 * statsSpacing + spacerMin + linkWidth <= inner }
        return plan
    }
}

/// Which days of the chart get a label. Today always does, as a word when the word fits; the others are spaced so
/// that no two labels touch.
struct DayAxis: Equatable {
    var labelled: [Int]
    var todayAsWord: Bool

    static func plan(days: Int, plotWidth: CGFloat, todayWidth: CGFloat, numberWidth: CGFloat = 13, gap: CGFloat = 7,
                     trailingRoom: CGFloat = DashboardLayout.axisWidth) -> DayAxis {
        guard days > 0 else { return DayAxis(labelled: [], todayAsWord: false) }
        let slot = max(1, plotWidth / CGFloat(days))
        // The word is centred under the last bar; past the plot it may use the empty room of the axis labels.
        let word = todayWidth / 2 <= slot / 2 + trailingRoom - 2
        let lastHalf = word ? todayWidth / 2 : numberWidth / 2
        let step = max(2, Int(ceil(max(numberWidth + gap, lastHalf + numberWidth / 2 + gap) / slot)))
        let labelled = Array(stride(from: days - 1, through: 0, by: -step).reversed())
        return DayAxis(labelled: labelled, todayAsWord: word)
    }
}
