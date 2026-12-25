# Curves for compare_traces.py: resampling a movement at 60 Hz, its settle time, overshoot and RMS error, the best alignment, and the SVG plot.
import math

STEP = 1000 / 60
SETTLE = 0.5
COLOURS = {"w": "#8caaee", "h": "#a6d189", "r": "#e5c890", "dx": "#f4b8e4"}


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
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(pad(a), pad(b), strict=True)) / n) if n else 0.0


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
    parts = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="sans-serif" font-size="11">'
    ]
    parts.append(
        f'<rect width="{W}" height="{H}" fill="#15161c"/><text x="{M}" y="20" fill="#d8dbe6" font-size="13">{name}: mock solid, shell dashed</text>'
    )
    for v in (lo, hi):
        parts.append(f'<text x="4" y="{sy(v) + 4:.1f}" fill="#8b8fa3">{v:.0f}</text>')
    parts.append(f'<text x="{W - M - 60}" y="{H - 12}" fill="#8b8fa3">{(n - 1) * STEP:.0f} ms</text>')
    for f in fields:
        for d, dash in ((mock, ""), (shell, ' stroke-dasharray="5 4"')):
            pts = " ".join(f"{sx(i):.1f},{sy(v):.1f}" for i, v in enumerate(d[f]))
            parts.append(f'<polyline fill="none" stroke="{COLOURS[f]}" stroke-width="1.6"{dash} points="{pts}"/>')
        parts.append(f'<text x="{W - M + 4}" y="{sy(mock[f][-1]) + 4:.1f}" fill="{COLOURS[f]}">{f}</text>')
    return "\n".join(parts + ["</svg>"])
