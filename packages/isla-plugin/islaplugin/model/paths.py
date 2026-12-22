# Paths a plugin names: they must stay inside its folder.
import os
from pathlib import Path, PurePosixPath


def is_safe_relative(path):
    """True for a relative path with no `..` and no backslash."""
    if not isinstance(path, str) or not path or "\\" in path or "\0" in path:
        return False
    pure = PurePosixPath(path)
    return not pure.is_absolute() and ".." not in pure.parts


def inside(root, path):
    """True when `path`, links followed, is `root` or below it."""
    real_root = os.path.realpath(root)
    real = os.path.realpath(path)
    return os.path.commonpath([real_root, real]) == real_root


def bad_entries(root):
    """Links that leave `root` (or are absolute) and special files, as
    paths relative to `root`."""
    bad = []
    for base, dirs, files in os.walk(root):
        for name in dirs + files:
            path = Path(base, name)
            if path.is_symlink():
                leaves = os.path.isabs(os.readlink(path)) or not inside(root, path)
            else:
                leaves = not (path.is_dir() or path.is_file())
            if leaves:
                bad.append(str(path.relative_to(root)))
    return sorted(bad)
