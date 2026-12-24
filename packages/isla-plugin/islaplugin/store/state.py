# plugins.json: the enabled ids, since which `rev`, and the settings values. isla-plugin is its
# only writer; the shell watches it and reads it through `isla-plugin list --json`.
import contextlib
import fcntl
import json
import os

from ..model import strict
from . import dirs


def _parse():
    """The file's object, {} when there is none; OSError or ValueError."""
    try:
        data = strict.loads(dirs.state_file().read_text(encoding="utf-8"))
    except FileNotFoundError:
        return {}
    if not isinstance(data, dict):
        raise ValueError("it does not hold an object")
    for key, kind in (("enabled", list), ("since", dict), ("settings", dict)):
        if not isinstance(data.get(key, kind()), kind):
            raise ValueError(f"{key!r} is not a {kind.__name__}")
    return data


def _shape(data):
    return {
        "rev": data.get("rev") if isinstance(data.get("rev"), int) else 0,
        "enabled": [n for n in data.get("enabled", []) if isinstance(n, str)],
        "since": data.get("since", {}),
        "settings": data.get("settings", {}),
    }


def read():
    """The state for looking: an unreadable file enables nothing."""
    try:
        return _shape(_parse())
    except (OSError, ValueError):
        return _shape({})


def load():
    """The state for changing: an unreadable file is refused, never lost."""
    try:
        return _shape(_parse())
    except (OSError, ValueError) as error:
        raise ValueError(f"cannot read {dirs.state_file()}: {error}; fix or delete it") from error


def save(data):
    """Atomic write; a new `rev` tells the shell to look again."""
    path = dirs.state_file()
    temporary = path.with_suffix(".tmp")
    data["rev"] += 1
    with open(temporary, "w", encoding="utf-8") as file:
        file.write(json.dumps(data, indent=2, allow_nan=False) + "\n")
        file.flush()
        os.fsync(file.fileno())
    os.replace(temporary, path)


@contextlib.contextmanager
def lock():
    """Held by every change, so two never interleave."""
    path = dirs.state_file()
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "w", encoding="utf-8") as file:
        fcntl.flock(file, fcntl.LOCK_EX)
        yield


@contextlib.contextmanager
def edit():
    """Locked read, change and write."""
    with lock():
        data = load()
        yield data
        save(data)
