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
import json
import math
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
STEP = 1000 / 60
STILL_MS, EPS, SETTLE = 150, 0.05, 0.5
FIELDS = {"pill": ("w", "h", "r"), "bubble": ("w", "h", "r", "dx"), "ear": ("dx", "w")}
COLOURS = {"w": "#8caaee", "h": "#a6d189", "r": "#e5c890", "dx": "#f4b8e4"}


def motions():
    """name -> (subject, mock scene, mock segment, shell segment, align, window ms or 0)."""
    out = {}
    for line in (HERE / "motions.steps").read_text().splitlines():
        w = line.split()
        if w[:1] == ["motion"]:
            align, window = (w[6] if len(w) > 6 else "onset"), (int(w[7]) if len(w) > 7 else 0)
            out[w[1]] = (w[2], w[3], int(w[4]), int(w[5]), align, window)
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
    """[(ms, values, gesture)] for the frames where the subject exists."""
    out = []
    for line in pathlib.Path(path).read_text().splitlines():
        if line.strip():
            f = json.loads(line)
            v = pick(f, subject)
            if v is not None:
                out.append((float(f["ms"]), v, bool(f.get("gesture"))))
    return out


def movements(s):
    """(moved per frame, onsets): an onset is the last still frame before a change that follows
    at least 150 ms without one."""
    moved = [False] + [any(abs(s[i][1][k] - s[i - 1][1][k]) > EPS for k in s[i][1]) for i in range(1, len(s))]
    onsets, still_since = [], -math.inf
    for i in range(1, len(s)):
        if moved[i] and s[i - 1][0] - still_since >= STILL_MS:
            onsets.append(i - 1)
        if moved[i]:
            still_since = s[i][0]
    return moved, onsets


def released(s, start):
    """The last pressed frame before the pointer lets go, from `start` on; when the pointer was
    already let go by `start` (the subject only moves after the release), the last pressed frame
    before it; None without any press."""
    after = next((i - 1 for i in range(max(1, start), len(s)) if s[i - 1][2] and not s[i][2]), None)
    if after is not None:
        return after
    return next((i for i in range(min(start, len(s) - 1), -1, -1) if s[i][2]), None)


def segment(s, n, align, window):
    """(frames, lead ms) of the nth movement: from its onset (or, aligned on "release", the last
    pressed frame from there on) to the next movement or `window` ms, whichever comes first; lead
    is its start minus the first movement's onset."""
    moved, onsets = movements(s)
    if len(onsets) < n:
        return None, 0
    start = onsets[n - 1] if align != "release" else released(s, onsets[n - 1])
    if start is None:
        return None, 0
    # The movement under way from the start (a release may come after a still hold, so
    # its own onset can sit just after the start) runs until the next onset.
    first = next((i for i in range(start + 1, len(s)) if moved[i]), len(s))
    end = next((o for o in onsets if o >= first), len(s))
    if window:
        end = next((i for i in range(start, end) if s[i][0] - s[start][0] > window), end)
    return s[start:end], s[start][0] - s[onsets[0]][0]


def resample(seg, fields, shift=0.0):
    """{field: [value every 1/60 s from the onset + shift ms]}, linear between frames and
    clamped at the ends, dx relative to the final x."""
    t0, t1 = seg[0][0], seg[-1][0]
    fx = seg[-1][1].get("x", 0)
    out = {f: [] for f in fields}
    j = 0
    for k in range(int((t1 - t0) / STEP) + 1):
        t = min(max(t0 + shift + k * STEP, t0), t1)
        while j + 2 < len(seg) and seg[j + 1][0] <= t:
            j += 1
        (ta, a, _), (tb, b, _) = seg[j], seg[min(j + 1, len(seg) - 1)]
        u = (t - ta) / (tb - ta) if tb > ta else 0.0
        for f in fields:
            va, vb = (a["x"] - fx, b["x"] - fx) if f == "dx" else (a[f], b[f])
            out[f].append(va + (vb - va) * min(max(u, 0.0), 1.0))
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


def progress(vals):
    """The curve as a fraction of its travel (0 start, 1 final), or None when it barely moves."""
    d = vals[-1] - vals[0]
    return [(v - vals[0]) / d for v in vals] if abs(d) > 1 else None


def aligned(seg, fields, mock):
    """(shell curves, shift ms): the onset is only known to a frame on each side, so the shell is
    shifted by up to one frame either way to the offset with the least summed RMS against the mock."""
    best = None
    for shift in range(-17, 18):
        cur = resample(seg, fields, shift)
        err = sum(rms(cur[f], mock[f]) for f in fields)
        if best is None or err < best[0]:
            best = (err, cur, shift)
    return best[1], best[2]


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
    lead = f"starts {leads['shell']:.0f}/{leads['mock']:.0f} ms after the first movement" if sseg > 1 or mseg > 1 else ""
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
        cells.append(f"{f} settle {s['settle']:.0f}/{m['settle']:.0f} ms, over {s['over']:.1f}/{m['over']:.1f}, rms {e:.1f} (travel {en:.1f})")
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
