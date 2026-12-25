# What each subcommand does; `cli` parses the command line.
import json

from .model import settings
from .store import dirs, discover, install, state
from .tools import check, guard, scaffold
from .tools.printable import printable

TRUST = (
    "A plugin's QML runs inside the shell with your rights. Permissions are what its author declares, not a sandbox."
)


def _permissions(entry):
    listed = entry.get("permissions") or []
    print("Permissions it declares: " + (", ".join(listed) if listed else "none"))
    print(TRUST)


def listing(args):
    entries = discover.scan()
    if args.json:
        print(json.dumps(entries, allow_nan=False))
        return 0
    for e in entries:
        status = "enabled" if e["enabled"] else "disabled"
        note = e["error"] or e["warning"]
        print(printable(f"{e['id']}  {e.get('version', '')}  {status}" + (f"  ({note})" if note else "")))
    return 0


def add(args):
    data = install.install(args.source)
    print(f"Installed {data['id']} {data['version']}, disabled.")
    _permissions(data)
    print(f"Turn it on with: isla-plugin enable {data['id']}")
    return 0


def enable(args):
    entry = discover.get(args.id)
    if entry["error"]:
        raise ValueError(entry["error"])
    with state.edit() as saved:
        # A new enable is a new load, even when the shell never saw the disable.
        if args.id not in saved["enabled"]:
            saved["since"][args.id] = saved["rev"] + 1
        saved["enabled"] = sorted({*saved["enabled"], args.id})
    print(f"Enabled {args.id}.")
    _permissions(entry)
    return 0


def disable(args):
    discover.get(args.id)
    with state.edit() as saved:
        saved["enabled"] = [n for n in saved["enabled"] if n != args.id]
    print(f"Disabled {args.id}.")
    return 0


def set_value(args):
    specs = {s["key"]: s for s in discover.get(args.id)["settings"]}
    if args.key not in specs:
        raise ValueError(f"{args.id} has no setting {args.key!r}")
    value = settings.parse(specs[args.key], args.value)
    with state.edit() as saved:
        saved["settings"].setdefault(args.id, {})[args.key] = value
    return 0


def rescan(args):
    """Tells a running shell that plugins changed on disk (a Nix switch)."""
    if dirs.state_file().exists():
        with state.edit():
            pass
    return 0


def remove(args):
    install.remove(args.id)
    print(f"Removed {args.id}.")
    return 0


def new(args):
    print(scaffold.new(args.id, args.parent))
    return 0


def lint(args):
    found = check.check(args.path)
    for line in found:
        print(printable(line))
    print("ok" if not found else f"{len(found)} problem(s)")
    return 1 if found else 0


def helper(args):
    return guard.run(args.folder, args.argv)
