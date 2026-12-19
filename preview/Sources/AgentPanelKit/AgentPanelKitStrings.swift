import Foundation

/// Every word the dashboard shows. English source, translations in Resources/Localizable.xcstrings.
public enum AgentPanelKitStrings {
    /// Where the words are; for the tests.
    static var bundle: Bundle { .module }

    public static var title: String { String(localized: "Agents", bundle: .module, comment: "Title of the agents dashboard pane, and of its button and menu item") }
    public static var menuItem: String { String(localized: "Show Agents", bundle: .module, comment: "Menu bar item that opens the agents dashboard") }
    public static var accessibilityLabel: String { String(localized: "Agents dashboard", bundle: .module, comment: "VoiceOver name of the dashboard pane") }

    static var tokensToday: String { String(localized: "Tokens today", bundle: .module, comment: "Big number: tokens used today, by all agents or by the agent of the tab") }
    static var cacheHit: String { String(localized: "Cache hits", bundle: .module, comment: "Big number: share of input tokens read from the prompt cache") }
    static var sessionsNow: String { String(localized: "Running now", bundle: .module, comment: "Big number: agent sessions whose process runs right now") }
    static var runningSessions: String { String(localized: "Running sessions", bundle: .module, comment: "Section: the list of agent sessions whose process runs right now") }
    static var models: String { String(localized: "Models", bundle: .module, comment: "Section: tokens per model") }
    static var projects: String { String(localized: "Projects", bundle: .module, comment: "Section: tokens per project folder") }
    static var longest: String { String(localized: "Longest sessions", bundle: .module, comment: "Section: sessions with the most active hours") }
    static var fresh: String { String(localized: "New", bundle: .module, comment: "Title of the small chart under the main one: input and output tokens that did not come from the cache") }
    static var today: String { String(localized: "Today", bundle: .module, comment: "Day label under today's bar in the chart; also a column of the summary's totals table and a choice of its range") }
    static var nothingRunning: String { String(localized: "Nothing running", bundle: .module, comment: "Running-now section when no agent process runs") }
    static var empty: String { String(localized: "No agent sessions yet", bundle: .module, comment: "Shown when no agent files were found on this Mac") }
    static var estimate: String { String(localized: "Estimate", bundle: .module, comment: "Label in front of the estimated cost") }
    static var day: String { String(localized: "Day", bundle: .module, comment: "Chart axis: day") }
    static var tokens: String { String(localized: "Tokens", bundle: .module, comment: "Chart axis: number of tokens; also the first row of the summary's totals table") }

    // The tabs (feat/v2-agent-tabs).
    public static var summary: String { String(localized: "Summary", bundle: .module, comment: "First tab of the agents dashboard: every agent together, merged; the other tabs are the agents' own (Claude Code, Codex …)") }
    static var input: String { String(localized: "Input", bundle: .module, comment: "Row of the summary's totals table: fresh input tokens, without the cache") }
    static var output: String { String(localized: "Output", bundle: .module, comment: "Row of the summary's totals table: output tokens") }
    static var cacheReads: String { String(localized: "Cache reads", bundle: .module, comment: "Row of the summary's totals table: tokens read from the prompt cache") }
    static var cacheWrites: String { String(localized: "Cache writes", bundle: .module, comment: "Row of the summary's totals table: tokens written to the prompt cache") }
    static var sessionsRow: String { String(localized: "Sessions", bundle: .module, comment: "Row of the summary's totals table: number of agent sessions") }
    static var activeTime: String { String(localized: "Active time", bundle: .module, comment: "Row of the summary's totals table: hours in which the agents' models answered, summed over sessions") }
    static var byAgent: String { String(localized: "By agent", bundle: .module, comment: "Section of the summary tab: the agents side by side, each with its share of the tokens") }
    static var details: String { String(localized: "Details", bundle: .module, comment: "Link at the end of an agent's row in the summary; opens that agent's own tab. Keep it short") }
    static var range: String { String(localized: "Range", bundle: .module, comment: "VoiceOver name of the three-choice control in the summary: today, the chart's days, or all time") }
    static var allTime: String { String(localized: "All time", bundle: .module, comment: "Column of the summary's totals table and a choice of its range: every session ever recorded, beside Today and the last 30 days. Keep it short") }

