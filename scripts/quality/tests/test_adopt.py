# End to end: a language added to the config brings its debt into the baseline once.
import tempfile
import unittest
from pathlib import Path

from tests.test_end_to_end import CONFIG, Repo, qml


class AdoptTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.repo = Repo(Path(tmp.name))
        self.repo.write("Big.qml", qml(14))
        self.repo.run("--init-baseline")

    def test_a_new_language_is_adopted_once(self):
        config = CONFIG.replace('"shell"]', '"shell", "cpp"]')
        self.repo.write(".quality.toml", config)
        self.repo.write("big.cpp", "// A big file.\n" + "".join(f"int v{i};\n" for i in range(12)))
        self.assertIn("big.cpp = 12", self.repo.run()[1])
        self.assertEqual(self.repo.run("--adopt", "cpp")[0], 0)
        self.assertEqual(self.repo.run()[0], 0)
        self.assertEqual(self.repo.run("--adopt", "cpp")[0], 1)


if __name__ == "__main__":
    unittest.main()
