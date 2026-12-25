#!/usr/bin/env python3
# Aligns a sandbox frame trace with the mock's for a named motion: settle time, overshoot, RMS error, and an SVG plot.
"""Usage: tools/gestures/compare_traces.py [--dir DIR] [--out DIR] [MOTION ...]

Reads DIR/shell-MOTION.jsonl (trace-shell.sh) and DIR/mock-SCENE.jsonl (trace-mock.sh, SCENE from
motions.steps), DIR default /tmp/gestures-compare/traces; no MOTION: every motion with both traces.
The subject (motions.steps) gives the series: pill w, h, r; bubble:KEY w, h, r and dx (x minus its
final x); ear dx and w. Each trace is cut at the start of its Nth movement (the first frame that
changes after 150 ms still) until the next one, or after WINDOW ms (motions.steps) when the mock's
steps come faster than the motion settles, and resampled at 60 Hz, linear between frames.
With ALIGN "release" (motions.steps) the cut starts instead where the pointer lets go (the trace's
`gesture` flag falls) after that onset, so a drag's input timing does not count, only the spring.
An onset is only known to a frame, so the shell curve is shifted by up to 17 ms either way to the
offset that fits the mock best (printed). Prints per field: settle (ms until it stays within
0.5 px of its final value), overshoot (px past the final value, in the direction of travel), start
and final values, the RMS difference over time and the RMS difference of the two curves as
fractions of their own travel, in px of the mock's travel (it tells a different spring from a
different end size, e.g. sandbox content). For the Nth movement, N > 1, it also prints how long
after the first movement it starts (a hold or dwell time). Writes OUT/MOTION.svg (default OUT
/tmp/gestures-compare/motion) and OUT/summary.tsv, which compare_report.py links under the mock
scene.
"""

import argparse
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / "lib"))
from trace_curves import aligned, progress, resample, rms, stats, svg  # noqa: E402
from trace_series import segment, series  # noqa: E402

FIELDS = {"pill": ("w", "h", "r"), "bubble": ("w", "h", "r", "dx"), "ear": ("dx", "w")}


def motions():
    """name -> (subject, mock scene, mock segment, shell segment, align, window ms or 0)."""
    out = {}
    for line in (HERE / "motions.steps").read_text().splitlines():
        w = line.split()
        if w[:1] == ["motion"]:
            align, window = (w[6] if len(w) > 6 else "onset"), (int(w[7]) if len(w) > 7 else 0)
            out[w[1]] = (w[2], w[3], int(w[4]), int(w[5]), align, window)
    return out


def compare(name, spec, tdir, odir):
    subject, scene, mseg, sseg, align, window = spec
    fields = FIELDS[subject.partition(":")[0]]
    segs, leads = {}, {}
    for side, path, n in (("mock", tdir / f"mock-{scene}.jsonl", mseg), ("shell", tdir / f"shell-{name}.jsonl", sseg)):
        if not path.is_file():
            return None, f"{name}: no {side} trace {path}"
        seg, leads[side] = segment(series(path, subject), n, align, window)
        if not seg or len(seg) < 2:
            return None, f"{name}: {side} trace has no movement {n} of {subject} (align {align})"
        if side == "mock":
            segs[side], shift = resample(seg, fields), 0
        else:
            segs[side], shift = aligned(seg, fields, segs["mock"])
    head = f"{name} ({subject}; mock {scene}; align {align}{f', window {window} ms' if window else ''}; shell shifted {shift:+d} ms)"
    lead = (
        f"starts {leads['shell']:.0f}/{leads['mock']:.0f} ms after the first movement" if sseg > 1 or mseg > 1 else ""
    )
    lines, cells = [head + (f"; {lead}" if lead else "") + ":"], [lead] if lead else []
    for f in fields:
        s, m = stats(segs["shell"][f]), stats(segs["mock"][f])
        e = rms(segs["shell"][f], segs["mock"][f])
        ps, pm = progress(segs["shell"][f]), progress(segs["mock"][f])
        en = rms(ps, pm) * abs(m["final"] - m["start"]) if ps and pm else e
        lines.append(
            f"  {f:>2}: settle shell {s['settle']:4.0f} ms mock {m['settle']:4.0f} ms | overshoot shell {s['over']:5.1f} mock {m['over']:5.1f} px"
            f" | {s['start']:6.1f} -> {s['final']:6.1f} shell, {m['start']:6.1f} -> {m['final']:6.1f} mock | rms {e:5.1f} px, of the travel {en:5.1f} px"
        )
        cells.append(
            f"{f} settle {s['settle']:.0f}/{m['settle']:.0f} ms, over {s['over']:.1f}/{m['over']:.1f}, rms {e:.1f} (travel {en:.1f})"
        )
    (odir / f"{name}.svg").write_text(svg(name, fields, segs["shell"], segs["mock"]))
    return f"{name}\t{scene}\t(shell/mock) " + "; ".join(cells), "\n".join(lines)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dir", default="/tmp/gestures-compare/traces")
    p.add_argument("--out", default="/tmp/gestures-compare/motion")
    p.add_argument("motions", nargs="*")
    a = p.parse_args()
    tdir, odir = pathlib.Path(a.dir), pathlib.Path(a.out)
    odir.mkdir(parents=True, exist_ok=True)
    table = motions()
    names = a.motions or [n for n in table if (tdir / f"shell-{n}.jsonl").is_file()]
    summary = odir / "summary.tsv"
    keep = {} if not summary.is_file() else {ln.split("\t")[0]: ln for ln in summary.read_text().splitlines() if ln}
    for name in names:
        if name not in table:
            print(f"{name}: unknown motion")
            continue
        row, text = compare(name, table[name], tdir, odir)
        print(text)
        if row:
            keep[name] = row
            print(f"  plot: {odir / (name + '.svg')}")
    summary.write_text("motion\tscene\tmetrics\n" + "".join(v + "\n" for k, v in sorted(keep.items()) if k != "motion"))


if __name__ == "__main__":
    main()
