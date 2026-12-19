#!/usr/bin/env python3
"""Tests of l10n-export.py and l10n-merge.py on a copy of LocaleKit's catalog and the Info.plist texts.

    python3 -m unittest discover -s preview/scripts/tests -v
"""

import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent
PACKAGE = SCRIPTS.parent


def run(script, *args, check=True):
    result = subprocess.run([sys.executable, "-I", str(SCRIPTS / script), *args], capture_output=True, text=True)
    if check and result.returncode != 0:
        raise AssertionError(f"{script} {args}: {result.returncode}\n{result.stdout}\n{result.stderr}")
    return result


class L10nPipelineTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name) / "preview"
        (self.root / "bundle").mkdir(parents=True)
        shutil.copy(PACKAGE / "bundle" / "Info.plist", self.root / "bundle" / "Info.plist")
        shutil.copytree(PACKAGE / "bundle" / "Localization", self.root / "bundle" / "Localization")
        shutil.copytree(PACKAGE / "Sources" / "LocaleKit" / "Resources", self.root / "Sources" / "LocaleKit" / "Resources")
        self.catalog = self.root / "Sources" / "LocaleKit" / "Resources" / "Localizable.xcstrings"
        # The tree as it was before the translation phase: English and Turkish only, so that every test starts from a
        # language that is still to do (the package itself ships all 20 since 2026-12-18).
        data = json.loads(self.catalog.read_text(encoding="utf-8"))
        for entry in data["strings"].values():
            entry["localizations"] = {k: v for k, v in entry.get("localizations", {}).items() if k in ("en", "tr")}
        self.catalog.write_text(json.dumps(data, indent=2, ensure_ascii=False, separators=(",", " : "), sort_keys=True) + "\n", encoding="utf-8")
        for folder in (self.root / "bundle" / "Localization").iterdir():
            if folder.name not in ("en.lproj", "tr.lproj"):
                (folder / "InfoPlist.strings").unlink()
        run("l10n-merge.py", "--root", str(self.root))

    def tearDown(self):
        self.tmp.cleanup()

    def export(self, *args):
        return json.loads(run("l10n-export.py", "--root", str(self.root), *args).stdout)

    def write(self, name, data):
        path = Path(self.tmp.name) / name
        path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        return str(path)

    def test_export_has_comments_english_and_turkish(self):
        data = self.export()
        self.assertEqual(data["sourceLanguage"], "en")
        self.assertEqual(len(data["languages"]), 20)
        language = data["strings"]["Language"]
        self.assertEqual((language["en"], language["tr"], language["targets"]), ("Language", "Dil", ["LocaleKit"]))
        self.assertTrue(language["comment"])
        self.assertIn("de", language["missing"])
        self.assertNotIn("tr", language["missing"])
        plural = data["strings"]["%lld languages"]
        self.assertTrue(plural["plural"])
        self.assertEqual(plural["en"], {"one": "%lld language", "other": "%lld languages"})
        self.assertEqual(plural["tr"]["other"], "%lld dil")
        camera = data["infoPlist"]["NSCameraUsageDescription"]
        self.assertTrue(camera["en"].startswith("A command"))
        self.assertIn("kamera", camera["tr"])
        self.assertIn("de", camera["missing"])

    def test_template_merges_back(self):
        template = self.export("--template", "ru")
        self.assertEqual(set(template["strings"]["%lld languages"]), {"one", "few", "many", "other"})
        template["strings"]["Language"] = "Язык"
        template["strings"]["%lld languages"] = {"one": "%lld язык", "few": "%lld языка", "many": "%lld языков", "other": "%lld языка"}
        template["infoPlist"]["NSCameraUsageDescription"] = "Команда, запущенная в терминале, хочет получить доступ к камере."
        run("l10n-merge.py", "--root", str(self.root), self.write("ru-filled.json", template))

        catalog = json.loads(self.catalog.read_text(encoding="utf-8"))
        ru = catalog["strings"]["Language"]["localizations"]["ru"]
        self.assertEqual(ru, {"stringUnit": {"state": "translated", "value": "Язык"}})
        forms = catalog["strings"]["%lld languages"]["localizations"]["ru"]["variations"]["plural"]
        self.assertEqual(forms["few"]["stringUnit"]["value"], "%lld языка")
        # Blanks in the template are left alone, not written as empty.
        self.assertNotIn("ru", catalog["strings"]["System"]["localizations"])
        # Turkish is untouched.
        self.assertEqual(catalog["strings"]["Language"]["localizations"]["tr"]["stringUnit"]["value"], "Dil")

        strings = (self.root / "bundle" / "Localization" / "ru.lproj" / "InfoPlist.strings").read_text(encoding="utf-8")
        self.assertIn('"NSCameraUsageDescription" = "Команда, запущенная в терминале, хочет получить доступ к камере.";', strings)
        self.assertIn("8 of 9 still in English", strings)
        self.assertEqual(subprocess.run(["plutil", "-lint", "-s", str(self.root / "bundle" / "Localization" / "ru.lproj" / "InfoPlist.strings")]).returncode, 0)
        # The export now sees Russian as done for these keys.
        data = self.export()
        self.assertNotIn("ru", data["strings"]["Language"]["missing"])
        self.assertNotIn("ru", data["infoPlist"]["NSCameraUsageDescription"]["missing"])
        self.assertIn("ru", data["infoPlist"]["NSMicrophoneUsageDescription"]["missing"])

    def test_flat_file_named_by_language(self):
        path = self.write("de.json", {"General": "Allgemein", "System, %@": "System, %@", "NSMicrophoneUsageDescription": "Ein Befehl im Terminal möchte auf das \"Mikrofon\" zugreifen."})
        out = run("l10n-merge.py", "--root", str(self.root), path)
        self.assertIn("de: 3 value(s) written", out.stdout)
        catalog = json.loads(self.catalog.read_text(encoding="utf-8"))
        self.assertEqual(catalog["strings"]["General"]["localizations"]["de"]["stringUnit"]["value"], "Allgemein")
        strings = self.root / "bundle" / "Localization" / "de.lproj" / "InfoPlist.strings"
        values = json.loads(subprocess.run(["plutil", "-convert", "json", "-o", "-", str(strings)], capture_output=True, check=True).stdout)
        self.assertEqual(values["NSMicrophoneUsageDescription"], 'Ein Befehl im Terminal möchte auf das "Mikrofon" zugreifen.')
        # Running it again changes nothing.
        before = self.catalog.read_text(encoding="utf-8"), strings.read_text(encoding="utf-8")
        again = run("l10n-merge.py", "--root", str(self.root), path)
        self.assertNotIn("wrote", again.stdout)
        self.assertEqual(before, (self.catalog.read_text(encoding="utf-8"), strings.read_text(encoding="utf-8")))

    def test_wrong_arguments_are_refused(self):
        before = self.catalog.read_text(encoding="utf-8")
        path = self.write("fr.json", {"System, %@": "Système", "%lld languages": {"one": "%lld langue"}, "Language": "Langue"})
        result = run("l10n-merge.py", "--root", str(self.root), path, check=False)
        self.assertEqual(result.returncode, 1)
        self.assertIn("format specifiers", result.stderr)
        self.assertIn('need "other"', result.stderr)
        catalog = json.loads(self.catalog.read_text(encoding="utf-8"))
        # What was right is written, what was wrong is not.
        self.assertEqual(catalog["strings"]["Language"]["localizations"]["fr"]["stringUnit"]["value"], "Langue")
        self.assertNotIn("fr", catalog["strings"]["System, %@"]["localizations"])
        self.assertNotEqual(before, self.catalog.read_text(encoding="utf-8"))

    def test_check_writes_nothing_and_unknown_keys_are_named(self):
        before = self.catalog.read_text(encoding="utf-8")
        path = self.write("ja.json", {"Language": "言語", "Not a key": "x"})
        result = run("l10n-merge.py", "--root", str(self.root), "--check", path)
        self.assertIn("would be written", result.stdout)
        self.assertIn("'Not a key' is in no catalog", result.stderr)
        self.assertEqual(before, self.catalog.read_text(encoding="utf-8"))

    def test_a_language_that_is_not_shipped_is_refused(self):
        result = run("l10n-merge.py", "--root", str(self.root), self.write("fi.json", {"Language": "Kieli"}), check=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("not one of CFBundleLocalizations", result.stderr)

    def add_substitution_catalog(self):
        """A catalog with one key whose English uses a substitution, as AgentPanelKit's "%@ in %lld days"."""
        source = json.loads((PACKAGE / "Sources" / "AgentPanelKit" / "Resources" / "Localizable.xcstrings").read_text(encoding="utf-8"))
        entry = source["strings"]["%@ in %lld days"]
        entry["localizations"] = {k: v for k, v in entry["localizations"].items() if k in ("en", "tr")}
        path = self.root / "Sources" / "PlayKit" / "Resources" / "Localizable.xcstrings"
        path.parent.mkdir(parents=True)
        path.write_text(json.dumps({"sourceLanguage": "en", "strings": {"%@ in %lld days": entry}, "version": "1.0"}), encoding="utf-8")
        return path

    def test_substitutions_are_exported_and_merged(self):
        path = self.add_substitution_catalog()
        data = self.export()
        self.assertEqual(data["strings"]["%@ in %lld days"]["substitutions"]["en"]["days"], {"one": "%arg day", "other": "%arg days"})
        template = self.export("--template", "ru")
        self.assertEqual(template["substitutions"]["%@ in %lld days"], {"days": {"one": "", "few": "", "many": "", "other": ""}})

        # The text alone, without the forms, would show "%#@days@": refused.
        refused = run("l10n-merge.py", "--root", str(self.root), self.write("de.json", {"%@ in %lld days": "%1$@ in %#@days@"}), check=False)
        self.assertEqual(refused.returncode, 1)
        self.assertIn('needs its plural forms under "substitutions"', refused.stderr)
        wrong = {"%@ in %lld days": "%1$@ in %#@tage@", "substitutions": {"%@ in %lld days": {"tage": {"other": "%arg Tagen"}}}}
        self.assertIn("differ from the English ['days']", run("l10n-merge.py", "--root", str(self.root), self.write("de.json", wrong), check=False).stderr)

        template["strings"]["%@ in %lld days"] = "%1$@ за %#@days@"
        template["substitutions"]["%@ in %lld days"]["days"] = {"one": "%arg день", "few": "%arg дня", "many": "%arg дней", "other": "%arg дня"}
        filled = self.write("ru.json", template)
        run("l10n-merge.py", "--root", str(self.root), filled)
        ru = json.loads(path.read_text(encoding="utf-8"))["strings"]["%@ in %lld days"]["localizations"]["ru"]
        self.assertEqual(ru["stringUnit"]["value"], "%1$@ за %#@days@")
        days = ru["substitutions"]["days"]
        self.assertEqual((days["argNum"], days["formatSpecifier"]), (2, "lld"))
        self.assertEqual(days["variations"]["plural"]["many"]["stringUnit"]["value"], "%arg дней")
        self.assertNotIn("wrote", run("l10n-merge.py", "--root", str(self.root), filled).stdout)
        self.assertNotIn("ru", self.export()["strings"]["%@ in %lld days"]["missing"])
        self.assertEqual(self.export("--template", "ru")["substitutions"]["%@ in %lld days"]["days"]["few"], "%arg дня")

    def test_the_tree_is_already_as_merge_writes_it(self):
        # The checked-in catalog and Info.plist texts are in the merge script's own layout.
        result = run("l10n-merge.py", "--root", str(self.root))
        self.assertNotIn("wrote", result.stdout)


class ScanTests(unittest.TestCase):
    """The scanner on this package: every demo, also those added later, counts as dev-only, never as a shipped module."""

    def test_every_demo_is_dev_only(self):
        summary = run("l10n-scan.py", "--root", str(PACKAGE), "--summary").stdout
        table, _, dev = summary.partition("dev-only")
        demos = sorted(p.name for p in (PACKAGE / "Sources").iterdir() if p.name.endswith("-demo"))
        self.assertIn("tools-demo", demos)
        for demo in demos:
            self.assertNotIn(f"\n{demo} ", table, demo)
        # The smart paths' bench is no demo by name, but the app does not link it either.
        self.assertNotIn("\nSmartBench ", table)

    def test_log_closures_are_not_listed(self):
        """`onLog?(…)` and `log?(…)` are log lines like `Log.life(…)`; text in a view still is listed."""
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "Sources" / "PlayKit"
            source.mkdir(parents=True)
            (source / "Play.swift").write_text(
                "func go(onLog: ((String) -> Void)?, log: ((String) -> Void)?, now: Bool) {\n"
                '    onLog?("play: interrupted\\(now ? " at once" : "")")\n'
                '    log?("card: ready in a moment")\n'
                '    show(Text("Hello there"))\n'
                "}\n",
                encoding="utf-8",
            )
            listed = run("l10n-scan.py", "--root", tmp).stdout
        self.assertIn("Hello there", listed)
        for line in ("play: interrupted", "at once", "card: ready"):
            self.assertNotIn(line, listed)


if __name__ == "__main__":
    unittest.main()
