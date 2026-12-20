# rclone's flag values for run.py: a duration and a size as rclone reads them.
import re

UNITS = {"b": 0, "k": 1, "m": 2, "g": 3, "t": 4, "p": 5}


def duration(text: str) -> float:
    units = {"ms": 0.001, "s": 1, "m": 60, "h": 3600}
    for unit in ("ms", "s", "m", "h"):
        if text.endswith(unit) and text[: -len(unit)].replace(".", "", 1).isdigit():
            return float(text[: -len(unit)]) * units[unit]
    return float(text) if text.replace(".", "", 1).isdigit() else 60


def size_flag(text) -> int | None:
    """Bytes of an rclone size (64Mi, 100k, 1G, 512 in KiB as rclone reads it), None for off or -1."""
    match = re.fullmatch(r"(\d+(?:\.\d+)?)([bkmgtp]?)i?b?", str(text).strip().lower())
    if text in (None, "off", "-1") or not match:
        return None
    return int(float(match[1]) * 1024 ** UNITS[match[2] or "k"])
