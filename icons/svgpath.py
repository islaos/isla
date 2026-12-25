# Minimal SVG path parser for generate.py: subpaths and baked affine transforms.
"""Minimal SVG path parser: split into subpaths and bake an affine
(scale + translate, optional y flip) into the coordinates."""

from svgtok import tokenize

ARITY = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}


def _absolute(x, y, rel, cx, cy):
    return (x + cx, y + cy) if rel else (x, y)


def _segment(U, a, rel, cx, cy):
    """One non-Z command as (CMD, args) in absolute coordinates."""
    if U in ("M", "L", "T"):
        return (U, list(_absolute(a[0], a[1], rel, cx, cy)))
    if U == "H":
        return ("L", [a[0] + (cx if rel else 0), cy])
    if U == "V":
        return ("L", [cx, a[0] + (cy if rel else 0)])
    if U == "A":
        x, y = _absolute(a[5], a[6], rel, cx, cy)
        return ("A", [*a[:5], x, y])
    pts = list(a)  # C, S, Q
    if rel:
        pts = [v + (cx if j % 2 == 0 else cy) for j, v in enumerate(pts)]
    return (U, pts)


def parse(d):
    """Returns a list of (CMD, args) in absolute coordinates."""
    toks = tokenize(d)
    res = []
    i = 0
    cx = cy = sx = sy = 0.0
    cmd = None
    while i < len(toks):
        t = toks[i]
        if isinstance(t, str):
            cmd = t
            i += 1
            if cmd in "Zz":
                res.append(("Z", []))
                cx, cy = sx, sy
                continue
        U = cmd.upper()
        rel = cmd.islower()
        k = ARITY[U]
        seg = _segment(U, toks[i : i + k], rel, cx, cy)
        i += k
        res.append(seg)
        cx, cy = seg[1][-2], seg[1][-1]
        if U == "M":
            sx, sy = cx, cy
            cmd = "l" if rel else "L"
    return res


def subpaths(cmds):
    out = []
    for c in cmds:
        if c[0] == "M" or not out:
            out.append([])
        out[-1].append(c)
    return out


def fmt(v):
    s = ("%.3f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def transform(cmds, s, tx, ty, flip=False):
    sy = -s if flip else s
    out = []
    for U, a in cmds:
        if U == "Z":
            out.append((U, []))
        elif U == "A":
            rx, ry, rot, large, sweep, x, y = a
            if flip:
                sweep = 1 - sweep
                rot = -rot
            out.append((U, [rx * s, ry * s, rot, large, sweep, x * s + tx, y * sy + ty]))
        else:
            out.append((U, [v * s + tx if j % 2 == 0 else v * sy + ty for j, v in enumerate(a)]))
    return out


def serialize(cmds):
    parts = []
    for U, a in cmds:
        if U == "A":
            rx, ry, rot, large, sweep, x, y = a
            parts.append("A%s %s %s %d %d %s %s" % (fmt(rx), fmt(ry), fmt(rot), large, sweep, fmt(x), fmt(y)))
        else:
            parts.append(U + " ".join(fmt(v) for v in a))
    return "".join(parts)


def bbox(cmds):
    xs, ys = [], []
    for U, a in cmds:
        if U == "A":
            xs.append(a[5])
            ys.append(a[6])
        else:
            xs += a[0::2]
            ys += a[1::2]
    return min(xs), min(ys), max(xs), max(ys)
