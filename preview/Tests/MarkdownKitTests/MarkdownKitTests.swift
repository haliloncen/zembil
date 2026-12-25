import Foundation
@testable import MarkdownKit
import Testing

private func html(_ text: String, picture: @escaping (String) -> String? = { "shown:" + $0 }, code: @escaping (String, String) -> String? = { _, _ in nil }) -> String {
    Markdown.html(text, picture: picture, code: code)
}

private func flat(_ text: String) -> String { html(text).replacingOccurrences(of: "\n", with: "") }

@Suite("Markdown: what is written becomes what is read")
struct MarkdownTests {
    @Test func aTableKeepsItsColumnsAndTheirSides() {
        let h = html("| a | b | c |\n|---|:-:|--:|\n| 1 | **2** | `3` |")
        #expect(h.contains(#"<thead><tr><th>a</th><th align="center">b</th><th align="right">c</th></tr></thead>"#))
        #expect(h.contains(#"<tr><td>1</td><td align="center"><strong>2</strong></td><td align="right"><code>3</code></td></tr>"#))
    }

    @Test func tasksAreBoxesOfTheSystem() {
        let h = html("- [x] done\n- [ ] open")
        #expect(h.contains(#"<input type="checkbox" disabled checked>done"#))
        #expect(h.contains(#"<input type="checkbox" disabled>open"#))
    }

    @Test func aFootnoteLeadsThereAndBack() {
        let h = html("One[^a].\n\n[^a]: The note.")
        #expect(h.contains("<a href=\"#fn-1\" id=\"fnref-1-1\">1</a>"))
        #expect(h.contains("<li id=\"fn-1\"><p>The note. <a href=\"#fnref-1-1\">"))
    }

    /// GitHub's five; anything else stays the quote it is.
    @Test func anAlertHasItsTitleAndAnotherWordStaysAQuote() {
        #expect(html("> [!WARNING]\n> Careful.").contains("<div class=\"alert warning\"><p class=\"title\">Warning</p>\n<p>Careful.</p>\n</div>"))
        #expect(html("> [!TIP]\n>\n> Second paragraph.").contains("<p class=\"title\">Tip</p>\n<p>Second paragraph.</p>"))
        #expect(html("> [!whatever]\n> x").contains("<blockquote>"))
        #expect(html("> [!NOTE] with words\n> x").contains("[!NOTE] with words"))
    }

    /// A table of contents written for GitHub works here too.
    @Test func headingsHaveTheAnchorsGitHubGivesThem() {
        let h = html("# Kurulum & Ayarlar\n## API: v2.0\n## API: v2.0\n### Ölçüm_İpucu")
        #expect(h.contains("<h1 id=\"kurulum--ayarlar\">"))
        #expect(h.contains("<h2 id=\"api-v20\">") && h.contains("<h2 id=\"api-v20-1\">"))
        #expect(h.contains("<h3 id=\"ölçüm_i̇pucu\">"))
    }

    @Test func codeGetsItsColoursByItsLabelOrStaysText() {
        #expect(html("```swift title=\"x\"\nlet a = 1 < 2\n```", code: { "[\($1)] \($0.count)" }).contains("<pre><code>[swift] 14</code></pre>"))
        #expect(html("```\n<b> & c\n```").contains("<pre><code>&lt;b&gt; &amp; c\n</code></pre>"))
    }

    /// What the card does not draw shows as it is written: a diagram and a formula as code, a wiki link as text.
    @Test func whatIsNotDrawnStaysReadable() {
        #expect(html("```mermaid\ngraph TD; A-->B\n```").contains("graph TD; A--&gt;B"))
        #expect(html("before\n\n$$\na_{1} \\\\ *b*\n$$\n\nafter", code: { "[\($1)]" + $0 }).contains("<pre><code>[math]a_{1} \\\\ *b*\n</code></pre>\n<p>after</p>"))
        #expect(html("$$\nnot closed\n\n# Heading").contains("<h1"))
        #expect(html("[[A page|its name]] and $x$").contains("[[A page|its name]] and $x$"))
    }
}

