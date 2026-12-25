# Tests gates.py: protected paths, number validation and both comparisons.
"""gates.py: what is refused and what only goes one way."""

import unittest

import gates


class GatesTest(unittest.TestCase):
    def test_protected_paths_and_renames(self):
        files = [
            {"filename": "scripts/quality/core/ratchet.py"},
            {"filename": "a.py", "previous_filename": "tools/ci/a.py"},
            {"filename": "tools/coverage/floors.json"},
            {"filename": "docs/.quality.toml"},
        ]
        self.assertEqual(gates.touched_rules(files), ["scripts/quality/core/ratchet.py", "tools/ci/a.py"])

    def test_the_wiring_is_protected_and_ordinary_files_are_not(self):
        wiring = [
            ".github/CODEOWNERS",
            "flake.nix",
            "nix/apps.nix",
            "nix/checks.nix",
            "nix/native-checks.nix",
            "nix/packages.nix",
            "nix/ui-env.nix",
            "nix/ui-fonts.nix",
            "nix/ui-node.nix",
            "nix/ui-path.nix",
            "packages/a/.clippy.toml",
            "packages/isla-files/clippy.toml",
        ]
        self.assertEqual(gates.touched_rules([{"filename": f} for f in wiring]), wiring)
        self.assertEqual(
            gates.touched_rules([{"filename": f} for f in ("flake.lock", "nix/greeter.nix", "a/clippy.toml.md")]), []
        )

    def test_a_repeated_key_is_refused(self):
        for text in ('{"a": 1, "a": 0}', '{"r": {"k": 1, "k": 9}}'):
            with self.assertRaisesRegex(ValueError, "twice", msg=text):
                gates._object(text, "it")

    def test_floors_must_be_finite_numbers(self):
        for bad in ('{"a": NaN}', '{"a": -Infinity}', '{"a": 1e999}', '{"a": true}', '{"a": "1"}', "[]", None):
            with self.assertRaises(ValueError, msg=bad):
                gates.parse_floors(bad)
        self.assertEqual(gates.parse_floors('{"a": 1.5}'), {"a": 1.5})

    def test_counts_must_be_non_negative_integers(self):
        for bad in ('{"r": {"k": NaN}}', '{"r": {"k": -1}}', '{"r": {"k": 1.0}}', '{"r": {"k": true}}', '{"r": 1}'):
            with self.assertRaises(ValueError, msg=bad):
                gates.parse_baseline(bad)

    def test_floors_only_go_up(self):
        base = {"a": 50.0, "b": 10.0}
        self.assertEqual(len(gates.lowered_floors(base, {"a": 49.9})), 2)
        self.assertEqual(gates.lowered_floors(base, {"a": 51.0, "b": 10.0, "c": 1.0}), [])
        self.assertEqual(len(gates.lowered_floors(base, {"a": float("nan"), "b": 10.0})), 1)

    def test_baseline_only_shrinks(self):
        base = {"size": {"x": 200, "y": 150}}
        self.assertEqual(len(gates.grown_baseline(base, {"size": {"x": 201, "z": 1}, "new": {"w": 1}})), 3)
        self.assertEqual(gates.grown_baseline(base, {"size": {"x": 100}}), [])
        self.assertEqual(len(gates.grown_baseline(base, {"size": {"x": float("nan")}})), 1)


if __name__ == "__main__":
    unittest.main()
