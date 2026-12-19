#!/usr/bin/env python3
"""Writes translations into every string catalog and every InfoPlist.strings of Zembil (docs/v2/i18n.md).

    preview/scripts/l10n-merge.py de.json fr.json ...     merge
    preview/scripts/l10n-merge.py --check de.json         say what would change, write nothing
    preview/scripts/l10n-merge.py                         only (re)write the InfoPlist.strings of every language

A language file is JSON, either flat or as l10n-export.py --template writes it:

    {"Language": "Sprache", "%lld languages": {"one": "%lld Sprache", "other": "%lld Sprachen"},
     "NSCameraUsageDescription": "..."}
    {"language": "de", "strings": {...}, "infoPlist": {...}, "substitutions": {...}}

The language comes from "language" or from the file name (de.json, pt-BR.json). Keys are the English source keys of the
catalogs (Sources/*/Resources/Localizable.xcstrings) or Info.plist keys (bundle/Localization/en.lproj). Plural forms are
objects with CLDR categories (zero one two few many other; "other" is required). Empty values are skipped. A translation
whose format specifiers (%@, %lld, %1$@ …) differ from the English text is refused and the run ends with status 1.

A key whose English text uses substitutions ("%1$@ in %#@days@", one number of several in a plural) keeps the %#@name@
tokens in its text, and the file gives each name's plural forms under "substitutions", with %arg for the number:

    "strings": {"%@ in %lld days": "%1$@ in %#@days@"},
    "substitutions": {"%@ in %lld days": {"days": {"one": "%arg Tag", "other": "%arg Tagen"}}}

argNum and formatSpecifier come from the English entry. A text with %#@name@ and no forms for the name is refused.
"""

import argparse
import json
import os
import plistlib
import re
import subprocess
import sys
from pathlib import Path

PLURAL_CATEGORIES = ("zero", "one", "two", "few", "many", "other")
# CLDR cardinal categories each shipped language uses, for templates; a file may give fewer ("other" always).
LANGUAGE_PLURALS = {
    "en": ("one", "other"), "tr": ("one", "other"), "de": ("one", "other"), "fr": ("one", "many", "other"),
    "es": ("one", "many", "other"), "it": ("one", "many", "other"), "pt-BR": ("one", "many", "other"),
    "nl": ("one", "other"), "pl": ("one", "few", "many", "other"), "ru": ("one", "few", "many", "other"),
    "uk": ("one", "few", "many", "other"), "ja": ("other",), "ko": ("other",), "zh-Hans": ("other",),
    "zh-Hant": ("other",), "sv": ("one", "other"), "cs": ("one", "few", "many", "other"), "id": ("other",),
    "vi": ("other",), "hi": ("one", "other"),
}
SUBSTITUTION = re.compile(r"%(?:\d+\$)?#@([A-Za-z0-9_]+)@")
SPECIFIER = re.compile(r"%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:hh|h|ll|l|q|z|t|j|L)?[@dDiuUxXoOfeEgGcCsSpaAF%]")
ENTRY = re.compile(r'^/\* (?P<comment>.*?) \*/\n"(?P<key>[A-Za-z0-9_.-]+)" = "(?P<value>(?:[^"\\]|\\.)*)";$', re.M)
NEEDS = " [needs translation]"


def package_root(given):
    return Path(given).resolve() if given else Path(__file__).resolve().parent.parent


def shipped_languages(root):
    with open(root / "bundle" / "Info.plist", "rb") as f:
        info = plistlib.load(f)
    return info["CFBundleDevelopmentRegion"], list(info["CFBundleLocalizations"])


def catalogs(root):
    return sorted((root / "Sources").glob("*/Resources/**/*.xcstrings"))


def target_of(path, root):
    return path.relative_to(root / "Sources").parts[0]


def dump_catalog(data):
    # The layout Xcode writes, so that diffs stay small whoever touches the file.
    return json.dumps(data, indent=2, ensure_ascii=False, separators=(",", " : "), sort_keys=True) + "\n"


def specifiers(text):
    found = [s for s in SPECIFIER.findall(text) if s != "%%"]
    # Positional and plain forms of the same kind are the same argument for this purpose.
    return sorted(re.sub(r"^%\d+\$", "%", s) for s in found)


def source_texts(entry, key, source):
    """English text(s) of a catalog entry: one string, or the plural forms."""
    loc = entry.get("localizations", {}).get(source)
    if loc is None:
        return {"other": key}
    if "stringUnit" in loc:
        return {"other": loc["stringUnit"]["value"]}
    plural = loc.get("variations", {}).get("plural")
    if plural:
        return {k: v["stringUnit"]["value"] for k, v in plural.items()}
    return {"other": key}


