// How many tests passed and failed, from the summary line test runners print last. Read once, when a test run ends,
// from the bottom of the screen; only the numbers leave this file, never the text around them.

public struct TestCounts: Equatable, Sendable {
    public var passed: Int?
    public var failed: Int?
    public var skipped: Int?

    public init(passed: Int? = nil, failed: Int? = nil, skipped: Int? = nil) {
        self.passed = passed
        self.failed = failed
        self.skipped = skipped
    }

    public var isEmpty: Bool { passed == nil && failed == nil }

    /// Reads the summary from the last lines of a run's output (the screen's text, oldest line first).
    /// - Parameter commandLine: the run's own line; only what the screen shows below its last echo is read, so the
    ///   summary of an earlier run never counts. When the echo has scrolled away, all of the screen is this run's.
    public static func read(_ screen: String, after commandLine: String? = nil) -> TestCounts? {
        let rows = output(of: commandLine, in: screen.split(separator: "\n", omittingEmptySubsequences: false))
        let lines = rows.filter { !$0.isEmpty }.suffix(60).map(\.trimmingWhitespace).filter { !$0.isEmpty && $0.count < 400 }
        var cargo = TestCounts(), cargoSeen = false
        // From the bottom: the last summary is the one that counts, except cargo, which prints one per crate.
        for i in lines.indices.reversed() {
            let line = lines[i]
            if line.hasPrefix("test result: ") {
                cargo.add(counts(in: line, ["passed": \.passed, "failed": \.failed, "ignored": \.skipped], separators: [";", "."]))
                cargoSeen = true
                continue
            }
            if cargoSeen { continue }
            if let found = summary(line) { return found }
            // bun and mocha put passed and failed on lines of their own: " 214 pass", " 3 fail" / "214 passing (2s)", "3 failing".
            if let first = alone(line) {
                var out = first
                for j in max(0, i - 3) ... min(lines.count - 1, i + 3) where j != i {
                    if let other = alone(lines[j]) { out.add(other) }
                }
                return out
            }
        }
        return cargoSeen ? cargo : nil
    }

    /// The rows below the last place the command was echoed at its prompt. A long line wraps over a few rows, and the
    /// screen may cut a wrap at a space, so rows are compared without their spaces. No echo: every row.
    static func output(of commandLine: String?, in rows: [Substring]) -> ArraySlice<Substring> {
        let key = commandLine.map(squashed) ?? ""
        guard key.count >= 2 else { return rows[...] }
        let squashedRows = rows.map(squashed)
        for end in rows.indices.reversed() {
            var above = ""
            // The echo ends in row `end` when the rows up to it hold it and the rows above it alone do not.
            for start in stride(from: end, through: max(0, end - 8), by: -1) {
                if start < end { above = squashedRows[start] + above }
                guard above.count < key.count + 512 else { break }
                if (above + squashedRows[end]).contains(key) {
                    if !above.contains(key) { return rows[(end + 1)...] }
                    break
                }
            }
        }
        return rows[...]
    }