@Suite("Markdown: front matter")
struct FrontMatterTests {
    private func rows(_ yaml: String) -> [String]? { FrontMatter.split("---\n\(yaml)\n---\nbody").0?.rows?.map { "\($0.key)=\($0.value)" } }

    @Test func plainKeysBecomeRows() {
        #expect(rows("name: kart\ndescription: \"Use it: \\\"now\\\"\"\ntools: [Read, Edit]\n# a comment\nempty:") == ["name=kart", "description=Use it: \"now\"", "tools=Read, Edit", "empty="])
        #expect(rows("tags:\n  - bir\n  - iki\nother:\n- üç") == ["tags=bir, iki", "other=üç"])
        #expect(rows("text: >-\n  one\n  two\nkept: |\n  a\n  b") == ["text=one two", "kept=a\nb"])
        #expect(html("---\ntitle: <b>\n---\n# Body").hasPrefix("<table class=\"front\"><tbody>\n<tr><th scope=\"row\">title</th><td>&lt;b&gt;</td></tr>\n</tbody></table>\n<h1"))
    }

    /// Never a guess: shown as it is written.
    @Test func richerOnesAreShownAsTheyAre() {
        #expect(html("---\nserver:\n  port: 80\n---\n# Body", code: { "[\($1)]" + $0 }).hasPrefix("<pre><code>[yaml]server:\n  port: 80\n</code></pre>\n<h1"))
        #expect(html("+++\ntitle = \"x\"\n+++\nBody", code: { "[\($1)]" + $0 }).hasPrefix("<pre><code>[toml]title"))
    }

    @Test func aRuleAtTheHeadIsNoFrontMatter() {
        #expect(html("---\nOnly words\n\n---\n").hasPrefix("<hr>"))
        #expect(html("---\nkey: value\nand it never ends").hasPrefix("<hr>"))
    }
}

