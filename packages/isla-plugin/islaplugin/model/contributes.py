# The `contributes` object: glances, launcher sources, commands, controls, views and settings.
import re
from pathlib import Path

from . import paths, settings

NAME = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
QML = re.compile(r"^[A-Z][A-Za-z0-9]*\.qml$")
KINDS = ("glances", "launcher", "ipc", "controls", "views")


def _entry_problem(kind, entry, root, seen):
    if not isinstance(entry, dict) or set(entry) != {"id", "file"}:
        return f"{kind}: each entry is {{id, file}}"
    name, file = entry["id"], entry["file"]
    if not isinstance(name, str) or not NAME.fullmatch(name) or name in seen:
        return f"{kind}: bad or repeated id {name!r}"
    seen.add(name)
    if not paths.is_safe_relative(file) or not QML.fullmatch(Path(file).name):
        return f"{kind}.{name}: file must be a relative PascalCase .qml path"
    path = Path(root, file)
    if not path.is_file() or not paths.inside(root, path):
        return f"{kind}.{name}: {file} is missing"
    return None


def problems(contributes, root):
    """Why a `contributes` object is invalid, one line each."""
    if not isinstance(contributes, dict):
        return ["contributes must be an object"]
    unknown = sorted(set(contributes) - set(KINDS) - {"settings"})
    found = [f"contributes: unknown kind {k!r}" for k in unknown]
    for kind in KINDS:
        entries = contributes.get(kind, [])
        if not isinstance(entries, list):
            found.append(f"contributes.{kind} must be a list")
            continue
        seen = set()
        checks = (_entry_problem(kind, e, root, seen) for e in entries)
        found += [c for c in checks if c]
    return found + settings.problems(contributes.get("settings", []))
