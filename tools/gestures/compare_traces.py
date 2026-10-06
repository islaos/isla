#!/usr/bin/env python3
# Aligns a sandbox frame trace with the mock's for a named motion: settle time, overshoot, RMS error, and an SVG plot.
"""Usage: tools/gestures/compare_traces.py [--dir DIR] [--out DIR] [MOTION ...]

Reads DIR/shell-MOTION.jsonl (trace-shell.sh) and DIR/mock-SCENE.jsonl (trace-mock.sh, SCENE from
motions.steps), DIR default /tmp/gestures-compare/traces; no MOTION: every motion with both traces.
The subject (motions.steps) gives the series: pill w, h, r; bubble:KEY w, h, r and dx (x minus its
final x); ear dx and w. Each trace is cut at the start of its Nth movement (the first frame that
changes after 150 ms still), until the next one, and resampled at 60 Hz holding the last value.
Prints per field: settle (ms until it stays within 0.5 px of its final value), overshoot (px past
the final value, in the direction of travel), final values, and the RMS difference over time.
Writes OUT/MOTION.svg (default OUT /tmp/gestures-compare/motion) and OUT/summary.tsv, which
compare_report.py links under the mock scene.
"""

import argparse
import json
import math
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
STEP = 1000 / 60
STILL_MS, EPS, SETTLE = 150, 0.05, 0.5
FIELDS = {"pill": ("w", "h", "r"), "bubble": ("w", "h", "r", "dx"), "ear": ("dx", "w")}
COLOURS = {"w": "#8caaee", "h": "#a6d189", "r": "#e5c890", "dx": "#f4b8e4"}


def motions():
    """name -> (subject, mock scene, mock segment, shell segment)."""
    out = {}
    for line in (HERE / "motions.steps").read_text().splitlines():
        w = line.split()
        if w[:1] == ["motion"]:
            out[w[1]] = (w[2], w[3], int(w[4]), int(w[5]))
    return out


def pick(frame, subject):
    """The subject's raw values in one frame, or None when absent."""
    kind, _, key = subject.partition(":")
    if kind == "pill":
        return {f: float(frame.get(f, 0)) for f in ("w", "h", "r")}
    rects = [b for b in frame.get("bubbles") or [] if b.get("kind") == kind and (not key or b.get("key") == key)]
    if not rects:
        return None
    b = rects[-1]
    return {"w": b["w"], "h": b["h"], "r": b.get("r", 0), "x": b["x"]}


def series(path, subject):
    """[(ms, values)] for the frames where the subject exists."""
    out = []
    for line in pathlib.Path(path).read_text().splitlines():
        if line.strip():
            f = json.loads(line)
            v = pick(f, subject)
            if v is not None:
                out.append((float(f["ms"]), v))
    return out


def segment(s, n):
    """Frames of the nth movement: from its first changing frame to the next movement."""
    onsets, still_since = [], -math.inf
    for i in range(1, len(s)):
        moved = any(abs(s[i][1][k] - s[i - 1][1][k]) > EPS for k in s[i][1])
        if moved and s[i - 1][0] - still_since >= STILL_MS:
            onsets.append(i - 1)
        if moved:
            still_since = s[i][0]
    if len(onsets) < n:
        return None
    end = onsets[n] if len(onsets) > n else len(s)
    return s[onsets[n - 1] : end]


def resample(seg, fields):
    """{field: [value every 1/60 s from the onset]}, dx relative to the final x."""
    t0, t1 = seg[0][0], seg[-1][0]
    fx = seg[-1][1]["x"] if "x" in seg[-1][1] else 0
    out = {f: [] for f in fields}
    j = 0
    for k in range(int((t1 - t0) / STEP) + 1):
        t = t0 + k * STEP
        while j + 1 < len(seg) and seg[j + 1][0] <= t:
            j += 1
        v = seg[j][1]
        for f in fields:
            out[f].append(v["x"] - fx if f == "dx" else v[f])
    return out


def stats(vals):
    final, start = vals[-1], vals[0]
    last_off = max((i for i, v in enumerate(vals) if abs(v - final) > SETTLE), default=-1)
    d = math.copysign(1, final - start) if final != start else 0
    over = max((d * (v - final) for v in vals), default=0) if d else 0
    return {"settle": (last_off + 1) * STEP, "over": max(0.0, over), "final": final, "start": start}


def rms(a, b):
    n = max(len(a), len(b))
    pad = lambda v: v + [v[-1]] * (n - len(v))  # noqa: E731
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(pad(a), pad(b))) / n) if n else 0.0


def svg(name, fields, shell, mock):
    W, H, M = 760, 360, 40
    n = max(len(next(iter(shell.values()))), len(next(iter(mock.values()))))
    vals = [v for d in (shell, mock) for f in fields for v in d[f]]
    lo, hi = min(vals), max(vals)
    hi = hi if hi > lo else lo + 1
    sx = lambda i: M + i * (W - 2 * M) / max(1, n - 1)  # noqa: E731
    sy = lambda v: H - M - (v - lo) * (H - 2 * M) / (hi - lo)  # noqa: E731
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="sans-serif" font-size="11">']
    parts.append(f'<rect width="{W}" height="{H}" fill="#15161c"/><text x="{M}" y="20" fill="#d8dbe6" font-size="13">{name}: mock solid, shell dashed</text>')
    for v in (lo, hi):
        parts.append(f'<text x="4" y="{sy(v) + 4:.1f}" fill="#8b8fa3">{v:.0f}</text>')
    parts.append(f'<text x="{W - M - 60}" y="{H - 12}" fill="#8b8fa3">{(n - 1) * STEP:.0f} ms</text>')
    for f in fields:
        for d, dash in ((mock, ""), (shell, ' stroke-dasharray="5 4"')):
            pts = " ".join(f"{sx(i):.1f},{sy(v):.1f}" for i, v in enumerate(d[f]))
            parts.append(f'<polyline fill="none" stroke="{COLOURS[f]}" stroke-width="1.6"{dash} points="{pts}"/>')
        parts.append(f'<text x="{W - M + 4}" y="{sy(mock[f][-1]) + 4:.1f}" fill="{COLOURS[f]}">{f}</text>')
    return "\n".join(parts + ["</svg>"])


def compare(name, spec, tdir, odir):
    subject, scene, mseg, sseg = spec
    fields = FIELDS[subject.partition(":")[0]]
    segs = {}
    for side, path, n in (("shell", tdir / f"shell-{name}.jsonl", sseg), ("mock", tdir / f"mock-{scene}.jsonl", mseg)):
        if not path.is_file():
            return None, f"{name}: no {side} trace {path}"
        seg = segment(series(path, subject), n)
        if not seg or len(seg) < 2:
            return None, f"{name}: {side} trace has no movement {n} of {subject}"
        segs[side] = resample(seg, fields)
    lines = [f"{name} ({subject}; mock {scene}):"]
    cells = []
    for f in fields:
        s, m = stats(segs["shell"][f]), stats(segs["mock"][f])
        e = rms(segs["shell"][f], segs["mock"][f])
        lines.append(
            f"  {f:>2}: settle shell {s['settle']:4.0f} ms mock {m['settle']:4.0f} ms | overshoot shell {s['over']:5.1f} mock {m['over']:5.1f} px"
            f" | final shell {s['final']:6.1f} mock {m['final']:6.1f} | rms {e:5.1f} px"
        )
        cells.append(f"{f} settle {s['settle']:.0f}/{m['settle']:.0f} ms, over {s['over']:.1f}/{m['over']:.1f}, rms {e:.1f}")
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
