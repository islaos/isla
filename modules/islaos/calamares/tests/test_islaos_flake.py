# Tests the choices the installer writes into local.nix: kept, defaulted, and safe inside a Nix string.
"""islaos_flake.py: from the installer's answers to local.nix."""

import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).parents[1] / "modules" / "islaos"))

from islaos_bios import bios_line  # noqa: E402
from islaos_flake import LOCAL_NIX, NVIDIA_CHOICE, full_name, machine_choices, nvidia_line  # noqa: E402


class Storage:
    """Calamares' global storage: a value by key, None when missing."""

    def __init__(self, **values):
        self.values = values

    def value(self, key):
        return self.values.get(key)


class MachineChoicesTest(unittest.TestCase):
    def test_keeps_the_answers(self):
        answers = Storage(username="ana", fullname="Ana de Souza", keyboardLayout="us", keyboardVariant="intl")
        local = LOCAL_NIX.format(**machine_choices(answers), bios=bios_line(answers), nvidia=nvidia_line(answers))
        self.assertIn('users.users."ana".description = "Ana de Souza";', local)
        self.assertIn('xkb.layout = "us";', local)
        self.assertIn('xkb.variant = "intl";', local)
        self.assertNotIn("biosDisk", local)
        self.assertNotIn("nvidia", local)

    def test_defaults_what_is_missing(self):
        choices = machine_choices(Storage())
        self.assertEqual((choices["user"], choices["name"], choices["layout"]), ("isla", "", "us"))


class NvidiaLineTest(unittest.TestCase):
    def test_only_the_nvidia_choice_installs_it(self):
        self.assertEqual(nvidia_line(Storage(packagechooser_graphics="Mesa (open source)")), "")
        self.assertIn("islaos.nvidia.enable = true;", nvidia_line(Storage(packagechooser_graphics=NVIDIA_CHOICE)))

    def test_the_page_offers_and_starts_on_that_choice(self):
        base = pathlib.Path(__file__).parents[1]
        self.assertIn('choice: "{}"'.format(NVIDIA_CHOICE), (base / "branding/islaos/graphics.qml").read_text())
        self.assertIn('packageChoice: "{}"'.format(NVIDIA_CHOICE), (base / "config/modules/graphics.conf").read_text())


class FullNameTest(unittest.TestCase):
    def test_keeps_accents_and_apostrophes(self):
        self.assertEqual(full_name(" João D'Ávila "), "João D'Ávila")

    def test_escapes_nix_syntax(self):
        self.assertEqual(full_name('a"b\\c${d}$e'), 'a\\"b\\\\c\\${d}$e')

    def test_drops_what_passwd_cannot_hold(self):
        self.assertEqual(full_name("A:B,C\nD"), "ABCD")


if __name__ == "__main__":
    unittest.main()
