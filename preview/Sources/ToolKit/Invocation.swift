// A command line as the shell reported it, cut into words, down to the program that does the work:
// `cd web && FOO=1 sudo -E npx vitest run` is vitest with `run`. Untrusted text; nothing here runs it.

/// The program of a command line and its arguments, after what only leads to it.
public struct Invocation: Equatable, Sendable {
    /// The last part of the program's path: `pnpm`, `python3`, `gradlew`.
    public var program: String
    public var arguments: [String]

    public init(program: String, arguments: [String] = []) {
        self.program = program
        self.arguments = arguments
    }

    /// Words a command line never gets past: we only look at the start of it.
    static let mostWords = 24

    public init?(_ line: String) {
        var segments = Self.segments(line)
        while let words = segments.first {
            segments.removeFirst()
            guard var found = Self.unwrap(words) else { continue }
            // `cd x && claude`: the setup leads to the real command.
            if Self.setup.contains(found.program), !segments.isEmpty { continue }
            found.arguments = Array(found.arguments.prefix(Self.mostWords))
            self = found
            return
        }
        return nil
    }

    /// Words that only lead to the program, and how many of their own words they take.
    private static let wrappers: Set<String> = ["sudo", "doas", "env", "exec", "command", "nohup", "time", "caffeinate", "noglob", "nice", "builtin", "xcrun"]
    private static let setup: Set<String> = ["cd", "pushd", "popd", "export", "source", ".", "set", "unset", "clear", "alias", "eval", "true", "mkdir", "nvm", "fnm"]
    /// Options of the wrappers that take a value.
    private static let wrapperValues: Set<String> = ["-u", "-g", "-C", "-D", "-h", "-p", "-r", "-t", "-n", "-w", "-s", "-S", "-U", "--user", "--group", "--chdir"]

    /// Strips assignments and wrappers off the front of one simple command.
    static func unwrap(_ all: [String]) -> Invocation? {
        var words = all[...]
        while let first = words.first {
            if isAssignment(first) { words = words.dropFirst(); continue }
            let name = lastPart(first)
            guard wrappers.contains(name), words.count > 1 else { break }
            words = words.dropFirst()
            // `sudo -u x`, `env -i`, `nice -n 5`, `caffeinate -dims`.
            while let option = words.first, option.hasPrefix("-") {
                words = words.dropFirst()
                if option == "--" { break }
                if wrapperValues.contains(option), !words.isEmpty { words = words.dropFirst() }
            }
        }
        guard let first = words.first else { return nil }
        let program = lastPart(first)
        guard !program.isEmpty else { return nil }
        return Invocation(program: program, arguments: Array(words.dropFirst()))
    }

    /// Simple commands, in order; `|`, `;`, `&&`, `||` and `&` end one. Quotes keep spaces; a backslash keeps the next character.
    static func segments(_ line: String) -> [[String]] {
        var out: [[String]] = [], words: [String] = [], word = "", inWord = false
        var quote: Character?
        var escaped = false
        var previous: Character?
        func endWord() {
            if inWord { words.append(word) }
            word = ""
            inWord = false
        }
        func endSegment() {
            endWord()
            if !words.isEmpty { out.append(words) }
            words = []
        }
        for c in line.prefix(2048) {
            defer { previous = c }
            if escaped { word.append(c); inWord = true; escaped = false; continue }
            if let q = quote {
                if c == q { quote = nil } else if c == "\\", q == "\"" { escaped = true } else { word.append(c) }
                continue
            }
            switch c {
            case "\\": escaped = true; inWord = true
            case "\"", "'": quote = c; inWord = true
            case " ", "\t": endWord()
            case "\n", ";", "|": endSegment()
            case "&": if previous == ">" || previous == "<" { word.append(c) } else { endSegment() } // `2>&1` stays a word
            case "(", ")", "{", "}": if inWord { word.append(c) } else { endWord() }
            default: word.append(c); inWord = true
            }
            if out.count + (words.isEmpty ? 0 : 1) > 8 { break }
        }
        endSegment()
        return out
    }

    static func isAssignment(_ word: String) -> Bool {
        guard let equals = word.firstIndex(of: "="), equals != word.startIndex else { return false }
        return word[..<equals].allSatisfy { $0 == "_" || $0.isASCII && ($0.isLetter || $0.isNumber) } && !(word.first?.isNumber ?? true)
    }

    static func lastPart(_ path: String) -> String {
        let part = path.split(separator: "/").last.map(String.init) ?? ""
        return part.hasPrefix("-") ? String(part.dropFirst()) : part
    }

    // MARK: - Words after the program

    /// The words that are not options, skipping the values of the options in `valued` (`-n x`); `--flag=value` is one word.
    func operands(valued: Set<String> = [], from start: Int = 0) -> [String] {
        var out: [String] = []
        var i = start
        var onlyOperands = false
        while i < arguments.count {
            let word = arguments[i]
            i += 1
            if onlyOperands { out.append(word); continue }
            if word == "--" { onlyOperands = true; continue }
            if word.hasPrefix("-"), word.count > 1 {
                if !word.contains("="), valued.contains(word) { i += 1 }
                continue
            }
            out.append(word)
        }
        return out
    }

    /// The value of an option: `--context prod` or `--context=prod`.
    func value(of names: Set<String>) -> String? {
        for (i, word) in arguments.enumerated() {
            if word == "--" { return nil }
            if names.contains(word) { return arguments.indices.contains(i + 1) ? arguments[i + 1] : nil }
            if let equals = word.firstIndex(of: "="), names.contains(String(word[..<equals])) { return String(word[word.index(after: equals)...]) }
        }
        return nil
    }

    /// The same command with its first operand as the program: `npx vitest run` is vitest.
    func shifted(valued: Set<String> = []) -> Invocation? {
        var i = 0
        while i < arguments.count {
            let word = arguments[i]
            i += 1
            if word == "--" { continue }
            if word.hasPrefix("-") {
                if !word.contains("="), valued.contains(word) { i += 1 }
                continue
            }
            return Invocation(program: Self.lastPart(word), arguments: Array(arguments[i...]))
        }
        return nil
    }
}
