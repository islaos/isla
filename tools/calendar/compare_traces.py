#!/usr/bin/env python3
# Compares the calendar's sandbox frame traces with the mock's per named motion (tools/gestures/compare_traces.py's metrics and SVG plots).
"""Usage: tools/calendar/compare_traces.py [--dir DIR] [--out DIR] [MOTION ...]

Reads DIR/shell-MOTION.jsonl (trace-shell.sh) and DIR/mock-SCENE.jsonl (trace-mock.sh, SCENE from
motions.steps), DIR default /tmp/calendar-compare/traces; no MOTION: every motion and alias of
motions.steps whose shell trace exists. An alias compares another movement of its source motion's
shell trace. The metrics are tools/gestures/compare_traces.py's: per field (w, h, r; a bubble's dx
too) the settle time, overshoot, start and final values, the RMS difference over time and as a
fraction of the travel. Writes OUT/MOTION.svg (default OUT /tmp/calendar-compare/motion) and
OUT/summary.tsv, which compare_report.py links under the mock scene.
"""

import argparse
import pathlib
import shutil
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "gestures"))
import compare_traces as gestures  # noqa: E402


def motions():
    """name -> (spec as gestures.compare takes it, source motion of the shell trace)."""
    out = {}
    for line in (HERE / "motions.steps").read_text().splitlines():
        w = line.split()
        if w[:1] == ["motion"]:
            w = w[:2] + [w[1]] + w[2:]
        elif w[:1] != ["alias"]:
            continue
        align, window = (w[7] if len(w) > 7 else "onset"), (int(w[8]) if len(w) > 8 else 0)
        out[w[1]] = ((w[3], w[4], int(w[5]), int(w[6]), align, window), w[2])
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dir", default="/tmp/calendar-compare/traces")
    p.add_argument("--out", default="/tmp/calendar-compare/motion")
    p.add_argument("motions", nargs="*")
    a = p.parse_args()
    tdir, odir = pathlib.Path(a.dir), pathlib.Path(a.out)
    odir.mkdir(parents=True, exist_ok=True)
    table = motions()
    names = a.motions or [n for n, (_, src) in table.items() if (tdir / f"shell-{src}.jsonl").is_file()]
    summary = odir / "summary.tsv"
    keep = {} if not summary.is_file() else {ln.split("\t")[0]: ln for ln in summary.read_text().splitlines() if ln}
    for name in names:
        if name not in table:
            print(f"{name}: unknown motion")
            continue
        spec, src = table[name]
        if src != name and (tdir / f"shell-{src}.jsonl").is_file():
            shutil.copyfile(tdir / f"shell-{src}.jsonl", tdir / f"shell-{name}.jsonl")
        row, text = gestures.compare(name, spec, tdir, odir)
        print(text)
        if row:
            keep[name] = row
            print(f"  plot: {odir / (name + '.svg')}")
    rows = "".join(v + "\n" for k, v in sorted(keep.items()) if k != "motion")
    summary.write_text("motion\tscene\tmetrics\n" + rows)


if __name__ == "__main__":
    main()
