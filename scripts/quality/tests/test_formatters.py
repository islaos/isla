# Tests of the formatter adapters: what clang-format's report and qmlformat's copies turn into.
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from core import repo as repo_model
from linters import formatters

REPORT = """a.cpp:3:7: warning: code should be clang-formatted [-Wclang-format-violations]
    3 |     int a;
a.cpp:9:1: warning: code should be clang-formatted [-Wclang-format-violations]
b.frag:1:1: warning: code should be clang-formatted [-Wclang-format-violations]
"""


class ClangFormatTests(unittest.TestCase):
    def counts(self, sources: dict[str, str]) -> dict[str, int]:
        repo = repo_model.Repo(Path("."), {}, sorted(sources), sources, {}, [])
        with mock.patch.object(formatters, "run_tool", return_value=REPORT) as tool:
            found = dict(formatters.clang_format(repo))
        self.asked = tool.call_args and tool.call_args.args[1]
        return found

    def test_a_file_counts_once_however_many_lines_change(self):
        found = self.counts({"a.cpp": "cpp", "b.frag": "glsl", "c.qml": "qml"})
        self.assertEqual(found, {"a.cpp": 1, "b.frag": 1})
        self.assertEqual(self.asked, ["clang-format", "--dry-run", "a.cpp", "b.frag"])

    def test_nothing_to_format_runs_nothing(self):
        self.assertEqual(self.counts({"c.qml": "qml"}), {})
        self.assertIsNone(self.asked)


class QmlFormatTests(unittest.TestCase):
    def test_only_changed_files_count_and_the_originals_stay(self):
        def tidy(_repo, argv):
            for path in map(Path, argv[argv.index("--inplace") + 1 :]):
                path.write_text(path.read_text(encoding="utf-8").replace("  ", " "), encoding="utf-8")

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "ui").mkdir()
            (root / "ui/Loose.qml").write_text("Item  {}\n", encoding="utf-8")
            (root / "Tidy.qml").write_text("Item {}\n", encoding="utf-8")
            sources = {"ui/Loose.qml": "qml", "Tidy.qml": "qml"}
            repo = repo_model.Repo(root, {}, sorted(sources), sources, {}, [])
            with mock.patch.object(formatters, "run_tool", side_effect=tidy):
                self.assertEqual(dict(formatters.qmlformat(repo)), {"ui/Loose.qml": 1})
            self.assertEqual((root / "ui/Loose.qml").read_text(encoding="utf-8"), "Item  {}\n")


if __name__ == "__main__":
    unittest.main()
