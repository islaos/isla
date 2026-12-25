# Tests which graphics cards islaos-nvidia-check accepts, on fake PCI device folders.
"""nvidia/check.sh: the card at boot, its maker and its generation."""

import os
import pathlib
import subprocess
import tempfile
import unittest

CHECK = os.environ.get("ISLAOS_NVIDIA_CHECK") or pathlib.Path(__file__).parents[2] / "nvidia" / "check.sh"


def accepted(*cards):
    """Whether the check passes on a machine with these (vendor, device, boot_vga) cards."""
    with tempfile.TemporaryDirectory() as root:
        for n, card in enumerate(cards):
            folder = pathlib.Path(root, f"0000:0{n}:00.0")
            folder.mkdir()
            for name, value in zip(("vendor", "device", "boot_vga"), card, strict=True):
                if value is not None:
                    (folder / name).write_text(value + "\n")
        env = dict(os.environ, ISLAOS_PCI_DEVICES=root)
        return subprocess.run(["bash", "-eu", str(CHECK)], env=env, check=False).returncode == 0


class NvidiaCheckTest(unittest.TestCase):
    def test_accepts_turing_and_newer(self):
        self.assertTrue(accepted(("0x10de", "0x1e02", "1")))
        self.assertTrue(accepted(("0x8086", "0xa780", None), ("0x10de", "0x2489", "1")))

    def test_leaves_older_cards_on_mesa(self):
        self.assertFalse(accepted(("0x10de", "0x1b80", "1")))

    def test_leaves_a_laptop_with_built_in_graphics_on_mesa(self):
        self.assertFalse(accepted(("0x8086", "0x9a49", "1"), ("0x10de", "0x2520", "0")))

    def test_refuses_other_makers_and_no_card(self):
        self.assertFalse(accepted(("0x1002", "0x73bf", "1")))
        self.assertFalse(accepted())


if __name__ == "__main__":
    unittest.main()
