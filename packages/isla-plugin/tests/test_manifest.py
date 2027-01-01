# The manifest's rules.
import json
from pathlib import Path

from islaplugin.model import contributes, manifest

from .support import MANIFEST, Sandboxed

GLANCE = {"glances": [{"id": "main", "file": "Main.qml"}]}
SCHEMA = Path(__file__).parents[3] / "docs/plugins/plugin.schema.json"


class ManifestTest(Sandboxed):
    def problems(self, files=(), **changes):
        return manifest.load(self.plugin(files=files, **changes))[1]

    def test_minimal_and_full(self):
        self.assertEqual(
            self.problems(
                files=[("Main.qml", "")], contributes=GLANCE, helper=["python3", "h.py"], permissions=["network"]
            ),
            [],
        )

    def test_ids(self):
        for good in ("demo", "my-plugin", "org.example.demo"):
            self.assertTrue(manifest.is_id(good), good)
        for bad in ("", "../x", "a/b", "A", "-a", "a..b", ".a", "a" * 65, None):
            self.assertFalse(manifest.is_id(bad), bad)

    def test_bad_values(self):
        found = self.problems(apiVersion=2, version="one", name="a\nb", extra=1)
        for word in ("apiVersion", "version", "name", "extra"):
            self.assertTrue(any(word in line for line in found), word)

    def test_files_must_exist_inside(self):
        for file in ("Main.qml", "../Main.qml", "/etc/Main.qml", "main.qml"):
            with self.subTest(file):
                folder = f"p{abs(hash(file))}"
                path = self.plugin(folder, contributes={"glances": [{"id": "m", "file": file}]})
                self.assertTrue(manifest.load(path)[1])

    def test_helper_program_stays_inside(self):
        for argv in (["/bin/sh"], ["../x"], [], "sh", ["./missing"]):
            with self.subTest(str(argv)):
                path = self.plugin(f"h{abs(hash(str(argv)))}", helper=argv)
                self.assertTrue(manifest.load(path)[1])

    def test_unreadable(self):
        path = self.plugin()
        (path / "plugin.json").write_text("{", encoding="utf-8")
        self.assertIn("cannot be read", manifest.load(path)[1][0])

    def test_schema_agrees(self):
        schema = json.loads(SCHEMA.read_text(encoding="utf-8"))
        self.assertEqual(set(schema["properties"]), manifest.KEYS)
        self.assertEqual(schema["properties"]["id"]["pattern"], manifest.ID.pattern)
        self.assertEqual(schema["properties"]["apiVersion"]["const"], manifest.API_VERSION)
        self.assertEqual(set(schema["required"]), set(MANIFEST))
        kinds = set(schema["properties"]["contributes"]["properties"])
        self.assertEqual(kinds, {*contributes.KINDS, "settings"})

    def test_numbers_qml_cannot_parse(self):
        for index, text in enumerate(("NaN", "Infinity", "-Infinity", "1e999", "1" + "0" * 400)):
            for field in ("default", "min", "max", "step"):
                spec = {"key": "n", "type": "number", "label": "N", "default": 1, field: 7777}
                path = self.plugin(f"src/{index}-{field}", contributes={"settings": [spec]})
                file = path / "plugin.json"
                file.write_text(file.read_text().replace("7777", text))
                self.assertTrue(manifest.load(path)[1], (text, field))

    def test_deep_nesting_is_a_problem_not_a_crash(self):
        path = self.plugin()
        (path / "plugin.json").write_text("[" * 60000)
        self.assertTrue(manifest.load(path)[1])
