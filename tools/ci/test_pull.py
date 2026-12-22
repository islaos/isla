# Tests pull.py against a fake API: merge base, missing files, cut lists.
"""pull.py: which commit each gate file is read at."""

import json
import unittest
import urllib.error
from unittest import mock

import pull

PULL = {"base": {"sha": "B"}, "head": {"sha": "H"}, "changed_files": 1}


def api(files):
    replies = {
        "pulls/7": json.dumps(PULL),
        "pulls/7/files?per_page=100&page=1": json.dumps(files),
        "compare/B...H?per_page=1": json.dumps({"merge_base_commit": {"sha": "M"}}),
        "contents/quality-baseline.json?ref=M": "old",
        "contents/quality-baseline.json?ref=H": "new",
    }
    return replies.get


class PullTest(unittest.TestCase):
    def test_reads_the_merge_base_and_the_head(self):
        found = pull.gather(api([{"filename": "a"}]), 7)
        self.assertEqual(found["base"], ["{}", "old"])
        self.assertEqual(found["head"], [None, "new"])

    def test_a_cut_file_list_is_an_error(self):
        with self.assertRaises(ValueError):
            pull.gather(api([]), 7)

    def test_only_a_404_means_missing(self):
        def raising(code):
            return mock.patch("urllib.request.urlopen", side_effect=urllib.error.HTTPError("u", code, "", {}, None))

        with raising(404):
            self.assertIsNone(pull.getter("http://x", "t")("a"))
        with raising(500), self.assertRaises(urllib.error.HTTPError):
            pull.getter("http://x", "t")("a")

    def test_every_page_of_files_is_read(self):
        def get(path):
            return json.dumps([{}] * (100 if path.endswith("&page=1") else 1))

        self.assertEqual(len(pull.changed_files(get, 7, 101)), 101)

    def test_the_environment_names_the_pull_request(self):
        env = {"GITHUB_API_URL": "http://x", "GITHUB_REPOSITORY": "o/r", "GH_TOKEN": "t", "NUMBER": "7"}
        with mock.patch.dict("os.environ", env), mock.patch("pull.gather", lambda get, number: number):
            self.assertEqual(pull.from_environment(), 7)


if __name__ == "__main__":
    unittest.main()
