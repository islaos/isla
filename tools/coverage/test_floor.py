# Tests floor.py: the lcov reader, the comparison and the upward only update.
"""floor.py: the lcov reader, the comparison and the upward only update."""

import json
import tempfile
import unittest
from pathlib import Path

import floor


class FloorTest(unittest.TestCase):
    def test_lcov_percent_sums_records_and_rounds_down(self):
        text = "SF:a\nLF:2\nLH:1\nend_of_record\nSF:b\nLF:1\nLH:1\n"
        self.assertEqual(floor.lcov_percent(text), 66.6)
        self.assertIsNone(floor.lcov_percent("SF:a\n"))

    def test_compare_flags_drops_and_gaps(self):
        rows = floor.compare({"a": 50.0, "b": 49.9, "c": 1.0}, {"a": 50.0, "b": 50.0, "d": 2.0})
        self.assertEqual([r[3] for r in rows], ["ok", "dropped", "no floor", "no data"])

    def test_tolerance_is_per_component(self):
        rows = floor.compare({"isla-files": 49.8, "b": 49.8}, {"isla-files": 50.0, "b": 50.0})
        self.assertEqual([r[3] for r in rows], ["dropped", "ok"])

    def test_raised_never_lowers(self):
        self.assertEqual(floor.raised({"a": 40.0, "b": 60.0}, {"a": 50.0}), {"a": 50.0, "b": 60.0})

    def test_main_fails_on_drop_and_update_keeps_floor(self):
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "a.info").write_text("LF:10\nLH:4\n")
            floors = Path(tmp) / "floors.json"
            floors.write_text('{"a": 50.0}')
            self.assertEqual(floor.main(["--data", tmp, "--floors", str(floors), "--update"]), 1)
            self.assertEqual(json.loads(floors.read_text()), {"a": 50.0})

    def test_a_repeated_floor_is_refused(self):
        with self.assertRaisesRegex(ValueError, "twice"):
            floor.load_floors('{"a": 90, "a": 0}')

    def test_floors_must_be_finite_numbers(self):
        for bad in ('{"a": NaN}', '{"a": Infinity}', '{"a": 1e999}', '{"a": true}'):
            with self.assertRaises(ValueError, msg=bad):
                floor.load_floors(bad)


if __name__ == "__main__":
    unittest.main()
