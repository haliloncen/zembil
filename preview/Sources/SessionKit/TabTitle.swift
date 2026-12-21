// What a tab is called. Pure rules: no windows, no disk, so a folder that is gone keeps its name.

import Foundation

/// How a tab gets its title.
public enum TabTitleStyle: String, CaseIterable, Sendable {
    /// What runs, else the folder.
    case automatic
    case folder
    case path
    /// The program, with the folder after it.
    case program
}

/// What the shell in a tab has told about itself, plus the name its user gave it.
public struct TabFacts: Equatable, Sendable {
    public var home: String
    public var folder: String?
    /// Something runs, for long enough to be worth naming. `command` is then its line, nil when the shell did not say.
    public var isRunning: Bool
    public var command: String?
    /// The title the running program set.
    public var programTitle: String?
    public var name: String?
    /// The tool that runs, as `ToolKit` names it, the longest first ("me@build-01: ~/src", "ssh · build-01"). In the
    /// automatic title it wins over the program's own title and the command.
    public var toolTitles: [String] = []
    /// What the agent works on, in its own words ("Fix the login form"): the automatic title, alone. The tool's mark in the
    /// tab says who works.
    public private(set) var topic: String?

    public init(home: String, folder: String?, isRunning: Bool = false, command: String? = nil, programTitle: String? = nil, name: String? = nil) {
        self.home = home
        self.folder = folder
        self.isRunning = isRunning
        self.command = isRunning ? command : nil
        self.programTitle = isRunning ? programTitle : nil
        self.name = name
    }

    /// An agent at work, by its name. Its own title is taken without the sign that turns in it many times a second, so that
    /// the same work gives the same facts, and the strip is left alone.
    public mutating func setAgent(_ name: String, topic: String?) {
        toolTitles = [name]
        self.topic = topic
        if programTitle != nil { programTitle = topic ?? name }
    }

    /// What runs, in the words of the automatic title.
    var running: String? { programTitle ?? command.map { $0.count > 28 ? String($0.prefix(27)) + "…" : $0 } }
}

public struct TabTitle: Equatable, Sendable {
    /// The same title in several lengths, the longest first; the tab shows the first one it has room for. Never empty.
    public var texts: [String]
    /// The longest automatic title of a tab that has a name of its own.
    public var automatic: String?
    /// The whole folder, `~` for home.
    public var path: String
    /// The whole command line while it runs.
    public var command: String?
    /// The first line of the tip where the shortest text is only the folder, or the title an agent's topic; nil: the
    /// shortest text.
    public var tipTitle: String?
    /// The agent whose topic the title is, for whoever cannot see its mark; nil: the title says itself what the tab is.
    public var agent: String?
}

public enum TabTitles {
    /// Graphemes in one part of a title; more never fits a tab.
    static let partLimit = 48
    static let fullLimit = 400
    private static let dot = " · "

