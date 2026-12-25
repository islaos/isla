# Tests policy.py: the label, the title, and unreadable data failing.
"""policy.py: what the label allows and what it never does."""

import contextlib
import io
import unittest
from unittest import mock

import policy


def data(title="ci(a): b", labels=(), files=(), base=("{}", "{}"), head=("{}", "{}"), into="main"):
    target = {"ref": into, "repo": {"default_branch": "main"}}
    pull = {"title": title, "labels": [{"name": name} for name in labels], "base": target}
    return {"pull": pull, "files": [{"filename": f} for f in files], "base": list(base), "head": list(head)}


def judged(**parts):
    answered = mock.patch("pull.from_environment", return_value=data(**parts))
    with answered, contextlib.redirect_stdout(io.StringIO()) as out:
        return policy.main(), out.getvalue()


class PolicyTest(unittest.TestCase):
    def test_clean_pull_request_passes(self):
        self.assertEqual(judged(files=["a.rs"]), (0, "policy: ok\n"))

    def test_loosening_needs_the_label(self):
        loose = {"files": [".quality.toml"], "base": ('{"a": 1}', "{}"), "head": ("{}", '{"r": {"k": 1}}')}
        self.assertEqual(len(judged(**loose)[1].splitlines()), 3)
        self.assertEqual(judged(labels=["gate-change"], **loose)[0], 0)

    def test_the_label_lists_what_it_excuses(self):
        code, out = judged(labels=["gate-change"], files=["flake.nix"], base=('{"a": 1}', "{}"))
        self.assertEqual(code, 0)
        self.assertEqual(
            out,
            "excused by gate-change: flake.nix changed\nexcused by gate-change: coverage floor a removed\npolicy: ok\n",
        )

    def test_only_the_default_branch_is_judged(self):
        code, out = judged(into="other", labels=["gate-change"])
        self.assertEqual((code, out), (1, "policy: the base is other, not the default branch\n"))

    def test_pull_request_data_cannot_start_a_log_line(self):
        head = ("{}", '{"r": {"\\n::error::x": 1}}')
        for labels, prefix in ((["gate-change"], "excused by gate-change"), ([], "policy")):
            out = judged(labels=labels, head=head)[1]
            self.assertTrue(out.startswith(f"{prefix}: baseline r: new entry \\n::error::x (1)"), out)
            self.assertFalse([text for text in out.splitlines() if text.startswith("::")], out)

    def test_pull_request_data_cannot_hold_an_old_style_command(self):
        out = judged(head=("{}", '{"r": {"a##[add-mask]x": 1}}'))[1]
        self.assertIn("a# #[add-mask]x", out)
        self.assertNotIn("##[", out)

    def test_the_label_does_not_excuse_the_title(self):
        self.assertEqual(judged(title="Bad", labels=["gate-change"])[0], 1)

    def test_missing_or_malformed_head_fails_even_with_the_label(self):
        for head in ((None, "{}"), ("{}", None), ("{", "{}"), ('{"a": NaN}', "{}"), ("{}", "[]")):
            self.assertEqual(judged(labels=["gate-change"], head=head)[0], 1, head)


if __name__ == "__main__":
    unittest.main()
