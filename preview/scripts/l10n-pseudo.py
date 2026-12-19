#!/usr/bin/env python3
"""Writes a pseudo-localisation of the package's string catalogs: English made about 40 % longer and accented, with every
placeholder kept, compiled as `<out>/preview_<Target>.bundle/en.lproj`. Tests and offscreen pictures read it through
`LanguageScope.folder` to see what a long language does to the layout (docs/v2/i18n.md, "Tests in a language").

    preview/scripts/l10n-pseudo.py --out /tmp/pseudo [--targets NotchKit PanelKit …] [--stretch 1.4]
"""

import argparse
import copy
import json
import re
import subprocess
import tempfile
from pathlib import Path

ACCENTS = str.maketrans("aeiouAEIOUcnsyCNSY", "àéîöûÀÉÎÖÛçñšýÇÑŠÝ")
PLACEHOLDER = re.compile(r"%(?:\d+\$)?#@\w+@|%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?(?:ll|l|h|hh|q|z|t|j|L)?[@dDiuUxXoOfeEgGcCsSpaA]|%arg|%%")


def stretch(text, factor):
    """Accents the letters outside placeholders and pads to `factor` times the length."""
    out, last = [], 0
    for m in PLACEHOLDER.finditer(text):
        out.append(text[last:m.start()].translate(ACCENTS))
        out.append(m.group(0))
        last = m.end()
    out.append(text[last:].translate(ACCENTS))
    body = "".join(out)
    visible = len(PLACEHOLDER.sub("", text))
    pad = max(0, round(visible * factor) - visible - 2)
    return "⟦" + body + "~" * pad + "⟧"


def walk(node, factor):
    if isinstance(node, dict):
        for key, value in node.items():
            if key == "stringUnit":
                value["value"] = stretch(value["value"], factor)
            else:
                walk(value, factor)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", default=str(Path(__file__).resolve().parent.parent))
    parser.add_argument("--out", required=True)
    parser.add_argument("--targets", nargs="*")
    parser.add_argument("--stretch", type=float, default=1.4)
    args = parser.parse_args()
    root, out = Path(args.root), Path(args.out)
    for catalog in sorted((root / "Sources").glob("*/Resources/Localizable.xcstrings")):
        target = catalog.parent.parent.name
        if args.targets and target not in args.targets:
            continue
        data = json.loads(catalog.read_text())
        for key, entry in data["strings"].items():
            english = copy.deepcopy(entry.get("localizations", {}).get("en") or {"stringUnit": {"state": "translated", "value": key}})
            walk(english, args.stretch)
            entry["localizations"] = {"en": english}
        with tempfile.TemporaryDirectory() as tmp:
            pseudo = Path(tmp) / "Localizable.xcstrings"
            pseudo.write_text(json.dumps(data, ensure_ascii=False, indent=2))
            bundle = out / f"preview_{target}.bundle"
            bundle.mkdir(parents=True, exist_ok=True)
            subprocess.run(["xcrun", "xcstringstool", "compile", str(pseudo), "--output-directory", str(bundle), "--language", "en"], check=True)
        print(f"{target}: {len(data['strings'])} strings → {bundle}/en.lproj")


if __name__ == "__main__":
    main()