def source_substitutions(entry, source):
    """{name: {"argNum", "formatSpecifier", forms}} of the English entry; empty for a key without substitutions."""
    loc = entry.get("localizations", {}).get(source) or {}
    found = {}
    for name, sub in (loc.get("substitutions") or {}).items():
        plural = sub.get("variations", {}).get("plural", {})
        found[name] = {"argNum": sub.get("argNum"), "formatSpecifier": sub.get("formatSpecifier", "lld"),
                       "forms": {k: v["stringUnit"]["value"] for k, v in plural.items()}}
    return found


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


def localization(value, substitutions=None, english=None):
    if isinstance(value, str):
        loc = unit(value)
        if substitutions:
            loc["substitutions"] = {
                name: {"argNum": english[name]["argNum"], "formatSpecifier": english[name]["formatSpecifier"],
                       "variations": {"plural": {k: unit(v) for k, v in forms.items()}}}
                for name, forms in substitutions.items()}
        return loc
    return {"variations": {"plural": {k: unit(v) for k, v in value.items()}}}


def check_substitutions(value, forms, english):
    """None when the %#@name@ tokens of a value and the file's forms for them match the English entry, or why not."""
    used = SUBSTITUTION.findall(value) if isinstance(value, str) else []
    if not english and not used:
        return None
    if sorted(used) != sorted(english):
        return f"substitutions {sorted(used)} differ from the English {sorted(english)}"
    for name in used:
        given = forms.get(name)
        if not given:
            return f"%#@{name}@ needs its plural forms under \"substitutions\""
        unknown = [k for k in given if k not in PLURAL_CATEGORIES]
        if unknown:
            return f"{name}: unknown plural forms {unknown}"
        if "other" not in given:
            return f'{name}: plural forms need "other"'
        for category, text in given.items():
            if not isinstance(text, str) or not text:
                return f"{name}: plural forms must be non-empty strings"
            if specifiers(text.replace("%arg", "")):
                return f"{name} [{category}]: a form holds only %arg, no other format specifier"
            if category == "other" and "%arg" not in text:
                return f'{name} ["other"] needs %arg'
    extra = sorted(set(forms) - set(used))
    if extra:
        return f"substitutions {extra} are not in the text"
    return None


def check_value(key, value, english):
    """None when fine, or why the value is refused."""
    if isinstance(value, dict):
        unknown = [k for k in value if k not in PLURAL_CATEGORIES]
        if unknown:
            return f"unknown plural forms {unknown}"
        if "other" not in value:
            return 'plural forms need "other"'
        if not all(isinstance(v, str) and v for v in value.values()):
            return "plural forms must be non-empty strings"
        texts = list(value.values())
    elif isinstance(value, str):
        texts = [value]
    else:
        return "value must be a string or an object of plural forms"
    wanted = specifiers(english.get("other", key))
    for text in texts:
        have = specifiers(text)
        # A plural form may leave the number out ("one" → "a language"), never add or change one.
        if have != wanted and not (isinstance(value, dict) and set(have) <= set(wanted)):
            return f"format specifiers {have} differ from the English {wanted}"
    return None


def read_language_file(path, shipped):
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if isinstance(data, dict) and isinstance(data.get("strings"), dict) and "language" in data:
        language, values = data["language"], dict(data["strings"])
        values.update(data.get("infoPlist") or {})
        substitutions = data.get("substitutions")
    else:
        language, values = Path(path).stem, dict(data)
        substitutions = values.pop("substitutions", None)
    if language not in shipped:
        raise SystemExit(f"{path}: language {language!r} is not one of CFBundleLocalizations {shipped}")
    # A template's blanks are "not yet", not "empty".
    cleaned = {}
    for key, value in values.items():
        if isinstance(value, dict):
            value = {k: v for k, v in value.items() if v not in ("", None)}
        if value not in ("", None, {}):
            cleaned[key] = value
    subs = {}
    for key, names in (substitutions or {}).items():
        kept = {name: {k: v for k, v in forms.items() if v not in ("", None)} for name, forms in (names or {}).items()}
        kept = {name: forms for name, forms in kept.items() if forms}
        if kept:
            subs[key] = kept
    return language, cleaned, subs


# MARK: InfoPlist.strings

def parse_strings(path):
    """[(key, comment, value)] in file order; values unescaped through plutil."""
    text = path.read_text(encoding="utf-8")
    entries = [(m["key"], m["comment"]) for m in ENTRY.finditer(text)]
    values = json.loads(subprocess.run(["plutil", "-convert", "json", "-o", "-", str(path)], check=True, capture_output=True).stdout)
    return [(key, comment, values[key]) for key, comment in entries if key in values]


