import Testing
@testable import SmartKit

private let files: Set<String> = [
    "/w/src/a.swift", "/w/README.md", "/w/çalışma/ışık.md", "/w/bosluklu klasor/ornek dosya.txt", "/w/Makefile", "/h/not.md", "/w/src/uzun/klasor/CokUzunAdliDosya.swift",
    "/w/src/uzun/klasor/kisa.swift", "/p/yerel.txt", "/w/a b c d.txt", "/w/x=y.txt",
]
private let folders: Set<String> = ["/w", "/w/src", "/w/src/uzun", "/w/src/uzun/klasor", "/h", "/w/bosluklu klasor"]

private func finder() -> PathFinder {
    PathFinder(folders: ["/p", "/w"], home: "/h") { files.contains($0) ? .file : folders.contains($0.hasSuffix("/") && $0.count > 1 ? String($0.dropLast()) : $0) ? .folder : nil }
}

private func at(_ needle: String, _ rows: String..., in row: Int = 0) -> FoundPath? {
    var f = finder()
    let r = rows[row].range(of: needle)!
    return f.path(at: row, character: rows[row].distance(from: rows[row].startIndex, to: r.lowerBound) + 1, in: rows)
}

@Test(arguments: [
    ("bak src/a.swift tamam", "a.swift", "/w/src/a.swift", nil, nil),
    ("src/a.swift:12:3: error: x", "a.swift", "/w/src/a.swift", 12, 3),
    ("src/a.swift:12:let x = 1", "a.swift", "/w/src/a.swift", 12, nil),
    ("src/a.swift(4,9): error", "a.swift", "/w/src/a.swift", 4, 9),
    ("(bkz. src/a.swift).", "a.swift", "/w/src/a.swift", nil, nil),
    ("Read(/w/src/a.swift)", "a.swift", "/w/src/a.swift", nil, nil),
    ("+++ b/src/a.swift", "a.swift", "/w/src/a.swift", nil, nil),
    ("README.md", "README", "/w/README.md", nil, nil),
    ("Makefile güncellendi", "Makefile", "/w/Makefile", nil, nil),
    ("~/not.md", "not", "/h/not.md", nil, nil),
    ("ls: bosluklu klasor/ornek dosya.txt yok", "ornek", "/w/bosluklu klasor/ornek dosya.txt", nil, nil),
    ("\"bosluklu klasor/ornek dosya.txt\" acildi", "dosya.txt", "/w/bosluklu klasor/ornek dosya.txt", nil, nil),
    ("bosluklu\\ klasor/ornek\\ dosya.txt", "dosya.txt", "/w/bosluklu klasor/ornek dosya.txt", nil, nil),
    ("- Türkçe: çalışma/ışık.md.", "ışık", "/w/çalışma/ışık.md", nil, nil),
    ("File \"src/a.swift\", line 3", "a.swift", "/w/src/a.swift", nil, nil),
    ("--out=src/a.swift", "a.swift", "/w/src/a.swift", nil, nil),
    ("x=y.txt", "y.txt", "/w/x=y.txt", nil, nil),
    ("a b c d.txt", "b c", "/w/a b c d.txt", nil, nil),
    ("yerel.txt", "yerel", "/p/yerel.txt", nil, nil),
    ("file:///w/%C3%A7al%C4%B1%C5%9Fma/%C4%B1%C5%9F%C4%B1k.md", "ma/", "/w/çalışma/ışık.md", nil, nil),
    // Markdown emphasis, as Claude writes it.
    ("**src/a.swift** değişti", "a.swift", "/w/src/a.swift", nil, nil),
    ("_README.md_ okundu", "README", "/w/README.md", nil, nil),
    ("__src/a.swift:7__", "a.swift", "/w/src/a.swift", 7, nil),
    ("*çalışma/ışık.md*,", "ışık", "/w/çalışma/ışık.md", nil, nil),
    ("`src/a.swift`", "a.swift", "/w/src/a.swift", nil, nil),
    // Turkish suffixes after an apostrophe.
    ("README.md'yi aç", "README", "/w/README.md", nil, nil),
    ("src/a.swift’te hata", "a.swift", "/w/src/a.swift", nil, nil),
    ("Claude'un yazdığı src/a.swift'i", "a.swift", "/w/src/a.swift", nil, nil),
    ("src/a.swift:12'de", "a.swift", "/w/src/a.swift", 12, nil),
    ("çalışma/ışık.md’nin", "ışık", "/w/çalışma/ışık.md", nil, nil),
] as [(String, String, String, Int?, Int?)])
func readings(row: String, needle: String, path: String, line: Int?, column: Int?) {
    let found = at(needle, row)
    #expect(found?.path == path)
    #expect(found?.line == line)
    #expect(found?.column == column)
}

