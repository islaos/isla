# Isla icon glyphs: the 24-unit layers (Simple Icons paths, a potrace trace, drawn marks) generate.py composes.
import math
import os

import svgpath as P

HERE = os.path.dirname(os.path.abspath(__file__))
SI = os.path.join(HERE, "glyphs")


def si(name):
    s = open(os.path.join(SI, name + ".svg")).read()
    d = s.split(' d="', 1)[1].split('"', 1)[0]
    return P.parse(d)


def circle(cx, cy, r, cw=True):
    sw = 1 if cw else 0
    return P.parse(
        "M%s %sA%s %s 0 1 %d %s %sA%s %s 0 1 %d %s %sZ"
        % (cx - r, cy, r, r, sw, cx + r, cy, r, r, sw, cx - r, cy)
    )


def poly(pts):
    return P.parse("M" + "L".join("%.3f %.3f" % p for p in pts) + "Z")


# ---------------------------------------------------------------- glyphs
# A glyph is a list of layers: (cmds, kind) where kind is "fill" or
# ("stroke", width, cap). Colors are given per layer by the app entry.


def g_si(name, groups=None):
    """Simple Icons path; `groups` maps subpath indexes to layers."""
    cmds = si(name)
    if groups is None:
        return [(cmds, "fill")]
    subs = P.subpaths(cmds)
    return [([c for i in g for c in subs[i]], "fill") for g in groups]


def g_files():
    back = P.parse(
        "M2 6.5A2.5 2.5 0 0 1 4.5 4H9.1A2 2 0 0 1 10.6 4.7L12.3 6.5H19.5A2.5 2.5 0 0 1 22 9V17.5"
        "A2.5 2.5 0 0 1 19.5 20H4.5A2.5 2.5 0 0 1 2 17.5Z"
    )
    front = P.parse(
        "M2 10A1.5 1.5 0 0 1 3.5 8.5H20.5A1.5 1.5 0 0 1 22 10V17.5A2.5 2.5 0 0 1 19.5 20H4.5"
        "A2.5 2.5 0 0 1 2 17.5Z"
    )
    return [(back, "fill"), (front, "fill")]


def g_solaar():
    # A hub with six spokes, Solaar's receiver mark, drawn fresh.
    cmds = circle(12, 12, 5.4, True) + circle(12, 12, 3.1, False) + circle(12, 12, 1.5, True)
    for k in range(6):
        t = math.radians(60 * k)
        ux, uy = math.cos(t), math.sin(t)
        nx, ny = -uy, ux
        r1, r2, w1, w2 = 4.6, 11.4, 2.7, 4.2
        pts = [
            (12 + ux * r1 + nx * w1 / 2, 12 + uy * r1 + ny * w1 / 2),
            (12 + ux * r2 + nx * w2 / 2, 12 + uy * r2 + ny * w2 / 2),
            (12 + ux * r2 - nx * w2 / 2, 12 + uy * r2 - ny * w2 / 2),
            (12 + ux * r1 - nx * w1 / 2, 12 + uy * r1 - ny * w1 / 2),
        ]
        cmds += poly(pts)
    return [(cmds, "fill")]


def g_keychron():
    ring = P.parse("M19.6 6.8A9.5 9.5 0 1 0 19.6 17.2")
    k = P.parse("M9.4 7.2V16.8M15.6 7.2L10.2 12L15.6 16.8")
    return [(ring, ("stroke", 2.3, "round")), (k, ("stroke", 2.3, "round"))]


def g_traced(name, flip_h):
    """A potrace path (0.1 units, y up); normalized into the 24 box."""
    d = open(os.path.join(SI, name + ".svg")).read().split(' d="', 1)[1].split('"', 1)[0].replace("\n", " ")
    cmds = P.transform(P.parse(d), 0.1, 0, flip_h, flip=True)
    x0, y0, x1, y1 = P.bbox(cmds)
    s = 24 / max(x1 - x0, y1 - y0)
    cmds = P.transform(cmds, s, -x0 * s, -y0 * s)
    w, h = (x1 - x0) * s, (y1 - y0) * s
    return [(P.transform(cmds, 1, (24 - w) / 2, (24 - h) / 2), "fill")]