    static func days(_ n: Int) -> String {
        String(localized: "\(n) days", bundle: .module, comment: "Column of the summary's totals table and a choice of its range: the chart's days, with their number")
    }

    static func perSession(_ amount: String) -> String {
        String(localized: "\(amount) per session", bundle: .module, comment: "An agent's row in the summary: tokens per session, already formatted")
    }

    static func cacheShare(_ percent: String) -> String {
        String(localized: "\(percent) cache hits", bundle: .module, comment: "An agent's row in the summary: share of its input read from the prompt cache, already formatted")
    }

    static func opensTab(_ agent: String) -> String {
        String(localized: "Opens the \(agent) tab", bundle: .module, comment: "VoiceOver hint of an agent's row in the summary; the agent's name")
    }

    static func lastDays(_ n: Int) -> String {
        String(localized: "Last \(n) days", bundle: .module, comment: "Chart title; the number of days shown")
    }

    static func reading(_ done: Int, _ total: Int) -> String {
        String(localized: "Reading \(done) of \(total) files", bundle: .module, comment: "Progress of the first scan of the agents' files")
    }

    static func inOut(_ input: String, _ output: String) -> String {
        String(localized: "\(input) in · \(output) out", bundle: .module, comment: "Under tokens today: fresh input and output tokens, already formatted")
    }

    static func written(_ amount: String) -> String {
        String(localized: "\(amount) written to cache", bundle: .module, comment: "Under the cache share: tokens written to the cache today, already formatted")
    }

    static func sessionsToday(_ n: Int) -> String {
        String(localized: "\(n) sessions today", bundle: .module, comment: "Under running sessions: sessions with activity today")
    }

    static func sessions(_ n: Int) -> String {
        String(localized: "\(n) sessions", bundle: .module, comment: "Count of sessions of an agent or a project")
    }

    static func running(_ n: Int) -> String {
        String(localized: "\(n) running", bundle: .module, comment: "On an agent chip: processes running now")
    }

    static func started(_ duration: String) -> String {
        String(localized: "started \(duration) ago", bundle: .module, comment: "A running session; the time since it started, already formatted")
    }

    static func active(_ duration: String) -> String {
        String(localized: "\(duration) active", bundle: .module, comment: "A long session: hours in which the model answered, already formatted")
    }

    static func over(_ duration: String) -> String {
        String(localized: "over \(duration)", bundle: .module, comment: "A long session: the whole span from first to last answer, already formatted")
    }

    static func costWindow(_ amount: String, _ days: Int) -> String {
        String(localized: "\(amount) in \(days) days", bundle: .module, comment: "Estimated cost of the chart's days at API list prices, amount already formatted")
    }

    static func costToday(_ amount: String) -> String {
        String(localized: "\(amount) today", bundle: .module, comment: "Estimated cost of today at API list prices, amount already formatted")
    }

    static func priceList(_ date: String) -> String {
        String(localized: "API list prices of \(date)", bundle: .module, comment: "Where the estimate comes from; a date")
    }

    static func unpriced(_ amount: String) -> String {
        String(localized: "\(amount) tokens without a known price", bundle: .module, comment: "Tokens of models the price table does not know, already formatted")
    }

    static func total(_ amount: String) -> String {
        String(localized: "\(amount) total", bundle: .module, comment: "Under the chart: all tokens of the days shown, already formatted")
    }

    static func noTokens(_ agent: String) -> String {
        String(localized: "\(agent) keeps no token counts on disk", bundle: .module, comment: "Under the agent chips, for an agent whose files have no token numbers (Cursor); the agent's name")
    }

    static func tokensAmount(_ amount: String) -> String {
        String(localized: "\(amount) tokens", bundle: .module, comment: "A formatted amount of tokens, for VoiceOver")
    }
}
