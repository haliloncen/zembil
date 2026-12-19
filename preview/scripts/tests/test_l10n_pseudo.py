#!/usr/bin/env python3
"""Tests of l10n-pseudo.py: placeholders survive, the text grows, and a catalog compiles into a bundle-shaped folder.

    python3 -m unittest discover -s preview/scripts/tests -v
"""

import importlib.util
import json
import plistlib
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("pseudo", SCRIPTS / "l10n-pseudo.py")
pseudo = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pseudo)


class PseudoTests(unittest.TestCase):
    def test_placeholders_stay_and_text_grows(self):
        for text in ["Opened %@ ago", "%lld more panes", "%1$@ in %#@days@", "%arg hours", "CPU · %lld cores"]:
            out = pseudo.stretch(text, 1.4)
            self.assertEqual(re.findall(pseudo.PLACEHOLDER, out), re.findall(pseudo.PLACEHOLDER, text), text)
            visible = len(pseudo.PLACEHOLDER.sub("", text))
            self.assertGreaterEqual(len(pseudo.PLACEHOLDER.sub("", out)), round(visible * 1.4), text)

    def test_a_catalog_compiles_with_its_plurals(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "preview"
            resources = root / "Sources" / "DemoKit" / "Resources"
            resources.mkdir(parents=True)
            plural = {"variations": {"plural": {"one": {"stringUnit": {"state": "translated", "value": "%lld pane"}},
                                                "other": {"stringUnit": {"state": "translated", "value": "%lld panes"}}}}}
            catalog = {"sourceLanguage": "en", "version": "1.0", "strings": {
                "Close": {"comment": "x", "localizations": {"tr": {"stringUnit": {"state": "translated", "value": "Kapat"}}}},
                "%lld panes": {"comment": "x", "localizations": {"en": plural}},
            }}
            (resources / "Localizable.xcstrings").write_text(json.dumps(catalog))
            out = Path(tmp) / "out"
            subprocess.run([sys.executable, "-I", str(SCRIPTS / "l10n-pseudo.py"), "--root", str(root), "--out", str(out)], check=True, capture_output=True)
            lproj = out / "preview_DemoKit.bundle" / "en.lproj"
            with open(lproj / "Localizable.strings", "rb") as f:
                strings = plistlib.load(f)
            self.assertTrue(strings["Close"].startswith("⟦Çlöšé"))
            with open(lproj / "Localizable.stringsdict", "rb") as f:
                forms = plistlib.load(f)["%lld panes"]
            self.assertIn("%lld", json.dumps(forms, ensure_ascii=False))


if __name__ == "__main__":
    unittest.main()
