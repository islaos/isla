#!/usr/bin/env python3
# The coverage ratchet: each component's line coverage against floors.json.
"""Compares each component's line coverage with its floor; a drop, a missing floor or missing data fails.

Usage: floor.py --data DIR --floors FILE [--update]
DIR holds one lcov file per component, <component>.info. --update raises
floors to what was measured (and adds new components); it never lowers one.
"""

import argparse
import json
import math
import sys
from pathlib import Path

# Points a component may fall below its floor. Only for suites shown to vary:
# isla-files measured 56.3 and 56.4 on identical sources (timing dependent
# paths in its job and watcher threads).
TOLERANCE = {"isla-files": 0.2}


def lcov_percent(text):
    """Line coverage, in percent with one decimal rounded down, of an lcov report."""
    totals = {"LF": 0, "LH": 0}
    for line in text.splitlines():
        key, _, value = line.partition(":")
        if key in totals:
            totals[key] += int(value)
    if not totals["LF"]:
        return None
    return math.floor(1000 * totals["LH"] / totals["LF"]) / 10


def compare(measured, floors):
    """One (component, floor, measured, status) row per component on either side."""
    rows = []
    for name in sorted(measured.keys() | floors.keys()):
        now, floor = measured.get(name), floors.get(name)
        if now is None:
            status = "no data"
        elif floor is None:
            status = "no floor"
        else:
            status = "ok" if now >= floor - TOLERANCE.get(name, 0) else "dropped"
        rows.append((name, floor, now, status))
    return rows


def raised(measured, floors):
    """The floors after an update: the higher of the old and the measured."""
    return {name: max(floors.get(name, 0), measured.get(name) or 0) for name in sorted(measured.keys() | floors.keys())}


def table(rows):
    """The rows as a Markdown table."""

    def cell(value):
        return "-" if value is None else f"{value:.1f}%"

    lines = ["| component | floor | lines | status |", "| --- | --- | --- | --- |"]
    lines += [f"| {n} | {cell(f)} | {cell(m)} | {s} |" for n, f, m, s in rows]
    return "\n".join(lines)


def _reject(constant):
    raise ValueError(f"{constant} is not a number")


def _unique(pairs):
    if len(dict(pairs)) != len(pairs):
        raise ValueError("a key appears twice")
    return dict(pairs)


def load_floors(text):
    """{component: floor}; NaN, infinities, non-numbers and repeated keys are refused."""
    floors = json.loads(text, parse_constant=_reject, object_pairs_hook=_unique)
    if not all(type(v) in (int, float) and math.isfinite(v) for v in floors.values()):
        raise ValueError("every floor must be a finite number")
    return floors


def read_data(folder):
    """{component: percent} from the folder's lcov files."""
    return {p.stem: lcov_percent(p.read_text()) for p in Path(folder).glob("*.info")}


def main(argv=None):
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--data", required=True)
    args.add_argument("--floors", required=True, type=Path)
    args.add_argument("--update", action="store_true")
    opts = args.parse_args(argv)
    measured = read_data(opts.data)
    floors = load_floors(opts.floors.read_text()) if opts.floors.exists() else {}
    if opts.update:
        floors = raised(measured, floors)
        opts.floors.write_text(json.dumps(floors, indent=2) + "\n")
    rows = compare(measured, floors)
    print(table(rows))
    return 0 if all(status == "ok" for *_, status in rows) else 1


if __name__ == "__main__":
    sys.exit(main())