    /// Titles for all tabs at once, because equal ones are told apart by their folders.
    /// - Parameter clean: makes text from outside safe to show, at most this many characters of it.
    public static func make(_ tabs: [TabFacts], style: TabTitleStyle, clean: (String, Int) -> String) -> [TabTitle] {
        func part(_ text: String?) -> String? { text.map { clean($0, partLimit) }.flatMap { $0.isEmpty ? nil : $0 } }
        let folders = tabs.map { FolderPath($0.folder, home: $0.home) { clean($0, partLimit) } }
        let names = tabs.map { part($0.name) }
        let running = tabs.map { part($0.running) }
        let topics = tabs.map { style == .automatic ? part($0.topic) : nil }
        let tools = tabs.indices.map { i in topics[i].map { [$0] } ?? tabs[i].toolTitles.compactMap(part) }
        // The tip has room for all of a topic, and for the agent's name before it.
        let agents = tabs.indices.map { i in topics[i] == nil ? nil : part(tabs[i].toolTitles.first) }
        var texts: [[String]]
        var tips = tabs.indices.map { i in agents[i].map { $0 + dot + clean(tabs[i].topic ?? "", fullLimit) } }
        switch style {
        case .automatic:
            texts = tabs.indices.map { i in tools[i].isEmpty ? [running[i] ?? folders[i].name] : tools[i] }
        case .folder: texts = folders.map { [$0.name] }
        case .path: texts = folders.map(\.lengths)
        case .program:
            texts = tabs.indices.map { i in
                let folder = folders[i].name
                guard let program = tabs[i].command.flatMap(Program.init), let name = part(program.name) else {
                    return running[i].map { [$0 + dot + folder, $0] } ?? [folder]
                }
                let line = clean(program.line, fullLimit)
                return (line.count <= partLimit && line != name ? [line + dot + folder] : []) + [name + dot + folder, name]
            }
        }
        if style == .automatic || style == .folder {
            let ways = tabs.indices.map { i in
                style == .automatic && (running[i] != nil || !tools[i].isEmpty) ? [folders[i].name] + folders[i].parents : folders[i].parents
            }
            for (i, more) in differences(texts.map { $0[0] }, ways, counts: names.map { $0 == nil }).enumerated() {
                guard let more else { continue }
                texts[i] = [texts[i][0] + dot + more]
                // What runs is the same in the others, the folder is not: in a narrow tab that is what stays. A tool is
                // shortened by its own shorter titles ("ssh · build-01 · web"), anything else by its program ("pnpm · web").
                if style == .automatic, let what = tools[i].first ?? running[i] {
                    let program = tabs[i].command.flatMap(Program.init).flatMap { part($0.name) }
                    let shorterNames = tools[i].isEmpty ? [program].compactMap(\.self) : Array(tools[i].dropFirst())
                    for shorter in shorterNames.map({ $0 + dot + more }) + [more] where !texts[i].contains(shorter) {
                        texts[i].append(shorter)
                    }
                    tips[i] = tips[i] ?? what
                }
            }
        }
        return tabs.indices.map { i in
            let command = tabs[i].command.map { clean($0, fullLimit) } ?? ""
            return TabTitle(texts: names[i].map { [$0] } ?? texts[i], automatic: names[i] == nil ? nil : texts[i][0],
                            path: FolderPath(tabs[i].folder, home: tabs[i].home) { clean($0, 255) }.full, command: command.isEmpty ? nil : command,
                            tipTitle: names[i] == nil ? tips[i] : nil, agent: names[i] == nil ? agents[i] : nil)
        }
    }

    /// For titles that occur more than once: as much of the way up (`ways`, the nearest folder first) as it takes to tell
    /// a tab from the others. nil where nothing is needed, or where nothing would help because the folder is the same.
    static func differences(_ titles: [String], _ ways: [[String]], counts: [Bool]) -> [String?] {
        titles.indices.map { i in
            guard counts[i] else { return nil }
            let others = titles.indices.filter { $0 != i && counts[$0] && titles[$0] == titles[i] && ways[$0] != ways[i] }.map { ways[$0] }
            guard !others.isEmpty, !ways[i].isEmpty else { return nil }
            let steps = ways[i].indices.map { $0 + 1 }.first { n in others.allSatisfy { Array($0.prefix(n)) != Array(ways[i].prefix(n)) } } ?? ways[i].count
            return FolderPath.join(ways[i].prefix(steps).reversed())
        }
    }
}

/// The last titles, for the next time the same facts come. Panes report many times a second (titles, progress, prompts)
/// and seldom change what a tab is called.
public struct TabTitleCache: Sendable {
    private var facts: [TabFacts] = [], style: TabTitleStyle?, titles: [TabTitle] = []

    public init() {}

    /// `TabTitles.make`, unless the facts and the style are those of the last call. `clean` must be the same every time.
    public mutating func titles(_ tabs: [TabFacts], style: TabTitleStyle, clean: (String, Int) -> String) -> [TabTitle] {
        if tabs != facts || style != self.style {
            (facts, self.style) = (tabs, style)
            titles = TabTitles.make(tabs, style: style, clean: clean)
        }
        return titles
    }
}

/// A folder as its user reads it: below `~` or `/`.
struct FolderPath: Equatable {
    let head: String
    let parts: [String]

    init(_ folder: String?, home: String, clean: (String) -> String) {
        func split(_ path: String) -> [String] { path.split(separator: "/").map(String.init) }
        let all = split(folder ?? home), house = split(home)
        let isHome = !house.isEmpty && all.starts(with: house)
        head = isHome ? "~" : "/"
        parts = (isHome ? Array(all.dropFirst(house.count)) : all).map {
            let text = clean($0)
            return text.isEmpty ? "?" : text // a name of nothing but invisible characters
        }
    }

    var name: String { parts.last ?? head }
    /// From the nearest one up to `~` or `/`.
    var parents: [String] { parts.isEmpty ? [] : parts.dropLast().reversed() + [head] }
    var full: String { Self.join([head] + parts) }

    /// The whole path, then shorter from the left, then the bare name.
    var lengths: [String] {
        guard !parts.isEmpty else { return [head] }
        let shorter = (1 ..< parts.count).reversed().map { "…/" + parts.suffix($0).joined(separator: "/") }
        return [full] + shorter.filter { $0.count <= 2 * TabTitles.partLimit } + [name]
    }

