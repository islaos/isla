# Tests of the ratchet: what counts as worse, better, new or stray, and that shrinking never adds.
import unittest

from core import ratchet

BASE = {"file-size": {"a.qml": 300, "b.qml": 200}}


class RegressionTests(unittest.TestCase):
    def test_growth_of_a_baselined_file_fails(self):
        found = ratchet.regressions({"file-size": {"a.qml": 301, "b.qml": 200}}, BASE)
        self.assertEqual(found, ["file-size: a.qml worsened 300 -> 301"])

    def test_new_file_over_the_limit_fails(self):
        found = ratchet.regressions({"file-size": {"c.qml": 121}}, BASE)
        self.assertEqual(found, ["file-size: c.qml = 121 (new violation)"])

    def test_equal_or_smaller_passes(self):
        self.assertEqual(ratchet.regressions({"file-size": {"a.qml": 300, "b.qml": 150}}, BASE), [])

    def test_unknown_rule_fails_every_entry(self):
        found = ratchet.regressions({"params": {"x.js:f": 9}}, BASE)
        self.assertEqual(found, ["params: x.js:f = 9 (new violation)"])


class ImprovementTests(unittest.TestCase):
    def test_fixed_entry_asks_for_an_update(self):
        found = ratchet.improvements({"file-size": {"a.qml": 300}}, BASE)
        self.assertEqual(len(found), 1)
        self.assertIn("b.qml improved (fixed)", found[0])

    def test_lowered_entry_asks_for_an_update(self):
        found = ratchet.improvements({"file-size": {"a.qml": 250, "b.qml": 200}}, BASE)
        self.assertIn("a.qml improved (300 -> 250)", found[0])

    def test_unchanged_is_quiet(self):
        self.assertEqual(ratchet.improvements({"file-size": {"a.qml": 300, "b.qml": 200}}, BASE), [])


class AdoptTests(unittest.TestCase):
    def test_only_the_adopted_files_enter(self):
        current = {
            "file-size": {"a.qml": 300, "c.cpp": 150, "d.qml": 130},
            "complexity": {"c.cpp:A::f": 20},
            "params": {},
        }
        self.assertEqual(
            ratchet.adopt(current, BASE, {"c.cpp"}),
            {"file-size": {"a.qml": 300, "b.qml": 200, "c.cpp": 150}, "complexity": {"c.cpp:A::f": 20}},
        )

    def test_a_language_is_adopted_once(self):
        with self.assertRaises(ValueError):
            ratchet.adopt({"file-size": {"a.qml": 400}}, BASE, {"a.qml"})


class ParseTests(unittest.TestCase):
    def test_bad_baselines_are_refused(self):
        bad = [
            '{"r": {"k": NaN}}',
            '{"r": {"k": Infinity}}',
            '{"r": {"k": 1.5}}',
            '{"r": {"k": -1}}',
            '{"r": {"k": true}}',
            '{"r": {"k": "1"}}',
            '{"r": 1}',
            "[]",
            "{",
        ]
        for text in bad:
            with self.assertRaises(ValueError, msg=text):
                ratchet.parse(text)
        self.assertEqual(ratchet.parse('{"r": {"k": 0}}'), {"r": {"k": 0}})

    def test_a_repeated_key_is_refused(self):
        for text in ('{"r": {}, "r": {}}', '{"r": {"k": 1, "k": 9}}'):
            with self.assertRaisesRegex(ValueError, "twice", msg=text):
                ratchet.parse(text)


class ShrinkTests(unittest.TestCase):
    def test_shrink_lowers_and_drops(self):
        shrunk = ratchet.shrink({"file-size": {"a.qml": 250}}, BASE)
        self.assertEqual(shrunk, {"file-size": {"a.qml": 250}})

    def test_shrink_never_adds_or_raises(self):
        shrunk = ratchet.shrink({"file-size": {"a.qml": 999, "new.qml": 500, "b.qml": 200}}, BASE)
        self.assertEqual(shrunk, BASE)

    def test_stray_rule_is_reported_only_when_it_holds_entries(self):
        base = {"gone": {"a": 1}, "empty": {}}
        self.assertEqual(len(ratchet.stray_rules(base, {"file-size"})), 1)


if __name__ == "__main__":
    unittest.main()
