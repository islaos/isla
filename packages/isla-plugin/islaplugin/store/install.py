# install and remove: copy a folder or a git clone in, never running it.
import os
import shutil
import stat
import subprocess
import tempfile
from pathlib import Path

from ..model import manifest, paths
from . import dirs, state

GIT_URL = ("https://", "ssh://", "git@", "file://")
# No hooks, no submodules, no helper protocols: cloning runs nothing.
GIT = [
    "git",
    "-c",
    "core.hooksPath=/dev/null",
    "-c",
    "protocol.ext.allow=never",
    "clone",
    "--depth=1",
    "--no-recurse-submodules",
    "--quiet",
]


def _fetch(source, staging):
    if source.startswith(GIT_URL):
        clone = staging / "clone"
        subprocess.run([*GIT, "--", source, str(clone)], check=True)
        shutil.rmtree(clone / ".git")
        return clone
    path = Path(source)
    if not path.is_dir():
        raise ValueError(f"{source} is not a folder or a git URL")
    return path


def _validate(folder):
    bad = paths.bad_entries(folder)
    if bad:
        raise ValueError("links that leave the folder or special files: " + ", ".join(bad))
    data, problems = manifest.load(folder)
    if problems:
        raise ValueError("; ".join(problems))
    return data


def _writable(folder):
    """Gives the owner write access to every folder of `folder`: a copy of a
    read only tree (the Nix store) could be neither moved nor deleted."""
    for base, _, _ in os.walk(folder):
        mode = os.stat(base).st_mode
        if not mode & stat.S_IWUSR:
            os.chmod(base, mode | stat.S_IWUSR)


def _commit(copy, target, name):
    """Moves the checked `copy` in, switched off on disk before it appears."""
    with state.lock():
        if os.path.lexists(target):
            raise ValueError(f"{name} is already installed, remove it first")
        saved = state.load()
        saved["enabled"] = [n for n in saved["enabled"] if n != name]
        # Another plugin's values must not reach the one that now hides it.
        if os.path.isdir(dirs.system_plugins() / name):
            saved["settings"].pop(name, None)
        state.save(saved)
        os.rename(copy, target)
        # Again, for a shell that looked between the two.
        state.save(saved)


def install(source):
    """Installs `source` disabled; returns its manifest."""
    root = dirs.user_plugins()
    root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".staging-", dir=root) as temporary:
        folder = _fetch(source, Path(temporary))
        data = _validate(folder)
        copy = Path(temporary, "copy")
        shutil.copytree(folder, copy, symlinks=True, ignore=shutil.ignore_patterns(".git"))
        _writable(copy)
        _validate(copy)
        _commit(copy, root / data["id"], data["id"])
    return data


def _detach(target):
    """Takes `target` out of the listing in one step; what is left to delete."""
    # A linked folder loses its link only, never what it points to.
    if target.is_symlink() or not target.is_dir():
        target.unlink()
        return None
    _writable(target)
    trash = Path(tempfile.mkdtemp(prefix=".removed-", dir=target.parent))
    os.rename(target, trash / target.name)
    return trash


def remove(name):
    """Deletes a plugin of the user folder, its switch and its settings."""
    if not manifest.is_id(name):
        raise ValueError(f"bad id {name!r}")
    target = dirs.user_plugins() / name
    with state.edit() as saved:
        if not os.path.lexists(target):
            raise ValueError(f"{name} is not in {dirs.user_plugins()}")
        trash = _detach(target)
        saved["enabled"] = [n for n in saved["enabled"] if n != name]
        saved["settings"].pop(name, None)
    if trash:
        try:
            shutil.rmtree(trash)
        except OSError as error:
            raise OSError(f"{name} is removed, but its files are left in {trash}: {error}") from error
