# Tests the legacy BIOS choices: GRUB's disk in local.nix, and the layouts refused before nixos-install.
"""islaos_bios.py: the BIOS line of local.nix and the BIOS layout checks."""

import os
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).parents[1] / "modules" / "islaos"))

from islaos_bios import BIOS_BOOT_TYPE, bios_line, bios_problem, disk_info  # noqa: E402
from islaos_flake import LOCAL_NIX, machine_choices  # noqa: E402
from test_islaos_flake import Storage  # noqa: E402

ROOT = {"mountPoint": "/", "luksMapperName": "luks-1"}


def bios(device="/dev/vda", partitions=()):
    loader = {"installPath": device} if device else None
    return Storage(firmwareType="bios", bootLoader=loader, partitions=list(partitions))


def disk(pttype="gpt", parttypes=(BIOS_BOOT_TYPE,), kind="disk"):
    return lambda _: {"type": kind, "pttype": pttype, "children": [{"parttype": t} for t in parttypes]}


class LocalNixTest(unittest.TestCase):
    def local(self, gs, by_id):
        return LOCAL_NIX.format(**machine_choices(gs), bios=bios_line(gs, by_id), nvidia="")

    def test_prefers_the_by_id_name(self):
        with tempfile.TemporaryDirectory() as by_id:
            link = os.path.join(by_id, "ata-disk")
            os.symlink("/dev/vda", link)
            self.assertIn('  islaos.biosDisk = "{}";\n}}'.format(link), self.local(bios(), by_id))

    def test_falls_back_to_the_plain_name(self):
        with tempfile.TemporaryDirectory() as by_id:
            self.assertIn('islaos.biosDisk = "/dev/vda";', self.local(bios(), by_id))

    def test_uefi_has_no_line(self):
        uefi = Storage(firmwareType="efi", bootLoader={"installPath": "/dev/vda"})
        self.assertNotIn("biosDisk", self.local(uefi, "/nonexistent"))


class BiosProblemTest(unittest.TestCase):
    def test_accepts_a_separate_boot(self):
        parts = [{"mountPoint": "/boot"}, ROOT]
        self.assertIsNone(bios_problem(bios(partitions=parts), disk()))
        self.assertIsNone(bios_problem(bios(partitions=parts), disk("dos", ())))

    def test_refuses_an_encrypted_boot(self):
        self.assertIn("unencrypted ext4", bios_problem(bios(partitions=[ROOT]), disk())[1])

    def test_refuses_no_boot_disk(self):
        self.assertIn("Master Boot Record", bios_problem(bios(device=""), disk())[1])
        self.assertIn("Master Boot Record", bios_problem(bios("/dev/vda1"), disk(kind="part"))[1])

    def test_refuses_gpt_without_a_bios_boot_partition(self):
        self.assertIn("bios-grub", bios_problem(bios(), disk(parttypes=()))[1])

    def test_leaves_uefi_alone(self):
        self.assertIsNone(bios_problem(Storage(firmwareType="efi"), disk()))

    def test_asks_lsblk_for_a_tree(self):
        done = mock.Mock(returncode=0, stdout='{"blockdevices": [{"type": "disk"}]}')
        with mock.patch("islaos_bios.run_tool", return_value=done) as run:
            self.assertEqual(disk_info("/dev/vda"), {"type": "disk"})
        self.assertIn("NAME,", " ".join(run.call_args[0][0]))


if __name__ == "__main__":
    unittest.main()
