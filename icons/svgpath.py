"""Minimal SVG path parser: split into subpaths and bake an affine
(scale + translate, optional y flip) into the coordinates."""
import re

ARITY = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}
NUM = re.compile(r"[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")


def tokenize(d):
    i, n = 0, len(d)
    out = []
    cmd = None
    argi = 0
    while i < n:
        c = d[i]
        if c.isspace() or c == ",":
            i += 1
            continue
        if c.isalpha():
            out.append(c)
            cmd = c
            argi = 0
            i += 1
            continue
        # arc flags may be packed ("011"), single digit each
        if cmd in ("a", "A") and argi % 7 in (3, 4):
            out.append(float(c))
            argi += 1
            i += 1
            continue
        m = NUM.match(d, i)
        if not m:
            raise ValueError("bad path at %d: %r" % (i, d[i : i + 20]))
        out.append(float(m.group()))
        argi += 1
        i = m.end()
    return out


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
        a = toks[i : i + k]
        i += k
        if U == "M":
            x, y = a
            if rel:
                x += cx
                y += cy
            res.append(("M", [x, y]))
            cx, cy = sx, sy = x, y
            cmd = "l" if rel else "L"
        elif U == "L" or U == "T":
            x, y = a
            if rel:
                x += cx
                y += cy
            res.append((U, [x, y]))
            cx, cy = x, y
        elif U == "H":
            x = a[0] + (cx if rel else 0)
            res.append(("L", [x, cy]))
            cx = x
        elif U == "V":
            y = a[0] + (cy if rel else 0)
            res.append(("L", [cx, y]))
            cy = y
        elif U in ("C", "S", "Q"):
            pts = list(a)
            if rel:
                pts = [v + (cx if j % 2 == 0 else cy) for j, v in enumerate(pts)]
            res.append((U, pts))
            cx, cy = pts[-2], pts[-1]
        elif U == "A":
            rx, ry, rot, large, sweep, x, y = a
            if rel:
                x += cx
                y += cy
            res.append(("A", [rx, ry, rot, large, sweep, x, y]))
            cx, cy = x, y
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
