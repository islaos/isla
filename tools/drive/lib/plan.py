# What a fake rclone copy, copyto or sync would do: the files to copy, those unchanged and those to delete.
import dataclasses
import os
import pathlib


@dataclasses.dataclass
class Copy:
    src: pathlib.Path
    rel: str
    size: int
    mtime: float
    replace: bool


@dataclasses.dataclass
class Plan:
    dst: pathlib.Path
    copies: list = dataclasses.field(default_factory=list)
    unchanged: int = 0
    deletes: list = dataclasses.field(default_factory=list)


def tree(base: pathlib.Path) -> dict:
    """rel -> (size, mtime) of every regular file under base; symlinks are skipped, as rclone does without -L."""
    out = {}
    for dirpath, dirs, files in os.walk(base):
        dirs.sort()
        for f in sorted(files):
            p = os.path.join(dirpath, f)
            if os.path.islink(p) or (f.startswith(".") and f.endswith(".partial")):
                continue
            try:
                st = os.stat(p)
            except OSError:
                continue
            out[os.path.relpath(p, base)] = (st.st_size, st.st_mtime)
    return out


def sources(src: pathlib.Path, dst: pathlib.Path, cmd: str):
    """(destination root, {rel: source file}) of a transfer."""
    if src.is_file():
        if cmd == "copyto":
            return dst.parent, {dst.name: src}
        return dst, {src.name: src}
    return dst, {rel: src / rel for rel in tree(src)}


def make(src: pathlib.Path, dst: pathlib.Path, cmd: str) -> Plan:
    root, files = sources(src, dst, cmd)
    have = tree(root) if root.is_dir() else {}
    plan = Plan(root)
    for rel, path in files.items():
        st = path.stat()
        old = have.get(rel)
        if old and old[0] == st.st_size and abs(old[1] - st.st_mtime) < 0.001:
            plan.unchanged += 1
        else:
            plan.copies.append(Copy(path, rel, st.st_size, st.st_mtime, old is not None))
    if cmd == "sync" and src.is_dir():
        plan.deletes = [(rel, have[rel][0]) for rel in sorted(have) if rel not in files]
    return plan


def prune(root: pathlib.Path, src: pathlib.Path) -> None:
    """Removes the destination's empty directories the source does not have, as sync does."""
    for dirpath, _, _ in os.walk(root, topdown=False):
        rel = os.path.relpath(dirpath, root)
        if rel != "." and not (src / rel).is_dir() and not os.listdir(dirpath):
            os.rmdir(dirpath)
