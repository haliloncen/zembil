#!/usr/bin/env python3
"""Lists the user-visible string literals of Zembil that are not localised yet, per module and file: the work list of
the sweep (docs/v2/i18n.md).

    preview/scripts/l10n-scan.py [--root preview] [--module SettingsKit] [--summary] [--dev]

Each literal gets its reasons:
    tr    Turkish letters (ç ğ ı ö ş ü İ …)
    ui    a UI place: Text/Label/Button/…, NSMenuItem titles, accessibility and tooltip setters, title:/label:/text:
          arguments, notification and card fields
    text  reads like a sentence or a label (a capital and a small letter, or several words) outside those places; review

Not listed: text between `// l10n-scan: off` and `// l10n-scan: on`, comments, String(localized:)/NSLocalizedString/LocalizedStringResource, log and assertion messages, SF
Symbol and image names, defaults keys, notification names, ctl command names. Demos, the control channel and the logs
are dev-only and counted apart (--dev lists them). Tests are not scanned.
"""

import argparse
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

TURKISH = re.compile(r"[çğıöşüÇĞİÖŞÜâÂîÎûÛ]")
# Executables and files that only agents and developers see.
# SmartBench and smart-bench drive the smart paths through scripted scenes for their tests; the app does not link them.
DEV_TARGETS = {"tabs-demo", "split-demo", "settings-demo", "mascot-demo", "mark-demo", "body-demo", "about-demo", "preview-probe",
               "SmartBench", "smart-bench"}
DEV_FILES = {"TerminalPreview/ControlChannel.swift", "TerminalPreview/Log.swift"}

SKIP_CALLS = {
    "print", "debugPrint", "NSLog", "os_log", "fatalError", "precondition", "preconditionFailure", "assert", "assertionFailure",
    "log", "onLog", "life", "debug", "info", "notice", "error", "fault", "trace", "warning", "Logger",
    "systemName", "systemImage", "named", "NSImage", "Notification.Name", "NSNotification.Name", "forKey", "forResource",
    "withExtension", "ofType", "forInfoDictionaryKey", "UserDefaults", "suiteName", "URL", "fileURLWithPath", "Selector",
    "NSUserInterfaceItemIdentifier", "identifier", "CFString", "environment", "getenv", "setenv", "Process", "launchPath",
    "arguments", "Bundle", "TerminalDebugLog", "regex", "Regex", "NSRegularExpression", "pattern", "hasPrefix", "hasSuffix",
    "contains", "split", "components", "replacingOccurrences", "firstIndex", "range", "dateFormat", "fontName", "NSFont",
    "Font.custom", "custom", "family", "fontFamily", "ThemeCatalog.find", "find", "rawValue", "keyPath", "id",
}
UI_CALLS = {
    "Text", "Label", "Button", "Toggle", "Link", "Menu", "Section", "TextField", "SecureField", "Picker", "Caption",
    "help", "accessibilityLabel", "accessibilityValue", "accessibilityHint", "accessibilityHelp", "accessibilityTitle",
    "setAccessibilityLabel", "setAccessibilityValue", "setAccessibilityHelp", "setAccessibilityTitle", "setAccessibilityRoleDescription",
    "NSMenuItem", "NSMenu", "addItem", "insertItem", "NSButton", "NSTextField", "labelWithString", "addButton",
    "ShortcutInfo", "ControlVoice", "VoiceChoice", "GlassButton", "QuietButton", "FootButton", "DisclosureCapsule",
    "LensSegments", "SliderRow", "ChoiceSurface", "Announcement", "NoticeView", "show", "notice", "toast",
}
UI_LABELS = {
    "title", "label", "text", "message", "subtitle", "body", "caption", "placeholder", "help", "hint", "tooltip", "toolTip",
    "trailing", "prompt", "headline", "detail", "summary", "line", "reason", "note", "voice", "warning", "heading", "sentence",
}
UI_ASSIGN = re.compile(
    r"\.(title|stringValue|toolTip|placeholderString|messageText|informativeText|body|subtitle|label|attributedTitle|"
    r"accessibilityLabel|accessibilityValue|accessibilityHelp|headline|detail|text|prompt|message|line|caption|reason)\s*=\s*$")
