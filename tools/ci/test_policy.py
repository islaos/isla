# Tests policy.py: the label, the title, and unreadable data failing.
"""policy.py: what the label allows and what it never does."""

import contextlib
import io
import unittest
from unittest import mock

import policy


def data(title="ci(a): b", labels=(), files=(), base=("{}", "{}"), head=("{}", "{}")):
    pull = {"title": title, "labels": [{"name": name} for name in labels]}
    return {"pull": pull, "files": [{"filename": f} for f in files], "base": list(base), "head": list(head)}


def judged(**parts):
    with mock.patch("pull.from_environment", return_value=data(**parts)):
        with contextlib.redirect_stdout(io.StringIO()) as out:
            return policy.main(), out.getvalue()


class PolicyTest(unittest.TestCase):
    def test_clean_pull_request_passes(self):
        self.assertEqual(judged(files=["a.rs"]), (0, "policy: ok\n"))

    def test_loosening_needs_the_label(self):
        loose = {"files": [".quality.toml"], "base": ('{"a": 1}', "{}"), "head": ("{}", '{"r": {"k": 1}}')}
        self.assertEqual(len(judged(**loose)[1].splitlines()), 3)
        self.assertEqual(judged(labels=["gate-change"], **loose)[0], 0)

    def test_the_label_does_not_excuse_the_title(self):
        self.assertEqual(judged(title="Bad", labels=["gate-change"])[0], 1)

    def test_missing_or_malformed_head_fails_even_with_the_label(self):
        for head in ((None, "{}"), ("{}", None), ("{", "{}"), ('{"a": NaN}', "{}"), ("{}", "[]")):
            self.assertEqual(judged(labels=["gate-change"], head=head)[0], 1, head)


if __name__ == "__main__":
    unittest.main()
