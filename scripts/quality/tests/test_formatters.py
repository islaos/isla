# Tests of the formatter adapters: what clang-format's report turns into.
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


if __name__ == "__main__":
    unittest.main()
