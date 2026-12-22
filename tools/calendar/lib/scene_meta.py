#!/usr/bin/env python3
# Reads the calendar mock's scenes (manifest order, parts/*/scenes.js): each scene's group, title, moment and crop, as TSV.
"""Usage: scene_meta.py [--mock DIR] [--base YYYY-MM-DD] [ID ...]

Prints "id<TAB>group<TAB>at<TAB>crop<TAB>title" per scene in the manifest's
order (shots/manifest.json): at is the scene's `at: [day, h, m, s]` as a
local ISO time (day 0 = base, default 2026-10-06), crop "X,Y,W,H" in
monitor px (the viewer's default 560,0,1440,810 unless the scene sets
`crop`; "full" for `crop: false`). compare_report.py imports `scenes()`.
"""

import argparse
import datetime
import json
import pathlib
import re

MOCK = pathlib.Path.home() / "isla-mocks/calendar-final"
DEFAULT_CROP = (560, 0, 1440, 810)
BOX = r"\{\s*x:\s*(\d+),\s*y:\s*(\d+),\s*w:\s*(\d+),\s*h:\s*(\d+)\s*\}"


def parse_js(text):
    """id -> (at list, crop tuple or None for full) from one scenes.js."""
    consts = {m[1]: tuple(int(v) for v in m.groups()[1:]) for m in re.finditer(r"const (\w+) = " + BOX, text)}
    out = {}
    for block in text.split("Cal.scene({")[1:]:
        sid = re.search(r"id: '([^']+)'", block)
        if not sid:
            continue
        at = re.search(r"at: \[([^\]]+)\]", block)
        crop = DEFAULT_CROP
        m = re.search(r"crop: (" + BOX + r"|\w+)", block)
        if m:
            word = m[1]
            if word == "false":
                crop = None
            elif word in consts:
                crop = consts[word]
            elif m[2]:
                crop = tuple(int(v) for v in m.groups()[1:5])
        out[sid[1]] = ([int(v) for v in at[1].split(",")] if at else [0, 9, 52], crop)
    return out


def iso(at, base):
    day, h, m, s = (at + [0, 0, 0, 0])[:4]
    t = datetime.datetime.fromisoformat(base) + datetime.timedelta(days=day, hours=h, minutes=m, seconds=s)
    return t.strftime("%Y-%m-%dT%H:%M:%S")


def scenes(mock=MOCK, base="2026-10-06"):
    """[{id, group, title, at, crop}] in the manifest's order."""
    mock = pathlib.Path(mock)
    found = {}
    for js in sorted(mock.glob("parts/**/scenes.js")):
        found.update(parse_js(js.read_text()))
    rows = []
    for s in json.loads((mock / "shots" / "manifest.json").read_text()):
        at, crop = found.get(s["id"], ([0, 9, 52], DEFAULT_CROP))
        rows.append({"id": s["id"], "group": s["group"], "title": s["title"], "at": iso(at, base), "crop": crop})
    return rows


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--mock", default=str(MOCK))
    p.add_argument("--base", default="2026-10-06")
    p.add_argument("ids", nargs="*")
    a = p.parse_args()
    for s in scenes(a.mock, a.base):
        if a.ids and s["id"] not in a.ids:
            continue
        crop = ",".join(map(str, s["crop"])) if s["crop"] else "full"
        print("\t".join([s["id"], s["group"], s["at"], crop, s["title"]]))


if __name__ == "__main__":
    main()