@Test(arguments: ["yok/olan.swift", "src", "https://example.com/README.md", ". ..", "the word src alone"])
func nothing(row: String) {
    var f = finder()
    for i in row.indices { #expect(f.path(at: 0, character: row.distance(from: row.startIndex, to: i), in: [row]) == nil) }
}

@Test func brokenOverRows() {
    let box = ["│ /w/src/uzun/klasor/CokUzun │", "│ AdliDosya.swift tamam      │"]
    #expect(at("klasor", box[0], box[1])?.path == "/w/src/uzun/klasor/CokUzunAdliDosya.swift")
    let second = at("Adli", box[0], box[1], in: 1)
    #expect(second?.path == "/w/src/uzun/klasor/CokUzunAdliDosya.swift")
    #expect(second?.spans == [TextSpan(row: 0, characters: 2 ..< 28), TextSpan(row: 1, characters: 2 ..< 17)])
    let indented = ["  ⎿  src/uzun/klasor/", "     kisa.swift"]
    #expect(at("klasor", indented[0], indented[1])?.path == "/w/src/uzun/klasor/kisa.swift")
    #expect(at("kisa", indented[0], indented[1], in: 1)?.path == "/w/src/uzun/klasor/kisa.swift")
    // Two names below each other stay two names.
    #expect(at("a.swift", "src/a.swift", "README.md")?.path == "/w/src/a.swift")
    #expect(at("README", "src/a.swift", "README.md", in: 1)?.path == "/w/README.md")
}

@Test func wholeScreen() {
    var f = finder()
    let found = f.paths(in: ["M src/a.swift README.md", "the src e.g. 3.14 v1.2", "bosluklu klasor/ornek dosya.txt", "│ src/uzun/klasor/CokUzun │", "│ AdliDosya.swift         │"])
    #expect(found.map(\.path) == ["/w/src/a.swift", "/w/README.md", "/w/bosluklu klasor/ornek dosya.txt", "/w/src/uzun/klasor/CokUzunAdliDosya.swift"])
}

@Test func webAddresses() {
    func one(_ row: String) -> String? { WebAddress.all(in: row).first?.address }
    #expect(one("bak https://example.com/a?q=1, sonra") == "https://example.com/a?q=1")
    #expect(one("(https://example.com).") == "https://example.com")
    #expect(one("https://tr.wikipedia.org/wiki/Pas_(dil) ile") == "https://tr.wikipedia.org/wiki/Pas_(dil)")
    #expect(one("[ad](https://example.com/x)") == "https://example.com/x")
    #expect(one("│ http://localhost:3000/ │") == "http://localhost:3000/")
    #expect(one("https:// yok") == nil)
    #expect(one("javascript:alert(1) vscode://file/x") == nil)
}

/// Claude Code's file pane beside the conversation: the path breaks at the conversation's edge, not at the end of the row.
@Test func brokenBesideAPane() {
    let rows = ["     /w/src/uzun", "     /klasor/kis ← back", "     a.swift", "     README.md   …kisa.swift", "     son           1 let a = 1"]
    for (row, needle) in [(0, "src"), (1, "klasor"), (2, "a.swift")] {
        var f = finder()
        let at = rows[row].range(of: needle)!
        let found = f.path(at: row, character: rows[row].distance(from: rows[row].startIndex, to: at.lowerBound) + 1, in: rows)
        #expect(found?.path == "/w/src/uzun/klasor/kisa.swift", "row \(row)")
        #expect(found?.spans.count == 3)
    }
    #expect(at("README", rows[0], rows[1], rows[2], rows[3], in: 3)?.path == "/w/README.md")
    // And inside the right-hand pane.
    let right = ["metin metin    /w/src/uzun/klasor/CokUzun", "baska          AdliDosya.swift"]
    #expect(at("klasor", right[0], right[1])?.path == "/w/src/uzun/klasor/CokUzunAdliDosya.swift")
    #expect(at("Adli", right[0], right[1], in: 1)?.path == "/w/src/uzun/klasor/CokUzunAdliDosya.swift")
}

/// Inside tmux the pane's folder is not known: only absolute paths and ~ count.
@Test func absoluteOnly() {
    var f = finder()
    f.absoluteOnly = true
    #expect(f.path(at: 0, character: 2, in: ["src/a.swift"]) == nil)
    #expect(f.path(at: 0, character: 2, in: ["README.md"]) == nil)
    #expect(f.path(at: 0, character: 4, in: ["/w/src/a.swift:3"])?.line == 3)
    #expect(f.path(at: 0, character: 3, in: ["~/not.md"])?.path == "/h/not.md")
    #expect(f.paths(in: ["src/a.swift /w/README.md"]).map(\.path) == ["/w/README.md"])
}

/// The suffix after the apostrophe is not part of the path, and a word that is only a suffix is nothing.
@Test func suffixAlone() {
    var f = finder()
    let row = "README.md'yi"
    #expect(f.path(at: 0, character: 10, in: [row]) == nil)
    #expect(f.paths(in: [row]).map(\.spans) == [[TextSpan(row: 0, characters: 0 ..< 9)]])
}
