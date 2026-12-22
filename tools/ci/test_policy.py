# Tests policy.py: what counts as loosening a gate, and what the label allows.
"""policy.py: floors and baseline against the base, the title and the label."""

import contextlib
import io
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

import policy


def pull(title="ci(a): b", *labels):
    return {"title": title, "labels": [{"name": name} for name in labels]}


class PolicyTest(unittest.TestCase):
    def test_floors_only_go_up(self):
        base = {"a": 50.0, "b": 10.0}
        self.assertEqual(len(policy.lowered_floors(base, {"a": 49.9})), 2)
        self.assertEqual(policy.lowered_floors(base, {"a": 51.0, "b": 10.0, "c": 1.0}), [])

    def test_baseline_only_shrinks(self):
        base = {"size": {"x": 200, "y": 150}}
        self.assertEqual(len(policy.grown_baseline(base, {"size": {"x": 201, "z": 1}, "new": {"w": 1}})), 3)
        self.assertEqual(policy.grown_baseline(base, {"size": {"x": 100}}), [])

    def test_label_allows_loosening_but_not_a_bad_title(self):
        base, head = ({"a": 1.0}, {}), ({}, {})
        self.assertEqual(len(policy.verdict(pull(), base, head)), 1)
        self.assertEqual(policy.verdict(pull("ci(a): b", "gate-change"), base, head), [])
        self.assertEqual(len(policy.verdict(pull("Bad", "gate-change"), base, head)), 2)

    def test_reads_the_base_from_git(self):
        with tempfile.TemporaryDirectory() as folder, contextlib.chdir(folder):
            git = ["git", "-c", "user.name=t", "-c", "user.email=t@localhost", "-c", "commit.gpgsign=false"]
            subprocess.run([*git, "init", "-q"], check=True)
            Path("quality-baseline.json").write_text(json.dumps({"size": {"x": 1}}))
            subprocess.run([*git, "add", "-A"], check=True)
            subprocess.run([*git, "commit", "-qm", "x"], check=True, env={**os.environ, "HOME": folder})
            Path("pr.json").write_text(json.dumps(pull()))
            Path("quality-baseline.json").write_text(json.dumps({"size": {"x": 2}}))
            with contextlib.redirect_stdout(io.StringIO()) as out:
                self.assertEqual(policy.main(["pr.json", "HEAD"]), 1)
            self.assertIn("raised 1 -> 2", out.getvalue())


if __name__ == "__main__":
    unittest.main()
