# Tests of the module pages: what a page lists, and the failures the check reports.
import tempfile
import unittest
from pathlib import Path

from core import repo as repo_model
from rules.pages import check, render

MARKS = "\n<!-- pages:start -->\n<!-- pages:end -->\n"
CONFIG = {"index": "INDEX.md", "pages": {"min_files": 3, "max_lines": 30, "containers": ["src"]}}
FILES = {
    "INDEX.md": f"# Index\n\nThe top.\n{MARKS}",
    "app/README.md": f"# App\n\nAn app. More about it.\n{MARKS}",
    "app/main.js": "/*\n * Starts the app\n * and stops it. Not listed.\n */\n",
    "app/src/deep/README.md": "# Deep\n\nA module inside a container.\n",
    "app/src/deep/inner.js": "// Secret of the deep module.\n",
    "app/small/one.js": "// One.\n",
    "big/a.js": "// A.\n",
    "big/b.js": "// B.\n",
    "big/c.js": "// C.\n",
}


class PagesTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.files = dict(FILES)

    def check(self, write: bool = False) -> list[str]:
        for name, text in self.files.items():
            (self.root / name).parent.mkdir(parents=True, exist_ok=True)
            (self.root / name).write_text(text, encoding="utf-8")
        sources = {name: "js" for name in self.files if name.endswith(".js")}
        repo = repo_model.Repo(self.root, CONFIG, sorted(self.files), sources, {}, [])
        failures = check.check(repo, write)
        self.files = {name: repo.text(name) for name in self.files}
        return failures

    def test_a_page_lists_only_its_children(self):
        self.check(write=True)
        index, app = self.files["INDEX.md"], self.files["app/README.md"]
        self.assertIn("- [`app/`](app/README.md): An app.\n", index)
        self.assertIn("- `big/`: no page yet.", index)
        self.assertNotIn("main.js", index)
        self.assertIn("- `main.js`: Starts the app and stops it.\n", app)
        self.assertIn("- [`src/deep/`](src/deep/README.md): A module inside a container.", app)
        self.assertNotIn("Secret", app)

    def test_a_small_folder_needs_a_sentence_which_is_kept(self):
        found = "\n".join(self.check(write=True))
        self.assertIn("app/README.md has a sentence still to write", found)
        self.write_sentence()
        self.files["app/new.js"] = "// New.\n"
        self.check(write=True)
        self.assertIn("- `small/`: One thing.\n", self.files["app/README.md"])
        self.assertIn("- `new.js`: New.\n", self.files["app/README.md"])

    def test_a_big_folder_without_a_page_fails(self):
        self.check(write=True)
        self.write_sentence()
        self.assertEqual(self.check(), ["pages: big is big enough to need a README.md"])

    def write_sentence(self) -> None:
        page = self.files["app/README.md"]
        self.files["app/README.md"] = page.replace(render.MISSING, "One thing.")

    def test_a_new_file_makes_the_page_stale(self):
        self.check(write=True)
        self.files["app/new.js"] = "// New.\n"
        self.assertIn("app/README.md is stale", "\n".join(self.check()))

    def test_broken_link_missing_sentence_and_length_fail(self):
        self.check(write=True)
        self.files["app/README.md"] += "[gone](gone.md)\n" + "text\n" * 30
        self.files["app/src/deep/README.md"] = "# Deep\n"
        found = "\n".join(self.check())
        self.assertIn("links to gone.md, which does not exist", found)
        self.assertIn("limit 30", found)
        self.assertIn("app/src/deep/README.md needs a", found)


if __name__ == "__main__":
    unittest.main()
