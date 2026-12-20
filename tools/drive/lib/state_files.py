# The fake rclone's file helpers: sparse or real files, tree sizes, timestamps and fake OAuth tokens.
import datetime
import hashlib
import json
import os
import pathlib
import shutil
import time

# Files up to this size keep their bytes; bigger ones are sparse, so no copy fills /tmp.
REAL_BYTES = 1 << 20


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
