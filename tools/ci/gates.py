# What counts as loosening a gate: the rule files, the floors and the baseline.
"""Pure checks for policy.py. Anything that is not plainly tighter or equal fails."""

import json
import math

# The files that define the gates; docs/quality/README.md lists them too.
# A trailing slash covers the whole directory.
PROTECTED = (
    ".quality.toml",
    "scripts/quality/",
    "tools/coverage/floor.py",
    "tools/coverage/unloaded.py",
    "nix/coverage.nix",
    "tools/ci/",
    ".github/workflows/",
    ".github/rulesets/",
)


def protected(path):
    return any(path == p or (p.endswith("/") and path.startswith(p)) for p in PROTECTED)


def touched_rules(files):
    """The protected paths among the API's changed files, renames included."""
    paths = {f[key] for f in files for key in ("filename", "previous_filename") if key in f}
    return sorted(path for path in paths if protected(path))


def _reject(constant):
    raise ValueError(f"{constant} is not a number")


def _object(text, what):
    if text is None:
        raise ValueError(f"{what} is missing")
    data = json.loads(text, parse_constant=_reject)
    if not isinstance(data, dict):
        raise ValueError(f"{what} is not an object")
    return data


def parse_floors(text):
    """{component: floor}, every floor a finite number."""
    floors = _object(text, "the floors file")
    for name, floor in floors.items():
        if type(floor) not in (int, float) or not math.isfinite(floor):
            raise ValueError(f"floor {name} is not a finite number")
    return floors


def parse_baseline(text):
    """{rule: {key: count}}, every count a non-negative integer."""
    baseline = _object(text, "the baseline")
    for rule, entries in baseline.items():
        if not isinstance(entries, dict):
            raise ValueError(f"baseline rule {rule} is not an object")
        if not all(type(count) is int and count >= 0 for count in entries.values()):
            raise ValueError(f"baseline rule {rule} has a count that is not a non-negative integer")
    return baseline


def lowered_floors(base, head):
    """One message per floor that went down or away."""
    found = [f"coverage floor {name} removed" for name in sorted(base.keys() - head.keys())]
    shared = sorted(base.keys() & head.keys())
    return found + [f"coverage floor {n} lowered {base[n]} -> {head[n]}" for n in shared if not head[n] >= base[n]]


def grown_baseline(base, head):
    """One message per baseline entry that is new or has a higher count."""
    found = []
    for rule, entries in sorted(head.items()):
        old = base.get(rule, {})
        for key, count in sorted(entries.items()):
            if key not in old:
                found.append(f"baseline {rule}: new entry {key} ({count})")
            elif not count <= old[key]:
                found.append(f"baseline {rule}: {key} raised {old[key]} -> {count}")
    return found
