# The text files: every language has the same keys, placeholders and plurals.
import json
import tempfile
import unittest
from pathlib import Path

from islaplugin.i18n import match

ENGLISH = {
    "title": "Lamps",
    "@title": "The card's head",
    "at": "At %1%",
    "lit": {"one": "%n lamp", "other": "%n lamps"},
}
PORTUGUESE = {"title": "Lâmpadas", "at": "Em %1%", "lit": {"one": "Uma lâmpada", "other": "%n lâmpadas"}}


class TextsTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory()))

    def problems(self, **languages):
        for name, content in languages.items():
            text = content if isinstance(content, str) else json.dumps(content)
            (self.root / f"{name.replace('_', '-')}.json").write_text(text)
        return match.problems(self.root)

    def test_languages_that_match(self):
        self.assertEqual(self.problems(en=ENGLISH, pt_BR=PORTUGUESE), [])

    def test_a_missing_and_a_leftover_key(self):
        changed = {**PORTUGUESE, "old": "Velho"}
        del changed["title"]
        self.assertEqual(
            self.problems(en=ENGLISH, pt_BR=changed), ['pt-BR: "title" is missing', 'pt-BR: "old" is not in en']
        )

    def test_placeholders_plurals_and_empty_texts(self):
        changed = {"title": " ", "at": "Em tudo", "lit": "%n lâmpadas"}
        found = self.problems(en=ENGLISH, pt_BR=changed)
        self.assertEqual(
            found,
            [
                'pt-BR: "at": the placeholders differ in "Em tudo"',
                'pt-BR: "lit": plural in only one of the languages',
                'pt-BR: "title": it is empty or not text',
            ],
        )

    def test_a_language_split_in_files(self):
        for name, content in (("en", ENGLISH), ("pt-BR", PORTUGUESE)):
            (self.root / name).mkdir()
            (self.root / name / "card.json").write_text(json.dumps(content))
        self.assertEqual(match.problems(self.root), [])
        (self.root / "en" / "home.json").write_text('{"title": "Again"}')
        self.assertEqual(match.problems(self.root), ['en/home.json: "title" is in another file too'])

    def test_files_that_cannot_be_read(self):
        self.assertEqual(self.problems(en='{"a": "x", "a": "y"}'), ['en.json: "a" is written twice'])
        self.assertIn("en.json", self.problems(en="{")[0])

    def test_english_is_needed_and_codes_are_checked(self):
        self.assertIn("there is no en", self.problems(pt_BR=PORTUGUESE)[0])
        self.assertIn("portugues: not a language code", self.problems(en={}, pt_BR={}, portugues={})[0])