CASE_LABEL = re.compile(r"(^|[\s,])case\s*$|(^|[\s,])case\s+[^:]*,\s*$")


def literals(text):
    """(line, start offset, end offset, literal text with interpolations as {…}) for every single-line string literal outside
    comments. Multi-line and raw strings are skipped."""
    out = []
    i, n, line = 0, len(text), 1
    depth_comment = 0
    start_of = [0]  # where the outer literal began, for the line of literals inside its interpolations

    def string_at(i, line):
        # i points just after the opening quote. Returns (end index after the closing quote, content, lines crossed).
        content = []
        while i < n:
            c = text[i]
            if c == "\\" and i + 1 < n and text[i + 1] == "(":
                # Interpolation: skip to the matching parenthesis, strings inside included.
                i += 2
                depth = 1
                while i < n and depth:
                    ch = text[i]
                    if ch == '"':
                        inner_start = i
                        i, inner, _ = string_at(i + 1, line)
                        out.append((line + text.count("\n", 0, inner_start) - text.count("\n", 0, start_of[0]), inner_start, i, inner))
                        continue
                    if ch == "(":
                        depth += 1
                    elif ch == ")":
                        depth -= 1
                    i += 1
                content.append("{…}")
                continue
            if c == "\\":
                content.append(text[i:i + 2])
                i += 2
                continue
            if c == '"':
                return i + 1, "".join(content), 0
            if c == "\n":
                return i, "".join(content), 0  # unterminated; give up on this one
            content.append(c)
            i += 1
        return i, "".join(content), 0

    while i < n:
        c = text[i]
        if depth_comment:
            if text.startswith("*/", i):
                depth_comment -= 1
                i += 2
                continue
            if text.startswith("/*", i):
                depth_comment += 1
                i += 2
                continue
            if c == "\n":
                line += 1
            i += 1
            continue
        if text.startswith("//", i):
            end = text.find("\n", i)
            i = n if end < 0 else end
            continue
        if text.startswith("/*", i):
            depth_comment = 1
            i += 2
            continue
        if text.startswith('"""', i):
            end = text.find('"""', i + 3)
            end = n if end < 0 else end + 3
            line += text.count("\n", i, end)
            i = end
            continue
        if c == "#" and i + 1 < n and text[i + 1] == '"':
            end = text.find('"#', i + 2)
            end = n if end < 0 else end + 2
            line += text.count("\n", i, end)
            i = end
            continue
        if c == '"':
            start_of[0] = i
            end, content, _ = string_at(i + 1, line)
            out.append((line, i, end, content))
            line += text.count("\n", i, end)
            i = end
            continue
        if c == "\n":
            line += 1
        i += 1
    return out


def enclosing_call(prefix):
    """The callee and the argument label right before a literal, from the text before it."""
    label = None
    m = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*:\s*$", prefix)
    if m:
        label = m.group(1)
    depth = 0
    for j in range(len(prefix) - 1, -1, -1):
        ch = prefix[j]
        if ch in ")]}":
            depth += 1
        elif ch in "([{":
            if depth == 0:
                if ch != "(":
                    return None, label
                # `onLog?(…)`, `log!(…)`: an optional closure is called like any other.
                m = re.search(r"([A-Za-z_][A-Za-z0-9_.]*)[?!]?\s*$", prefix[:j])
                return (m.group(1) if m else None), label
            depth -= 1
        elif ch in ";\n" and depth == 0 and j < len(prefix) - 200:
            break
    return None, label