    private static func squashed(_ text: some StringProtocol) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.filter { !$0.properties.isWhitespace }))
    }

    private static func alone(_ line: Substring) -> TestCounts? {
        if let n = leading(line, "pass") ?? leading(line, "passing") { return TestCounts(passed: n) }
        if let n = leading(line, "fail") ?? leading(line, "failing") { return TestCounts(failed: n) }
        return nil
    }

    private mutating func add(_ other: TestCounts) {
        func sum(_ a: Int?, _ b: Int?) -> Int? { a == nil && b == nil ? nil : (a ?? 0) + (b ?? 0) }
        passed = sum(passed, other.passed)
        failed = sum(failed, other.failed)
        skipped = sum(skipped, other.skipped)
    }

    /// One summary line of a runner we know.
    static func summary(_ line: Substring) -> TestCounts? {
        // jest: "Tests:       3 failed, 1 skipped, 211 passed, 215 total"
        if line.hasPrefix("Tests:") {
            return counts(in: line.dropFirst(6), ["passed": \.passed, "failed": \.failed, "skipped": \.skipped, "todo": \.skipped], separators: [","]).nonEmpty
        }
        // vitest: "Tests  3 failed | 211 passed (214)"
        if line.hasPrefix("Tests "), line.contains("passed") || line.contains("failed") {
            return counts(in: line.dropFirst(6), ["passed": \.passed, "failed": \.failed, "skipped": \.skipped, "todo": \.skipped], separators: ["|", "("]).nonEmpty
        }
        // pytest: "===== 2 failed, 212 passed, 3 skipped in 3.10s =====", or without the rules with -q.
        if line.contains(" in "), line.contains("passed") || line.contains("failed") || line.contains("error"),
           line.hasPrefix("=") || line.first?.isNumber == true {
            let body = line.drop { $0 == "=" || $0 == " " }
            let upTo = body.range(of: " in ").map { body[..<$0.lowerBound] } ?? body
            let found = counts(in: upTo, ["passed": \.passed, "failed": \.failed, "skipped": \.skipped, "error": \.failed, "errors": \.failed,
                                          "xfailed": \.skipped, "deselected": \.skipped], separators: [","])
            if !found.isEmpty { return found }
        }
        // deno: "ok | 214 passed | 0 failed (1s)", "FAILED | 211 passed | 3 failed (1s)"
        if line.hasPrefix("ok | ") || line.hasPrefix("FAILED | ") {
            return counts(in: line, ["passed": \.passed, "failed": \.failed, "ignored": \.skipped], separators: ["|", "("]).nonEmpty
        }
        // Test runners' own output, matched as they print it: not shown. l10n-scan: off
        // XCTest: "Executed 214 tests, with 3 failures (0 unexpected) in 1.2 (1.3) seconds"
        if line.hasPrefix("Executed "), let total = number(after: "Executed ", in: line) {
            let failures = number(after: "with ", in: line) ?? 0
            return TestCounts(passed: max(0, total - failures), failed: failures)
        }
        // Swift Testing: "✔ Test run with 214 tests in 12 suites passed after 0.5 seconds."; failed: "… failed after … with 3 issues."
        // A package without Swift Testing still prints its empty run after XCTest's summary: that one says nothing.
        if line.contains("Test run with "), let total = number(after: "Test run with ", in: line), total > 0 {
        // l10n-scan: on
            if line.contains(" passed after") { return TestCounts(passed: total, failed: 0) }
            if line.contains(" failed after") { return TestCounts(failed: number(after: "with ", in: line[(line.range(of: " failed after")?.upperBound ?? line.startIndex)...]) ?? 1) }
        }
        // gradle: "214 tests completed, 3 failed, 1 skipped"
        if line.contains("tests completed"), let total = number(after: "", in: line) {
            let rest = line.drop { $0 != "," }
            let found = counts(in: rest, ["failed": \.failed, "skipped": \.skipped], separators: [","])
            return TestCounts(passed: total - (found.failed ?? 0) - (found.skipped ?? 0), failed: found.failed ?? 0, skipped: found.skipped)
        }
        return nil
    }

    /// "3 failed, 211 passed": every "<number> <word>" whose word is in `words`.
    private static func counts(in text: Substring, _ words: [String: WritableKeyPath<TestCounts, Int?>], separators: Set<Character>) -> TestCounts {
        var out = TestCounts()
        let parts = text.split { separators.contains($0) }
        for part in parts {
            let pieces = part.split(separator: " ", omittingEmptySubsequences: true)
            for (i, piece) in pieces.enumerated() where i + 1 < pieces.count {
                guard let n = Int(piece.filter(\.isNumber)), piece.allSatisfy({ $0.isNumber || $0 == "," || $0 == "." }) else { continue }
                let word = pieces[i + 1].lowercased().trimmingCharacters(from: ".,;:)")
                if let key = words[word] { out[keyPath: key] = (out[keyPath: key] ?? 0) + n }
            }
        }
        return out
    }

    private static func number(after prefix: String, in line: Substring) -> Int? {
        let start = prefix.isEmpty ? line.startIndex : line.range(of: prefix)?.upperBound
        guard let start else { return nil }
        let digits = line[start...].drop { $0 == " " }.prefix { $0.isNumber }
        return Int(digits)
    }

    /// "214 pass": a number and then exactly this word.
    private static func leading(_ line: Substring, _ word: String) -> Int? {
        let pieces = line.split(separator: " ", omittingEmptySubsequences: true)
        guard pieces.count >= 2, pieces.count <= 3, let n = Int(pieces[0]), pieces[1] == word else { return nil }
        return pieces.count == 2 || pieces[2].hasPrefix("(") ? n : nil
    }

    var nonEmpty: TestCounts? { isEmpty ? nil : self }
}

extension Substring {
    var trimmingWhitespace: Substring {
        var s = self
        while let c = s.first, c.isWhitespace || c == "│" || c == "|" && s.dropFirst().first == " " { s = s.dropFirst() }
        while let c = s.last, c.isWhitespace { s = s.dropLast() }
        return s
    }
}

extension String {
    func trimmingCharacters(from set: String) -> String {
        var s = Substring(self)
        while let c = s.last, set.contains(c) { s = s.dropLast() }
        while let c = s.first, set.contains(c) { s = s.dropFirst() }
        return String(s)
    }
}