def escape(value):
    return value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def write_strings(path, language, english_name, source_entries, values, translated):
    lines = [f"/* Zembil · InfoPlist.strings · {language} ({english_name})",
             "   Source: en.lproj. Written by scripts/l10n-merge.py; keep the keys."]
    missing = [k for k, _, _ in source_entries if k not in translated]
    if missing:
        lines.append(f"   {len(missing)} of {len(source_entries)} still in English, marked{NEEDS}.")
    lines[-1] += " */"
    for key, comment, english in source_entries:
        done = key in translated
        lines += ["", f"/* {comment}{'' if done else NEEDS} */", f'"{key}" = "{escape(values.get(key, english) if done else english)}";']
    text = "\n".join(lines) + "\n"
    path.parent.mkdir(parents=True, exist_ok=True)
    old = path.read_text(encoding="utf-8") if path.exists() else None
    if old != text:
        path.write_text(text, encoding="utf-8")
        return True
    return False


ENGLISH_NAMES = {
    "en": "English", "tr": "Turkish", "de": "German", "fr": "French", "es": "Spanish", "it": "Italian",
    "pt-BR": "Portuguese (Brazil)", "nl": "Dutch", "pl": "Polish", "ru": "Russian", "uk": "Ukrainian", "ja": "Japanese",
    "ko": "Korean", "zh-Hans": "Chinese, Simplified", "zh-Hant": "Chinese, Traditional", "sv": "Swedish", "cs": "Czech",
    "id": "Indonesian", "vi": "Vietnamese", "hi": "Hindi",
}


def info_plist_state(root, source, shipped):
    """Source entries, and per language its current values and which of them count as translated."""
    folder = root / "bundle" / "Localization"
    source_entries = parse_strings(folder / f"{source}.lproj" / "InfoPlist.strings")
    state = {}
    for language in shipped:
        if language == source:
            continue
        path = folder / f"{language}.lproj" / "InfoPlist.strings"
        values, translated = {}, set()
        if path.exists():
            for key, comment, value in parse_strings(path):
                values[key] = value
                if not comment.endswith(NEEDS.strip()):
                    translated.add(key)
        state[language] = (path, values, translated)
    return source_entries, state


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="*", help="language files (JSON)")
    parser.add_argument("--root", help="the package folder (preview/); default: this script's package")
    parser.add_argument("--check", action="store_true", help="report only, write nothing")
    args = parser.parse_args()

    root = package_root(args.root)
    source, shipped = shipped_languages(root)
    loaded = [read_language_file(path, shipped) for path in args.files]

    cats = {path: json.loads(path.read_text(encoding="utf-8")) for path in catalogs(root)}
    source_entries, plist = info_plist_state(root, source, shipped)
    plist_keys = {key for key, _, _ in source_entries}
    plist_english = {key: english for key, _, english in source_entries}

    problems, unknown, written = [], [], []
    counts = {}
    for language, values, subs in loaded:
        if language == source:
            problems.append(f"{language}: the source language is written in the code, not merged")
            continue
        n = 0
        for key, value in values.items():
            if key in plist_keys:
                why = check_value(key, value, {"other": plist_english[key]})
                if why is None and not isinstance(value, str):
                    why = "an Info.plist text has no plural forms"
                if why:
                    problems.append(f"{language}: {key!r}: {why}")
                    continue
                path, current, translated = plist[language]
                current[key] = value
                translated.add(key)
                n += 1
                continue
            hits = [(path, data) for path, data in cats.items() if key in data.get("strings", {})]
            if not hits:
                unknown.append(f"{language}: {key!r} is in no catalog and no Info.plist")
                continue
            for path, data in hits:
                entry = data["strings"][key]
                sourced = data.get("sourceLanguage", source)
                english_subs = source_substitutions(entry, sourced)
                forms = subs.get(key, {})
                why = check_value(key, value, source_texts(entry, key, sourced)) or check_substitutions(value, forms, english_subs)
                if why:
                    problems.append(f"{language}: {key!r} ({target_of(path, root)}): {why}")
                    continue
                entry.setdefault("localizations", {})[language] = localization(value, forms, english_subs)
                n += 1
        for key in subs:
            if key not in values:
                problems.append(f"{language}: {key!r}: substitutions without the text that uses them")
        counts[language] = n

    if not args.check:
        for path, data in cats.items():
            text = dump_catalog(data)
            if path.read_text(encoding="utf-8") != text:
                path.write_text(text, encoding="utf-8")
                written.append(path)
        for language, (path, values, translated) in plist.items():
            if write_strings(path, language, ENGLISH_NAMES.get(language, language), source_entries, values, translated):
                written.append(path)

    for language, n in counts.items():
        print(f"{language}: {n} value(s) {'would be ' if args.check else ''}written")
    for path in written:
        print(f"wrote {path.relative_to(root)}")
    for line in unknown:
        print(f"skipped {line}", file=sys.stderr)
    for line in problems:
        print(f"refused {line}", file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
