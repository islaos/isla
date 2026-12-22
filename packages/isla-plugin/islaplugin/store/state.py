# plugins.json: the enabled ids and the settings values. isla-plugin is its
# only writer; the shell watches it and reads it through `scan`.
import contextlib
import fcntl
import json
import os

from ..model import strict
from . import dirs


def read():
    try:
        data = strict.loads(dirs.state_file().read_text(encoding="utf-8"))
    except (OSError, ValueError):
        data = {}
    data = data if isinstance(data, dict) else {}
    enabled = data.get("enabled")
    saved = data.get("settings")
    return {
        "rev": data.get("rev") if isinstance(data.get("rev"), int) else 0,
        "enabled": [n for n in enabled if isinstance(n, str)] if isinstance(enabled, list) else [],
        "settings": saved if isinstance(saved, dict) else {},
    }


def _write(data):
    path = dirs.state_file()
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, indent=2, allow_nan=False) + "\n", encoding="utf-8")
    os.replace(temporary, path)


@contextlib.contextmanager
def edit():
    """Locked read, change and atomic write; `rev` tells the shell to
    look again."""
    path = dirs.state_file()
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "w", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = read()
        yield data
        data["rev"] += 1
        _write(data)
