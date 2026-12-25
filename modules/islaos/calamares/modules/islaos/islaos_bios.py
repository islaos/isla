# What legacy BIOS adds to the installer: GRUB's disk for local.nix, and the layouts that could not boot, refused before nixos-install.
import glob
import json
import os

from islaos_flake import run_tool

BY_ID = "/dev/disk/by-id"
BIOS_BOOT_TYPE = "21686148-6449-6e6f-744e-656564454649"
TITLE = "This layout cannot start in BIOS mode"


def boot_device(gs):
    """Where the partition page put the boot loader, or "" for nowhere."""
    return (gs.value("bootLoader") or {}).get("installPath") or ""


def stable_disk(path, by_id=BY_ID):
    """The /dev/disk/by-id name of a disk, which survives a reorder of the disks."""
    real = os.path.realpath(path)
    for link in sorted(glob.glob(os.path.join(by_id, "*"))):
        if os.path.realpath(link) == real:
            return link
    return path


def disk_info(path):
    """What lsblk says of a device and its partitions, or None."""
    # NAME is the tree column: without it lsblk lists the partitions beside the disk, not under it.
    done = run_tool(["lsblk", "-J", "-o", "NAME,TYPE,PTTYPE,PARTTYPE", path])
    if done.returncode != 0:
        return None
    return json.loads(done.stdout)["blockdevices"][0]


def lacks_bios_boot(disk):
    """GRUB has no room on a GPT disk without a BIOS boot partition."""
    types = [(part.get("parttype") or "").lower() for part in disk.get("children", [])]
    return disk.get("pttype") == "gpt" and BIOS_BOOT_TYPE not in types


def encrypted_boot(partitions):
    """Whether the files GRUB reads (/boot, else /) sit on an encrypted partition."""
    mounts = {part.get("mountPoint"): part for part in partitions or []}
    holder = mounts.get("/boot") or mounts.get("/") or {}
    return "luksMapperName" in holder


def bios_problem(gs, info=disk_info):
    """Why the chosen layout would not boot under BIOS, as (title, text), or None."""
    if gs.value("firmwareType") != "bios":
        return None
    device = boot_device(gs)
    disk = info(device) if device else None
    if not disk or disk.get("type") != "disk":
        return (
            TITLE,
            "No disk was picked for the boot loader. Go to Partitions and set the boot "
            "loader location to the Master Boot Record of the disk you install to.",
        )
    if encrypted_boot(gs.value("partitions")):
        return (
            TITLE,
            "/boot is inside the encrypted root, which the boot loader cannot open. Add an "
            "unencrypted ext4 partition of about 1 GiB mounted at /boot, or use Erase disk.",
        )
    if lacks_bios_boot(disk):
        return (
            TITLE,
            device + " has a GPT without a BIOS boot partition. Add an unformatted 8 MiB "
            "partition with the bios-grub flag, or use Erase disk.",
        )
    return None


def bios_line(gs, by_id=BY_ID):
    """The local.nix line that selects GRUB, empty on UEFI."""
    if gs.value("firmwareType") != "bios" or not boot_device(gs):
        return ""
    return f'  islaos.biosDisk = "{stable_disk(boot_device(gs), by_id)}";\n'
