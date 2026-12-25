# Where nixos-install builds: a folder of the live system, backed by the new disk during the install.
import contextlib
import os
import shutil

from islaos_flake import run_tool

BUILDS = "/var/lib/islaos-install"


@contextlib.contextmanager
def builds_on_disk(root):
    """BUILDS, backed by the new disk: the live system's own files are in RAM."""
    # Calamares mounts the target under /tmp, and Nix refuses a build dir below
    # a world-writable dir, hence the bind mount.
    disk = root + BUILDS
    for path in (disk, BUILDS):
        os.makedirs(path, mode=0o755, exist_ok=True)
    bound = run_tool(["mount", "--bind", disk, BUILDS]).returncode == 0
    try:
        yield
    finally:
        if bound:
            run_tool(["umount", BUILDS])
        shutil.rmtree(disk, ignore_errors=True)
