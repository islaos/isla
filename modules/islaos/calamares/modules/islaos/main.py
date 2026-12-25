# islaOS install job: the Calamares twin of islaos-install (modules/islaos/install.sh).
# Partitioning and mounting are done by Calamares' own modules before this runs.
import contextlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

import libcalamares

# Calamares runs this file without its directory on the import path.
sys.path.insert(0, "@moduleDir@")

from islaos_bios import bios_line, bios_problem  # noqa: E402
from islaos_flake import PATH, lock_flake, machine_choices, nvidia_line, run_tool, write_flake  # noqa: E402

GENERATE = "@nixosGenerateConfig@"
INSTALL = "@nixosInstall@"
BUILDS = "/var/lib/islaos-install"

status = "Installing islaOS"


def pretty_name():
    return "Installing islaOS"


def pretty_status_message():
    return status


def fail(title, text):
    libcalamares.utils.error(text)
    return (title, text)


def nix_progress(line):
    """A coarse 0..1 step from one internal-json line (the totals are not known up front)."""
    if not line.startswith("@nix "):
        return 0
    try:
        msg = json.loads(line[5:])
    except ValueError:
        return 0
    return 1 if msg.get("action") == "start" and msg.get("type") in (100, 101, 104, 105) else 0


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


def install_system(root, flake):
    # o+x, as Nix's build users need.
    build = tempfile.mkdtemp(dir=BUILDS)
    os.chmod(build, 0o755)
    env = dict(os.environ, PATH=PATH, HOME="/root", TMPDIR=build)
    cmd = [INSTALL, "--root", root, "--no-root-passwd", "--log-format", "internal-json",
           "-v", "--option", "build-dir", build, "--flake", flake]
    try:
        proc = subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        seen, tail = 0, []
        for line in proc.stdout:
            seen += nix_progress(line)
            tail = (tail + [line])[-12:]
            libcalamares.job.setprogress(0.2 + 0.78 * seen / (seen + 300))
        return proc.wait(), "".join(tail)
    finally:
        shutil.rmtree(build, ignore_errors=True)


def point_at_etc(etc, root):
    """The input was read at its mount location; on the new disk it is /etc."""
    for name in ("flake.nix", "flake.lock"):
        path = os.path.join(etc, name)
        with open(path) as f:
            text = f.read().replace(root + "/etc/", "/etc/")
        with open(path, "w") as f:
            f.write(text)


def run():
    global status
    gs = libcalamares.globalstorage
    root = gs.value("rootMountPoint")
    if not root:
        return fail("Missing information", "The mount point is not set.")
    problem = bios_problem(gs)
    if problem:
        return fail(*problem)
    choices = dict(machine_choices(gs), bios=bios_line(gs), nvidia=nvidia_line(gs))
    status = "Writing the system configuration"
    libcalamares.job.setprogress(0.02)
    etc = write_flake(root, choices)
    gen = run_tool([GENERATE, "--root", root])
    if gen.returncode != 0:
        return fail("Hardware detection failed", gen.stderr[-600:])
    os.remove(os.path.join(etc, "configuration.nix"))
    libcalamares.job.setprogress(0.08)
    problem = lock_flake(etc)
    if problem:
        return fail("The flake could not be locked", problem)
    status = "Installing islaOS"
    with builds_on_disk(root):
        code, tail = install_system(root, "path:{}#islaos".format(etc))
    if code != 0:
        return fail("nixos-install failed", tail)
    point_at_etc(etc, root)
    libcalamares.job.setprogress(1.0)
    return None
