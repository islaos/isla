# The fake rclone's read side and mkdir: lsjson, about, mkdir, against a remote's tree in the state directory.
import datetime
import json
import mimetypes
import os
import pathlib
import time

import seed
import state
from log import ABOUT_URL, FILES_URL, Log, blocked, byte_unit


def open_remote(log: Log, what: str, spec: str, url: str):
    """(remote, path in it, filesystem path) of `spec`, or the fatal error rclone gives."""
    remote, rel = state.split(spec)
    if remote is None:
        return None, rel, state.resolve(None, rel)
    if remote not in state.remotes():
        log.no_remote(remote)
    err = blocked(remote, url)
    if err and what == "lsjson":
        log.error(f"error listing: couldn't list directory: {err}", obj="")
        log.fatal(what, f"error in ListJSON: couldn't list directory: {err}")
    if err:
        log.fatal(what, f"couldn't get quota: {err}" if what == "about" else err)
    return remote, rel, state.resolve(remote, rel)


def mod_time(t: float) -> str:
    dt = datetime.datetime.fromtimestamp(t, datetime.timezone.utc)
    return dt.strftime("%Y-%m-%dT%H:%M:%S.") + f"{dt.microsecond // 1000:03d}Z"


def entry(remote, rel: str, path: pathlib.Path, name: str) -> dict:
    st = path.stat()
    is_dir = path.is_dir()
    gdoc = not is_dir and state.is_gdoc(remote, rel)
    mime = "inode/directory" if is_dir else seed.GDOC_MIME if gdoc else mimetypes.guess_type(path.name)[0]
    item = {
        "Path": name,
        "Name": path.name,
        "Size": -1 if is_dir or gdoc else st.st_size,
        "MimeType": mime or "application/octet-stream",
        "ModTime": mod_time(st.st_mtime),
        "IsDir": is_dir,
    }
    if remote is not None:
        item["ID"] = state.drive_id(remote, rel)
    return item


def walk(base: pathlib.Path, recursive: bool):
    """(path, name relative to base) of each entry, by name, one level or all."""
    for child in sorted(base.iterdir(), key=lambda p: p.name):
        if child.name.startswith(".") and child.name.endswith(".partial"):
            continue
        yield child, child.name
        if recursive and child.is_dir():
            for sub, name in walk(child, True):
                yield sub, f"{child.name}/{name}"


def lsjson(log: Log, args: list, flags: dict) -> None:
    remote, rel, path = open_remote(log, "lsjson", args[0] if args else ".", FILES_URL)
    if "--stat" in flags:
        if not path.exists():
            log.fatal("lsjson", "error in StatJSON: object not found", 3)
        print(json.dumps(entry(remote, rel, path, rel), indent="\t", ensure_ascii=False))
        return
    if path.is_file():
        items = [entry(remote, rel, path, path.name)]
    elif not path.is_dir():
        log.fatal("lsjson", "error in ListJSON: directory not found", 3)
    else:
        recursive = "-R" in flags or "--recursive" in flags
        items = []
        for child, name in walk(path, recursive):
            if ("--dirs-only" in flags and not child.is_dir()) or ("--files-only" in flags and child.is_dir()):
                continue
            items.append(entry(remote, f"{rel}/{name}".lstrip("/"), child, name))
    lines = [json.dumps(i, separators=(",", ":"), ensure_ascii=False) for i in items]
    print("[\n" + ",\n".join(lines) + ("\n" if lines else "") + "]")


def about(log: Log, args: list, flags: dict) -> None:
    remote, _, _ = open_remote(log, "about", args[0] if args else "", ABOUT_URL)
    if remote is None:
        log.fatal("about", "local file system: about is not supported in the fake")
    m = state.meta()
    total, used, other = m["quotas"].get(remote, seed.NEW_QUOTA)
    used += state.tree_bytes(state.root(remote)) - m["seedBytes"].get(remote, 0)
    quota = {"total": total, "used": used, "trashed": 0, "other": other, "free": max(total - used - other, 0)}
    if "--json" in flags:
        print(json.dumps(quota, indent="\t"))
        return
    for key, value in quota.items():
        print(f"{key.capitalize() + ':':<8} {byte_unit(value)}")


def mkdir(log: Log, args: list, flags: dict) -> None:
    if not args:
        log.fatal("mkdir", "command mkdir needs 1 arguments minimum: you provided 0 non flag arguments: []")
    _, _, path = open_remote(log, "mkdir", args[0], FILES_URL)
    if "--dry-run" in flags:
        log.notice("Skipped make directory as --dry-run is set", obj="", skipped="make directory")
        return
    path.mkdir(parents=True, exist_ok=True)
    now = time.time()
    os.utime(path, (now, now))