def looks_like_text(s):
    plain = s.replace("{…}", " ").strip()
    if len(plain) < 2 or not re.search(r"[^\W\d_]", plain):
        return False
    if re.search(r"https?://|\.swift\b|\.json\b|\.png\b|^[\w.-]+\.[a-z]{2,4}$|^/|^~|\\[nt]$|^%[@dlf]", plain):
        return False
    if re.fullmatch(r"[a-z0-9_.\-]+", plain):  # keys, ids, commands
        return False
    if re.fullmatch(r"[A-Za-z]+[A-Z][A-Za-z]*", plain):  # camelCase identifiers
        return False
    words = re.findall(r"[^\W\d_]+", plain)
    return bool(re.search(r"[A-ZÇĞİÖŞÜ][a-zçğıöşü]", plain)) or len(words) >= 2


def classify(text, start, content, call, label):
    reasons = []
    if TURKISH.search(content):
        reasons.append("tr")
    callee = (call or "").split(".")[-1]
    line_start = text.rfind("\n", 0, start) + 1
    before = text[line_start:start]
    if call in UI_CALLS or callee in UI_CALLS or (label in UI_LABELS) or UI_ASSIGN.search(before):
        reasons.append("ui")
    if not reasons and looks_like_text(content):
        reasons.append("text")
    return reasons


def skipped(text, start, end, content, call, label):
    line_start = text.rfind("\n", 0, start) + 1
    line_text = text[line_start:text.find("\n", start) if text.find("\n", start) >= 0 else len(text)]
    before = text[max(0, start - 300):start]
    callee = (call or "").split(".")[-1]
    if label in {"systemName", "systemImage", "symbol", "symbolName", "image", "forKey", "named", "identifier", "id", "key", "comment", "table"}:
        return "skip"
    if label == "localized" or call in ("NSLocalizedString", "LocalizedStringResource", "LocalizedStringKey"):
        return "localised"
    if call in SKIP_CALLS or callee in SKIP_CALLS:
        return "skip"
    if re.search(r"\b(Log\.\w+|print|debugPrint|NSLog|fatalError|precondition|preconditionFailure|assert|assertionFailure|onLog\?|log\?)\s*\(",
                 text[line_start:start]):
        return "skip"  # inside a log or assertion message on this line (also a log closure: `onLog?(…)`, `log?(…)`)
    if re.search(r"[=!]=\s*$", text[line_start:start]) or re.match(r"\s*[=!]=", text[end:end + 4]):
        return "skip"  # comparisons
    if CASE_LABEL.search(text[line_start:start]):
        return "skip"  # switch cases: commands and stored values
    if re.match(r'\s*:', text[end:end + 4]) and not label and re.search(r'(^|[\[,])\s*$', text[max(0, start - 200):start]):
        return "skip"  # dictionary keys (not the first branch of a ternary)
    if not re.search(r"[^\W\d_]", content.replace("{…}", "")):
        return "skip"
    if re.fullmatch(r"#[0-9A-Fa-f]{3,8}", content) or re.search(r"\w=\{…\}", content):
        return "skip"  # colours, key=value debug lines
    return None


def scan(root, only=None):
    results = defaultdict(lambda: defaultdict(list))  # module -> file -> [(line, reasons, where, literal)]
    localised = defaultdict(int)
    for path in sorted((root / "Sources").rglob("*.swift")):
        rel = path.relative_to(root / "Sources")
        module = rel.parts[0]
        if module == "GhosttyTerminalFixed":
            continue  # vendored wrapper with its own localisation
        if only and module != only:
            continue
        text = path.read_text(encoding="utf-8")
        # `// l10n-scan: off` … `// l10n-scan: on` around text that stays as it is (a language's own name).
        quiet = [(m.start(), text.find("l10n-scan: on", m.end()) % (len(text) + 1)) for m in re.finditer(r"l10n-scan: off", text)]
        for line, start, end, content in literals(text):
            if any(a <= start < (b if b > a else len(text)) for a, b in quiet):
                continue
            prefix = text[max(0, start - 400):start]
            call, label = enclosing_call(prefix)
            why = skipped(text, start, end, content, call, label)
            if why == "localised":
                localised[module] += 1
                continue
            if why:
                continue
            reasons = classify(text, start, content, call, label)
            if not reasons:
                continue
            where = f"{call}({label + ':' if label else ''})" if call else (f"{label}:" if label else "")
            results[module][str(rel)].append((line, reasons, where, content))
    return results, localised