    static func join(_ parts: some Sequence<String>) -> String {
        let text = parts.joined(separator: "/")
        return text.hasPrefix("//") ? String(text.dropFirst()) : text
    }
}

/// The program in a command line, without what only leads to it: `cd x && FOO=1 sudo -E /opt/bin/make all` is `make`.
struct Program: Equatable {
    let name: String
    /// The line from the program's name on.
    let line: String

    private static let wrappers: Set<String> = ["sudo", "env", "exec", "command", "nohup", "time", "caffeinate", "noglob"]
    private static let setup: Set<String> = ["cd", "pushd", "export", "source", ".", "set", "unset", "clear"]
    /// The wrappers' options that take the next word: `sudo -u root vim` is `vim`.
    private static let valued: [String: Set<Character>] = ["sudo": ["u", "g", "U", "C", "D", "p", "r", "t", "T", "R"], "env": ["u", "C", "P"],
                                                           "caffeinate": ["t", "w"], "exec": ["a"]]
    private static let valuedLong: Set<String> = ["--user", "--group", "--other-user", "--chdir", "--chroot", "--prompt", "--unset"]

    init?(_ text: String) {
        var rest = text[...], opened = 0
        while true {
            let start = rest.drop { $0.isWhitespace || $0 == "(" || $0 == "{" }
            opened += rest[..<start.startIndex].count(where: { $0 == "(" || $0 == "{" })
            rest = start
            guard let (word, after) = Self.word(rest) else { return nil }
            let next = after.drop(while: \.isWhitespace)
            if Self.isAssignment(word) {
                guard !next.isEmpty else { return nil } // nothing runs, a variable is set
                rest = next
                continue
            }
            if !next.isEmpty {
                if Self.wrappers.contains(word), let program = Self.afterOptions(of: word, next) { rest = program; continue }
                if Self.setup.contains(word), let end = after.firstRange(of: /&&|;|\n/)?.upperBound, after[end...].contains(where: { !$0.isWhitespace }) {
                    rest = after[end...]
                    continue
                }
            }
            let last = (word as NSString).lastPathComponent
            guard !last.isEmpty else { return nil }
            name = last
            line = Self.closed(next.isEmpty ? last : last + " " + next, opened)
            return
        }
    }

    /// The first word, with its quotes taken off.
    private static func word(_ text: Substring) -> (String, Substring)? {
        guard let first = text.first else { return nil }
        if first == "\"" || first == "'", let end = text.dropFirst().firstIndex(of: first) {
            return (String(text[text.index(after: text.startIndex) ..< end]), text[text.index(after: end)...])
        }
        let end = text.firstIndex { $0.isWhitespace || $0 == ";" || $0 == "&" || $0 == "|" || $0 == ")" } ?? text.endIndex
        return end == text.startIndex ? nil : (String(text[..<end]), text[end...])
    }

    /// What follows the options of a wrapper; nil when nothing does, and the wrapper is then what runs (`sudo -s`).
    private static func afterOptions(of wrapper: String, _ text: Substring) -> Substring? {
        var rest = text
        while rest.first == "-", let (option, after) = word(rest) {
            rest = after.drop(while: \.isWhitespace)
            if option == "--" { break }
            // `-Eu root`: a letter that takes a value takes the next word only when it ends the option (`-uroot` does not).
            let letters = option.dropFirst(), takesValue: Bool
            if option.hasPrefix("--") {
                takesValue = valuedLong.contains(option)
            } else if let i = letters.firstIndex(where: { valued[wrapper]?.contains($0) == true }) {
                takesValue = letters.index(after: i) == letters.endIndex
            } else {
                takesValue = false
            }
            if takesValue, let (_, after) = word(rest) { rest = after.drop(while: \.isWhitespace) }
        }
        return rest.isEmpty ? nil : rest
    }

    /// Without the brackets that closed around the program: `(cd a && make)` is `make`.
    private static func closed(_ line: String, _ opened: Int) -> String {
        var line = Substring(line)
        func trim() { while let c = line.last, c.isWhitespace || opened > 0 && c == ";" { line.removeLast() } }
        trim()
        for _ in 0 ..< opened where line.last == ")" || line.last == "}" {
            line.removeLast()
            trim()
        }
        return String(line)
    }

    private static func isAssignment(_ word: String) -> Bool { word.prefixMatch(of: /[A-Za-z_][A-Za-z0-9_]*=/) != nil }
}
