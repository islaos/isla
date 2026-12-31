# A plugin's i18n folder: what `check` refuses and what the listing gives the shell.
import json
from pathlib import Path

from islaplugin.store import discover
from islaplugin.tools import check

from ..support import Sandboxed

HELLO = Path(__file__).resolve().parents[4] / "examples/plugins/hello"


class PluginTextsTest(Sandboxed):
    def texts(self, folder, **languages):
        (folder / "i18n").mkdir(exist_ok=True)
        for name, content in languages.items():
            (folder / "i18n" / f"{name.replace('_', '-')}.json").write_text(json.dumps(content))

    def test_the_example_passes(self):
        self.assertEqual(check.check(HELLO), [])

    def test_a_key_the_code_asks_for_must_exist(self):
        folder = self.plugin(files=[("A.qml", 'x: plugin?.tr("title") ?? ""\ny: plugin.tr("gone", 2)')])
        self.assertIn('A.qml: there is no i18n/ with "title"', check.check(folder))
        self.texts(folder, en={"title": "Hi"})
        self.assertEqual(check.check(folder), ['A.qml: "gone" is not in i18n'])

    def test_languages_must_match_and_manifest_keys_exist(self):
        folder = self.plugin()
        self.texts(folder, en={"title": "Hi"}, pt_BR={})
        self.assertEqual(check.check(folder), ['i18n: pt-BR: "title" is missing'])
        self.texts(folder, en={"manifest.nome": "Hi"}, pt_BR={"manifest.nome": "Oi"})
        self.assertEqual(check.check(folder), ['i18n: "manifest.nome" names nothing in plugin.json'])

    def test_the_listing_has_the_texts_or_the_reason(self):
        folder = self.plugin("config/isla/plugins/demo")
        self.assertEqual(discover.get("demo")["texts"], {})
        self.texts(folder, en={"title": "Hi", "@title": "The head"})
        self.assertEqual(discover.get("demo")["texts"], {"en": {"title": "Hi"}})
        (folder / "i18n" / "en.json").write_text("{")
        self.assertIn("i18n: en.json", discover.get("demo")["error"])

    def test_a_hostile_folder_breaks_only_its_plugin(self):
        folder = self.plugin("config/isla/plugins/demo")
        self.texts(folder, en={"title": "Hi"})
        english, outside = folder / "i18n" / "en.json", self.root / "outside.json"
        outside.write_text('{"title": "Hi"}')
        english.write_text('{"a":' * 40000 + "1" + "}" * 40000)
        self.assertIn("i18n: en", discover.get("demo")["error"])
        english.write_text('"' + "x" * 262145 + '"')
        self.assertIn("over 262144 bytes", discover.get("demo")["error"])
        english.unlink()
        english.symlink_to(outside)
        self.assertIn("leaves the folder", discover.get("demo")["error"])
        self.assertEqual(check.check(folder), ["i18n/en.json: leaves the folder or is a special file"])