def is_dev(module, file):
    # Every `-demo` target is a lane's own small app, dev-only like the ones named (agents-demo, tools-demo, tour-demo …).
    return module in DEV_TARGETS or module.endswith("-demo") or file in DEV_FILES


def head(root):
    try:
        return subprocess.run(["git", "-C", str(root), "rev-parse", "--short", "HEAD"], capture_output=True, text=True).stdout.strip()
    except OSError:
        return "?"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", help="the package folder (preview/); default: this script's package")
    parser.add_argument("--module", help="only this module")
    parser.add_argument("--summary", action="store_true", help="counts only")
    parser.add_argument("--dev", action="store_true", help="also list the dev-only files")
    args = parser.parse_args()
    root = Path(args.root).resolve() if args.root else Path(__file__).resolve().parent.parent
    results, localised = scan(root, args.module)

    def counts(entries):
        c = defaultdict(int)
        for _, reasons, _, _ in entries:
            c["all"] += 1
            for r in reasons:
                c[r] += 1
        return c

    shipped = {m: {f: e for f, e in files.items() if not is_dev(m, f)} for m, files in results.items()}
    dev = {m: {f: e for f, e in files.items() if is_dev(m, f)} for m, files in results.items()}

    print(f"Zembil l10n scan · HEAD {head(root)} · {root}")
    print("Literals not yet localised. tr: Turkish letters · ui: UI place · text: reads like text (review).")
    print()
    print(f"{'module':<16}{'literals':>9}{'tr':>6}{'ui':>6}{'text':>6}{'files':>7}{'localised':>11}")
    total = defaultdict(int)
    for module in sorted(set(shipped) | set(localised)):
        files = shipped.get(module, {})
        entries = [e for f in files.values() for e in f]
        c = counts(entries)
        if not entries and not localised.get(module):
            continue
        n_files = sum(1 for f in files.values() if f)
        print(f"{module:<16}{c['all']:>9}{c['tr']:>6}{c['ui']:>6}{c['text']:>6}{n_files:>7}{localised.get(module, 0):>11}")
        for k in ("all", "tr", "ui", "text"):
            total[k] += c[k]
        total["files"] += n_files
        total["localised"] += localised.get(module, 0)
    print(f"{'total':<16}{total['all']:>9}{total['tr']:>6}{total['ui']:>6}{total['text']:>6}{total['files']:>7}{total['localised']:>11}")
    dev_entries = [(m, e) for m, files in dev.items() for f in files.values() for e in f]
    if dev_entries:
        per = defaultdict(int)
        for m, _ in dev_entries:
            per[m] += 1
        print()
        print("dev-only (demos, ctl, logs; not shipped as UI): " + ", ".join(f"{m} {n}" for m, n in sorted(per.items())))

    if args.summary:
        return 0
    lists = [shipped] + ([dev] if args.dev else [])
    for group in lists:
        for module in sorted(group):
            files = {f: e for f, e in group[module].items() if e}
            if not files:
                continue
            print()
            print(f"== {module} ({sum(len(e) for e in files.values())})")
            for file in sorted(files):
                print(f"-- Sources/{file} ({len(files[file])})")
                for line, reasons, where, content in files[file]:
                    shown = content if len(content) <= 90 else content[:87] + "…"
                    print(f"  {line:>5}  {','.join(reasons):<8} {where:<34} \"{shown}\"")
    return 0


if __name__ == "__main__":
    sys.exit(main())
