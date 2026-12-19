#!/usr/bin/env python3
"""Exports every source string of Zembil, with its comment and its Turkish text, into one JSON for translators
(docs/v2/i18n.md).

    preview/scripts/l10n-export.py [--out strings.json]          everything, English, Turkish, what each language lacks
    preview/scripts/l10n-export.py --template de [--out de.json]  one language's file to fill; l10n-merge.py reads it back

Strings come from every Sources/*/Resources/**/*.xcstrings and from bundle/Localization/en.lproj/InfoPlist.strings.
The same English key in several catalogs is one entry with all of its targets; differing comments are joined.
A key whose English text uses substitutions ("%1$@ in %#@days@") carries their forms under "substitutions" (export) or
gets a "substitutions" block of blank forms to fill (template), as l10n-merge.py reads it.
"""

import argparse
import importlib.util
import json
import sys
from pathlib import Path


def load_merge():
    path = Path(__file__).resolve().parent / "l10n-merge.py"
    spec = importlib.util.spec_from_file_location("l10n_merge", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


merge = load_merge()


def value_of(entry, key, language):
    """A string, an object of plural forms, or None when the language has nothing (or only a stale or new unit)."""
    loc = entry.get("localizations", {}).get(language)
    if loc is None:
        return None
    if "stringUnit" in loc:
        unit = loc["stringUnit"]
        if unit.get("state", "translated") not in ("translated", "needs_review"):
            return None
        # A text with %#@name@ and no forms for the name is not done: it would show the bare token.
        if any(name not in (loc.get("substitutions") or {}) for name in merge.SUBSTITUTION.findall(unit["value"])):
            return None
        return unit["value"]
    plural = loc.get("variations", {}).get("plural")
    if plural:
        return {k: v["stringUnit"]["value"] for k, v in plural.items()}
    return None


def substitutions_of(entry, language):
    """{name: forms} of a language's substitutions, or {}."""
    loc = entry.get("localizations", {}).get(language) or {}
    return {name: {k: v["stringUnit"]["value"] for k, v in sub.get("variations", {}).get("plural", {}).items()}
            for name, sub in (loc.get("substitutions") or {}).items()}


def collect(root):
    source, shipped = merge.shipped_languages(root)
    strings = {}
    for path in merge.catalogs(root):
        data = json.loads(path.read_text(encoding="utf-8"))
        target = merge.target_of(path, root)
        for key, entry in sorted(data.get("strings", {}).items()):
            if entry.get("extractionState") == "stale" or entry.get("shouldTranslate") is False:
                continue
            english = value_of(entry, key, data.get("sourceLanguage", source)) or key
            item = strings.setdefault(key, {"comment": "", "targets": [], "en": english, "plural": isinstance(english, dict), "values": {}, "subs": {}})
            comment = entry.get("comment", "")
            if comment and comment not in item["comment"]:
                item["comment"] = f"{item['comment']} / {comment}" if item["comment"] else comment
            item["targets"].append(target)
            for language in shipped:
                if language == source or language in item["values"]:
                    continue
                value = value_of(entry, key, language)
                if value is not None:
                    item["values"][language] = value
            for language in shipped:
                subs = substitutions_of(entry, language)
                if subs and language not in item["subs"]:
                    item["subs"][language] = subs
    entries, state = merge.info_plist_state(root, source, shipped)
    plist = {}
    for key, comment, english in entries:
        values = {language: s[1][key] for language, s in state.items() if key in s[2] and key in s[1]}
        plist[key] = {"comment": comment, "en": english, "values": values}
    return source, shipped, strings, plist


def export_all(root):
    source, shipped, strings, plist = collect(root)
    others = [language for language in shipped if language != source]

    def shaped(item):
        out = {"comment": item["comment"], "en": item["en"], "tr": item["values"].get("tr")}
        if "targets" in item:
            out = {"comment": item["comment"], "targets": item["targets"], "plural": item["plural"], "en": item["en"], "tr": item["values"].get("tr")}
            if item["subs"].get(source):
                out["substitutions"] = {language: item["subs"][language] for language in (source, "tr") if language in item["subs"]}
        out["missing"] = [language for language in others if language not in item["values"]]
        return out

    return {
        "format": "zembil-l10n-export",
        "version": 1,
        "sourceLanguage": source,
        "languages": shipped,
        "pluralCategories": list(merge.PLURAL_CATEGORIES),
        "strings": {key: shaped(item) for key, item in sorted(strings.items())},
        "infoPlist": {key: shaped(item) for key, item in plist.items()},
    }


def template(root, language):
    source, shipped, strings, plist = collect(root)
    if language not in shipped or language == source:
        raise SystemExit(f"--template wants one of {[l for l in shipped if l != source]}")
    forms = merge.LANGUAGE_PLURALS.get(language, ("one", "other"))
    blank = lambda item: {k: "" for k in forms} if isinstance(item["en"], dict) else ""
    substitutions = {}
    for key, item in sorted(strings.items()):
        english = item["subs"].get(source)
        if english:
            have = item["subs"].get(language, {}) if language in item["values"] else {}
            substitutions[key] = {name: have.get(name) or {k: "" for k in forms} for name in sorted(english)}
    return {
        "language": language,
        "strings": {key: item["values"].get(language, blank(item)) for key, item in sorted(strings.items())},
        "infoPlist": {key: item["values"].get(language, "") for key, item in plist.items()},
        "substitutions": substitutions,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", help="the package folder (preview/); default: this script's package")
    parser.add_argument("--out", help="file to write; default: standard output")
    parser.add_argument("--template", metavar="LANG", help="write a file to fill for this language instead")
    args = parser.parse_args()
    root = merge.package_root(args.root)
    data = template(root, args.template) if args.template else export_all(root)
    text = json.dumps(data, indent=2, ensure_ascii=False) + "\n"
    if args.out:
        Path(args.out).write_text(text, encoding="utf-8")
        print(f"wrote {args.out}: {len(data['strings'])} strings, {len(data['infoPlist'])} Info.plist texts", file=sys.stderr)
    else:
        sys.stdout.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