/// The text comes from anywhere.
@Suite("Markdown: the writer's HTML")
struct RawHTMLTests {
    @Test func layoutStaysAndWhatRunsGoes() {
        let h = html("""
        <p align="center" onclick="x()" style="position:fixed"><kbd>⌘C</kbd></p>
        <script>alert(1)</script><iframe src="https://example.com"></iframe>
        <a href="java&#115;cript:alert(1)">a</a> <a href="docs/x.md" name="there">b</a>
        <svg onload="x()"><set/></svg><form action="/x"><input name="body"></form><base href="https://example.com/"><meta http-equiv="refresh" content="0">
        """)
        #expect(h.contains("<p align=\"center\"><kbd>⌘C</kbd></p>") && h.contains("<a href=\"docs/x.md\" name=\"there\">b</a>") && h.contains("<a>a</a>"))
        for gone in ["alert", "script", "iframe", "onclick", "style", "svg", "onload", "form", "input", "<base", "<meta"] { #expect(!h.contains(gone), "\(gone)") }
    }

    @Test func aLinkThatRunsSomethingIsNoLink() {
        for address in ["javascript:alert(1)", "JaVaScRiPt:alert(1)", " java\tscript:alert(1)", "vbscript:x", "data:text/html,x"] {
            #expect(!html("[a](<\(address)>)").contains("href"), "\(address)")
        }
        #expect(html("[a](notes.txt \"Tip\")").contains("<a href=\"notes.txt\" title=\"Tip\">a</a>"))
    }

    /// Of the text and of its HTML: every address is asked about, and one that is not shown leaves its words.
    @Test func everyPictureIsAskedAbout() {
        var asked: [String] = []
        let h = html("![Logo](https://example.com/a.png) <img src='b.png' width=\"40\" onerror=x> ![](docs/shot.png)") { asked.append($0); return $0 == "b.png" ? "shown" : nil }
        #expect(asked == ["https://example.com/a.png", "b.png", "docs/shot.png"])
        #expect(h.contains("<img src=\"shown\" alt=\"\" width=\"40\">") && h.contains(">Logo</span>") && h.contains(">shot.png</span>"))
        #expect(!h.contains("src=\"http") && !h.contains("onerror"))
    }

    /// A tag in a sentence is a word of it, as on GitHub.
    @Test func aTagInASentenceIsAWord() {
        #expect(html("Use the <style> tag, `<T>` and <slug>.").contains("Use the &lt;style&gt; tag, <code>&lt;T&gt;</code> and &lt;slug&gt;."))
        #expect(html("<style> starts this line\n\n# Still a heading").contains("<h1"))
        #expect(html("<!-- no end\n\n# Still a heading").contains("<h1"))
    }

    /// Elements left open or closed too often never reach the page around them.
    @Test func whatIsLeftOpenIsClosedWhereItBelongs() {
        #expect(flat("> <div><b>x\n\nafter") == "<blockquote><div><b>x</b></div></blockquote><p>after</p>")
        #expect(flat("</div></main></body>\n\nafter") == "<p>after</p>")
        #expect(html("<table><tr><td>a<td>b<tr><td>c</table>").contains("<table><tr><td>a</td><td>b</td></tr><tr><td>c</td></tr></table>"))
        // The outermost table stands in a box of its own that scrolls, also where nobody closes it.
        #expect(flat("<table><tr><td><table><tr><td>a</table></table>after") == "<div class=\"wide own\"><table><tr><td><table><tr><td>a</td></tr></table></td></tr></table></div>after")
        #expect(flat("> <table><tr><td>a\n\nafter") == "<blockquote><div class=\"wide own\"><table><tr><td>a</td></tr></table></div></blockquote><p>after</p>")
        #expect(flat("<details><summary>More</summary>\n\n**inside**\n\n</details>\n\nafter").hasSuffix("<p><strong>inside</strong></p></details><p>after</p>"))
    }
}

/// A file made to hang whoever reads it: a hundred thousand of one thing. Read in a line that is under a second; a square of
/// it, somewhere in cmark or in what we do with its tree, takes so long that even a slow and busy machine tells the two
/// apart, which is all the minute is for.
@Suite("Markdown: long and deep texts", .serialized)
struct MarkdownLengthTests {
    @Test(.timeLimit(.minutes(1)), arguments: [
        "[", "![", "*a ", "`a", "> ", "- ", "<a>", "<b><div>", "<td>", "<table><tr><td>", "<!-- ", "<style> ", "</div>", "[a](", "[^a]", "| a ", "$$\n", "&#1;", "~~a ", "<x ", "<img src=x>",
    ])
    func oneThingAHundredThousandTimes(_ piece: String) {
        #expect(html(String(repeating: piece, count: 100_000)).utf8.count >= 0)
    }

    /// WebKit needs places to break in it, also where tags stand in the word; code scrolls and needs none.
    @Test func aWordLongerThanALineCanBreak() {
        for (name, h) in [("text", html(String(repeating: "&ş", count: 4000))), ("tags", html(String(repeating: "a<b>b</b>`c`", count: 4000))),
                          ("html", html("<div>" + String(repeating: "a<b>b</b>", count: 4000) + "</div>"))] {
            let runs = h.components(separatedBy: "<wbr>")
            #expect(runs.count > 5 && !h.contains("\u{FFFD}"), "\(name): \(runs.count)")
            // An entity is never cut, and the words are the same without the places.
            #expect(runs.allSatisfy { $0.filter { $0 == "&" }.count == $0.filter { $0 == ";" }.count }, "\(name)")
        }
        #expect(!html("```\n" + String(repeating: "a", count: 5000) + "\n```").contains("<wbr>"))
        #expect(!html(String(repeating: "a word ", count: 1000)).contains("<wbr>"))
    }

    /// The text of the deepest is there, without tags that nobody sees and WebKit has to hold.
    @Test func whatIsNestedTooDeepLosesItsTags() {
        let h = html(String(repeating: "> ", count: 5000) + "words")
        #expect(h.contains("words") && h.utf8.count < 10000)
        #expect(h.components(separatedBy: "<blockquote>").count == h.components(separatedBy: "</blockquote>").count)
    }
}
