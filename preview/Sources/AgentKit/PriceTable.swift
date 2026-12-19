import Foundation

/// List prices per million tokens, to put a rough number on what was used. An estimate: subscriptions are billed
/// differently, and prices change. Only models with a known price are counted; the rest is reported as unpriced.
public struct PriceTable: Sendable {
    public struct Price: Sendable, Equatable {
        public var input: Double, output: Double, cacheWrite5m: Double, cacheWrite1h: Double, cacheRead: Double

        /// Cache writes at 1.25 × input (five minutes) and 2 × input (one hour), the published rule.
        init(_ input: Double, _ output: Double, read: Double) {
            self.input = input
            self.output = output
            cacheWrite5m = input * 1.25
            cacheWrite1h = input * 2
            cacheRead = read
        }
    }

    /// When the prices below were taken from the provider's price list.
    public let date: String
    /// Longest prefix wins.
    let prices: [(prefix: String, price: Price)]

    public static let standard = PriceTable(date: "2026-11-03", prices: [
        ("claude-fable-5-2", Price(8, 40, read: 0.20)),
        ("claude-mythos-5-2", Price(8, 40, read: 0.20)),
        ("claude-fable-5-1", Price(10, 50, read: 0.25)),
        ("claude-mythos-5-1", Price(10, 50, read: 0.25)),
        ("claude-fable-5", Price(10, 50, read: 1)),
        ("claude-mythos-5", Price(10, 50, read: 1)),
        ("claude-opus-5-5", Price(4, 20, read: 0.20)),
        ("claude-opus-5", Price(5, 25, read: 0.50)),
        ("claude-opus-4-8", Price(5, 25, read: 0.50)),
        ("claude-opus-4-7", Price(5, 25, read: 0.50)),
        ("claude-opus-4-6", Price(5, 25, read: 0.50)),
        ("claude-sonnet-5-5", Price(2, 10, read: 0.10)),
        ("claude-sonnet-5", Price(2, 10, read: 0.20)),
        ("claude-sonnet-4-6", Price(3, 15, read: 0.30)),
        ("claude-haiku-5-5", Price(0.10, 0.50, read: 0.01)),
        ("claude-haiku-4-5", Price(1, 5, read: 0.10)),
    ])

    init(date: String, prices: [(String, Price)]) {
        self.date = date
        self.prices = prices.map { (prefix: $0.0, price: $0.1) }.sorted { $0.prefix.count > $1.prefix.count }
    }

    /// Provider prefixes ("anthropic/", "us.anthropic.") and dated suffixes do not change the price.
    public func price(for model: String) -> Price? {
        var id = model.lowercased()
        if let slash = id.lastIndex(of: "/") { id = String(id[id.index(after: slash)...]) }
        if let range = id.range(of: "claude-") { id = String(id[range.lowerBound...]) }
        return prices.first { id == $0.prefix || id.hasPrefix($0.prefix + "-") || id.hasPrefix($0.prefix + "@") || id.hasPrefix($0.prefix + "[") }?.price
    }

    /// Dollars, nil when the model has no price here.
    public func cost(_ tokens: TokenCounts, model: String) -> Double? {
        guard let p = price(for: model) else { return nil }
        let oneHour = min(tokens.cacheWrite1h, tokens.cacheWrite)
        let sum = Double(tokens.input) * p.input + Double(tokens.output) * p.output + Double(tokens.cacheRead) * p.cacheRead
            + Double(tokens.cacheWrite - oneHour) * p.cacheWrite5m + Double(oneHour) * p.cacheWrite1h
        return sum / 1_000_000
    }
}
