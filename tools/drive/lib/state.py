# The fake rclone's state directory: remotes (config.json, plus sections written into its rclone.conf), failure switches, settings and each remote's Drive tree.
import base64
import configparser
import datetime
import functools
import hashlib
import json
import os
import pathlib
import shutil
import time

import seed

SWITCHES = ("signedOut", "offline", "uploadLimit", "denied")
# Files up to this size keep their bytes; bigger ones are sparse, so no copy fills /tmp.
REAL_BYTES = 1 << 20


def home() -> pathlib.Path:
    d = os.environ.get("ISLA_FAKE_DRIVE") or os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "isla-fake-drive")
    return pathlib.Path(d)


def load(name: str, default):
    try:
        return json.loads((home() / name).read_text())
    except (OSError, ValueError):
        return default


def conf_file() -> pathlib.Path:
    """The rclone.conf `config file` names; it changes whenever a remote does, as rclone's own."""
    return home() / "rclone.conf"


def save(name: str, value) -> None:
    p = home() / name
    tmp = p.with_name(f".{name}.{os.getpid()}")
    tmp.write_text(json.dumps(value, indent=1))
    os.replace(tmp, p)
    if name == "config.json":
        conf_file().touch()


def remotes() -> dict:
    """config.json, after taking in (and clearing) the sections Isla wrote into rclone.conf."""
    written = conf_file()
    if written.exists() and written.stat().st_size:
        parser = configparser.ConfigParser(interpolation=None)
        parser.read(written)
        written.write_text("")
        for name in parser.sections():
            add_remote(name, seed.NEW_QUOTA, dict(parser[name]))
    return load("config.json", {})


def meta() -> dict:
    return load("meta.json", {"gdocs": [], "quotas": {}, "seedBytes": {}})


def settings() -> dict:
    return load("switches.json", {"seconds": 30})


def switch_on(kind: str, remote: str) -> bool:
    on = settings().get(kind, [])
    return remote in on or "*" in on


def root(remote: str) -> pathlib.Path:
    return home() / "remotes" / remote


def split(spec: str):
    """`remote:path` -> (remote, path in it); a local path -> (None, path)."""
    if spec.startswith(("/", ".")) or ":" not in spec:
        return None, spec
    remote, _, rel = spec.partition(":")
    return remote, "/".join(p for p in rel.split("/") if p not in ("", "."))


def resolve(remote, rel: str) -> pathlib.Path:
    if remote is None:
        return pathlib.Path(rel).absolute()
    if ".." in rel.split("/"):
        raise ValueError(f"bad path {rel!r}")
    return root(remote) / rel if rel else root(remote)


def drive_id(remote: str, rel: str) -> str:
    digest = hashlib.sha256(f"{remote}:{rel}".encode()).digest()
    return "1" + base64.urlsafe_b64encode(digest).decode()[:32]


@functools.cache
def gdocs() -> frozenset:
    return frozenset(meta()["gdocs"])


def is_gdoc(remote, rel: str) -> bool:
    return remote is not None and f"{remote}:{rel}" in gdocs()


def tree_bytes(path: pathlib.Path) -> int:
    total = 0
    for dirpath, _, files in os.walk(path):
        for f in files:
            try:
                total += os.lstat(os.path.join(dirpath, f)).st_size
            except OSError:
                pass
    return total


def put_file(dst: pathlib.Path, size: int, mtime: float, src: pathlib.Path | None = None) -> None:
    """Writes a file of `size` bytes: `src`'s bytes when it has them (small, or real media planted with copy),
    else a sparse file, so the seeded big files never fill /tmp."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    tmp = dst.with_name(f".{dst.name}.partial")
    if src is not None and (size <= REAL_BYTES or src.stat().st_blocks * 512 >= size):
        shutil.copyfile(src, tmp)
    else:
        with open(tmp, "wb") as f:
            if src is None and size <= REAL_BYTES:
                f.write((f"{dst.name}\n" * (size // (len(dst.name) + 1) + 1)).encode()[:size])
            f.truncate(size)
    os.utime(tmp, (mtime, mtime))
    os.replace(tmp, dst)


def stamp(text: str) -> float:
    return datetime.datetime.strptime(text, "%Y-%m-%d %H:%M").astimezone().timestamp()


def add_remote(name: str, quota, client: dict | None) -> None:
    conf = remotes()
    conf[name] = {"type": "drive", "scope": "drive", **(client or {})}
    save("config.json", conf)
    m = meta()
    m["quotas"].setdefault(name, list(quota))
    m["seedBytes"].setdefault(name, 0)
    save("meta.json", m)
    root(name).mkdir(parents=True, exist_ok=True)


def token() -> str:
    expiry = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=1)
    salt = hashlib.sha1(str(time.time()).encode()).hexdigest()
    return json.dumps(
        {
            "access_token": f"ya29.fake{salt}",
            "token_type": "Bearer",
            "refresh_token": f"1//0fake{salt[:20]}",
            "expiry": expiry.isoformat(timespec="microseconds"),
        },
        separators=(",", ":"),
    )


def set_token(name: str) -> None:
    conf = remotes()
    conf[name]["token"] = token()
    save("config.json", conf)


def seed_tree(remote: str, folders: dict, gdocs: list) -> None:
    for folder, (when, files) in folders.items():
        t = stamp(when)
        for rel, size in files:
            path = f"{folder}/{rel}" + (seed.GDOC_SUFFIX if size is None else "")
            put_file(root(remote) / path, size or 0, t)
            if size is None:
                gdocs.append(f"{remote}:{path}")
        for dirpath, _, _ in os.walk(root(remote) / folder, topdown=False):
            os.utime(dirpath, (t, t))


def reset() -> None:
    """Deletes the state directory (only one this fake made) and seeds both accounts."""
    d = home()
    if d.exists() and any(d.iterdir()) and not (d / "config.json").exists():
        raise SystemExit(f"{d} is not the fake rclone's state, not touching it")
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    save("switches.json", {"seconds": 30})
    gdocs = []
    for remote, folders in seed.TREES.items():
        add_remote(remote, seed.QUOTAS[remote], seed.CLIENT)
        set_token(remote)
        seed_tree(remote, folders, gdocs)
    m = meta()
    m["gdocs"] = gdocs
    m["seedBytes"] = {r: tree_bytes(root(r)) for r in seed.TREES}
    save("meta.json", m)


def ensure() -> None:
    if not (home() / "config.json").exists():
        reset()
