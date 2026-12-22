# Tests unloaded.py: a file the tests never load counts as unrun.
"""unloaded.py: listed files are kept as they are, the others add unhit lines."""

import unittest

from floor import lcov_percent
from unloaded import with_unloaded

REPORT = "SF:a.mjs\nLH:3\nLF:3\nend_of_record\n"


class UnloadedTest(unittest.TestCase):
    def test_unloaded_file_lowers_the_total(self):
        out = with_unloaded(REPORT, {"a.mjs": "1\n2\n3\n", "b.mjs": "1\n"})
        self.assertIn("SF:b.mjs\nLH:0\nLF:1\n", out)
        self.assertEqual(lcov_percent(out), 75.0)

    def test_loaded_file_is_not_counted_twice(self):
        self.assertEqual(with_unloaded(REPORT, {"a.mjs": "1\n"}), REPORT)


if __name__ == "__main__":
    unittest.main()
