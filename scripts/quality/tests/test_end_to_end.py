# End to end: the checker on a throwaway git repo, proving the ratchet fails on growth and on new violations.
import contextlib
import io
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

import main
from core import ratchet

CONFIG = """languages = ["qml", "jsx", "shell"]
linters = []
baseline = "quality-baseline.json"
index = "INDEX.md"
[limits]
code_lines = 10
function_lines = 5
complexity = 3
max_params = 2
[[pattern]]
name = "no-dash"
regex = '[\\u2013\\u2014]'
reason = "no dashes"
"""


def qml(lines: int) -> str:
    body = "\n".join(f"    property int p{i}: {i}" for i in range(lines - 2))
    return f"// A file of a chosen size.\nItem {{\n{body}\n}}\n"


class Repo:
    """A temporary git repo with a config, run through main.main."""

    def __init__(self, root: Path):
        self.root = root
        subprocess.run(["git", "init", "-q"], cwd=root, check=True)
        self.write(".quality.toml", CONFIG)
        self.write("INDEX.md", "")

    def write(self, name: str, text: str) -> None:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def run(self, *args: str) -> tuple[int, str]:
        """Exit code and stderr of one checker run, with INDEX.md regenerated first."""
        err = io.StringIO()
        cwd = Path.cwd()
        os.chdir(self.root)
        try:
            with contextlib.redirect_stderr(err), contextlib.redirect_stdout(io.StringIO()):
                main.main(["--fast", "--write-index"])
                err.truncate(0)
                err.seek(0)
                code = main.main(["--fast", *args])
        finally:
            os.chdir(cwd)
        return code, err.getvalue()


class EndToEndTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.repo = Repo(Path(self._tmp.name))

    def baselined(self) -> None:
        self.repo.write("Big.qml", qml(14))
        self.assertEqual(self.repo.run("--init-baseline")[0], 0)
        self.assertEqual(self.repo.run()[0], 0)

    def test_new_oversized_file_fails(self):
        self.repo.write("Big.qml", qml(14))
        code, err = self.repo.run()
        self.assertEqual(code, 1)
        self.assertIn("file-size: Big.qml", err)

    def test_baselined_file_may_stay_but_not_grow(self):
        self.baselined()
        self.repo.write("Big.qml", qml(15))
        code, err = self.repo.run()
        self.assertEqual(code, 1)
        self.assertIn("Big.qml worsened", err)

    def test_baselined_file_that_shrinks_must_be_rebaselined(self):
        self.baselined()
        self.repo.write("Big.qml", qml(12))
        self.assertIn("improved", self.repo.run()[1])
        self.assertEqual(self.repo.run("--update-baseline")[0], 0)
        self.assertEqual(self.repo.run()[0], 0)
        self.assertEqual(ratchet.load(self.repo.root / "quality-baseline.json")["file-size"], {"Big.qml": 12})

    def test_update_baseline_refuses_to_raise(self):
        self.baselined()
        self.repo.write("Big.qml", qml(16))
        self.assertEqual(self.repo.run("--update-baseline")[0], 1)

    def test_small_file_passes(self):
        self.repo.write("Small.qml", qml(6))
        self.assertEqual(self.repo.run()[0], 0)

    def test_dash_character_fails(self):
        self.repo.write("notes.sh", "# A note " + chr(0x2014) + " with a dash.\necho hi\n")
        code, err = self.repo.run()
        self.assertEqual(code, 1)
        self.assertIn("no-dash: notes.sh", err)

    def test_long_function_and_parameters_fail(self):
        body = "\n".join(f"    var v{i} = {i}" for i in range(7))
        self.repo.write("Tool.qml", f"// A tool.\nItem {{\n    function f(a, b, c) {{\n{body}\n    }}\n}}\n")
        err = self.repo.run()[1]
        self.assertIn("function-size: Tool.qml:f", err)
        self.assertIn("params: Tool.qml:f = 3", err)


if __name__ == "__main__":
    unittest.main()
