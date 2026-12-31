# Every plugin on disk and its state, as the shell and `list` see them.
from pathlib import Path

from ..i18n import files
from ..model import manifest, settings
from . import dirs, state


def folders():
    """{folder name: (path, source, shadows the Nix one)}; user wins."""
    found = {}
    for source, root in (("nix", dirs.system_plugins()), ("user", dirs.user_plugins())):
        if not root.is_dir():
            continue
        for path in sorted(root.iterdir()):
            if path.is_dir() and not path.name.startswith("."):
                found[path.name] = (path, source, path.name in found)
    return found


def _resolve(root, contributes, kind):
    return [{"id": e["id"], "file": str(Path(root, e["file"]))} for e in contributes.get(kind, [])]


def _missing(name, enabled):
    return {
        "id": name,
        "name": name,
        "enabled": enabled,
        "source": "",
        "dir": "",
        "permissions": [],
        "settings": [],
        "error": "the plugin folder is gone",
        "warning": "",
    }


def describe(name, place, saved):
    path, source, shadows = place
    data, problems = manifest.load(path)
    if not problems and data["id"] != name:
        problems = [f"the folder is {name!r} but the id is {data['id']!r}"]
    words = {}
    try:
        words = files.listed(path / "i18n")
    except files.TextError as error:
        problems = [*problems, f"i18n: {error}"]
    ok = data if not problems else {}
    parts = ok.get("contributes", {})
    entry = {key: str(ok.get(key, "")) for key in ("version", "description", "author", "license")}
    entry.update(
        id=name,
        name=ok.get("name", name),
        source=source,
        dir=str(path.resolve()),
        enabled=name in saved["enabled"],
        since=saved["since"].get(name, 0),
        permissions=ok.get("permissions", []),
        helper=ok.get("helper", []),
        error="; ".join(problems),
        warning="the user folder overrides the one from Nix" if shadows else "",
        texts=words,
        settings=settings.values(parts.get("settings", []), saved["settings"].get(name, {})),
    )
    entry.update({k: _resolve(entry["dir"], parts, k) for k in ("glances", "launcher", "ipc")})
    return entry


def scan():
    saved = state.read()
    found = folders()
    entries = [describe(name, place, saved) for name, place in found.items()]
    entries += [_missing(n, True) for n in saved["enabled"] if n not in found]
    return sorted(entries, key=lambda e: e["id"])


def get(name):
    for entry in scan():
        if entry["id"] == name:
            return entry
    raise ValueError(f"no plugin {name!r}")
