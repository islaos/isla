# Tests pr_title.py: good titles and what each broken one is told.
"""pr_title.py: what passes and what each broken title is told."""

import unittest

from pr_title import problems


class TitleTest(unittest.TestCase):
    def test_good_titles(self):
        for title in ("ci(quality): run every test", "feat(a/b)!: y"):
            self.assertEqual(problems(title), [], title)

    def test_scope_is_required(self):
        self.assertEqual(len(problems("ci: x")), 1)

    def test_each_rule(self):
        self.assertEqual(len(problems("fix(a): Bad.")), 2)
        self.assertEqual(len(problems("fix(a): " + "x" * 50)), 1)
        self.assertEqual(len(problems('$(rm -rf /) "`')), 1)


if __name__ == "__main__":
    unittest.main()
