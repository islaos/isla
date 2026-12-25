# Path builders for generate.py: the continuous-corner tile and Isla's own notch icon.
"""Shapes generate.py draws on the canvas itself rather than from a glyph:
the tile squircle every style shares and Isla's icon, the hanging pill."""

import math

import svgpath as P

LAGUNA = "#49a2fe"

# Isla's icon per canvas size. On a tile the notch hangs from the top edge,
# clipped to the tile: (x, y, width, height, shoulder) with concave
# shoulders 9/32 of its height, and a Laguna dot on the light tile. Mono has
# no tile, so a bar stands for the screen's edge: (x, y, width, thickness),
# with the notch under it (shoulders snapped to the grid). The 18-unit tile
# drops the shoulders and the dot.
ISLA = {
    48: dict(tile=(14, 0, 20, 12, 3.375), dot=2.2, bar=(5, 16.25, 38, 2.5), mono=(13, 18.75, 22, 13, 4)),
    18: dict(tile=(3.5, 0, 11, 5.5, 0), dot=0, bar=(1, 5.5, 16, 1.5), mono=(4.5, 7, 9, 5.5, 1.5)),
}


def squircle(x, y, S, R, xi=0.6):
    """Figma-style smoothed rounded square (continuous corners)."""
    p = (1 + xi) * R
    arc = math.radians(90 * (1 - xi))
    asl = math.sin(arc / 2) * R * math.sqrt(2)
    alpha = math.radians((90 - 90 * (1 - xi)) / 2)
    p34 = R * math.tan(alpha / 2)
    beta = math.radians(45 * xi)
    c = p34 * math.cos(beta)
    d = c * math.tan(beta)
    b = (p - asl - c - d) / 3
    a = 2 * b
    f = P.fmt
    W_, H_ = S, S
    s = (
        f"M{f(x + W_ - p)} {f(y)}"
        f"c{f(a)} 0 {f(a + b)} 0 {f(a + b + c)} {f(d)}"
        f"a{f(R)} {f(R)} 0 0 1 {f(asl)} {f(asl)}"
        f"c{f(d)} {f(c)} {f(d)} {f(b + c)} {f(d)} {f(a + b + c)}"
        f"L{f(x + W_)} {f(y + H_ - p)}"
        f"c0 {f(a)} 0 {f(a + b)} {f(-d)} {f(a + b + c)}"
        f"a{f(R)} {f(R)} 0 0 1 {f(-asl)} {f(asl)}"
        f"c{f(-c)} {f(d)} {f(-(b + c))} {f(d)} {f(-(a + b + c))} {f(d)}"
        f"L{f(x + p)} {f(y + H_)}"
        f"c{f(-a)} 0 {f(-(a + b))} 0 {f(-(a + b + c))} {f(-d)}"
        f"a{f(R)} {f(R)} 0 0 1 {f(-asl)} {f(-asl)}"
        f"c{f(-d)} {f(-c)} {f(-d)} {f(-(b + c))} {f(-d)} {f(-(a + b + c))}"
        f"L{f(x)} {f(y + p)}"
        f"c0 {f(-a)} 0 {f(-(a + b))} {f(d)} {f(-(a + b + c))}"
        f"a{f(R)} {f(R)} 0 0 1 {f(asl)} {f(-asl)}"
        f"c{f(c)} {f(-d)} {f(b + c)} {f(-d)} {f(a + b + c)} {f(-d)}Z"
    )
    return P.serialize(P.parse(s))


def notch(x, y, w, h, shoulder):
    """The hanging pill: flat top at y, bottom radius h/2, and when
    `shoulder` is set, concave fillets joining it to the edge above."""
    f = P.fmt
    r = h / 2
    x1, ym = x + w, y + h - r
    d = (
        f"M{f(x)} {f(y)}H{f(x1)}V{f(ym)}A{f(r)} {f(r)} 0 0 1 {f(x1 - r)} {f(y + h)}"
        f"H{f(x + r)}A{f(r)} {f(r)} 0 0 1 {f(x)} {f(ym)}Z"
    )
    if shoulder:
        s, sy = f(shoulder), f(y + shoulder)
        d += f"M{f(x)} {f(y)}V{sy}A{s} {s} 0 0 0 {f(x - shoulder)} {f(y)}Z"
        d += f"M{f(x1)} {f(y)}V{sy}A{s} {s} 0 0 1 {f(x1 + shoulder)} {f(y)}Z"
    return d


def isla_mark(doc, style, m):
    """Draws Isla's icon on a Doc whose tile (if any) is already laid."""
    f = P.fmt
    p = ISLA[doc.S]
    if style == "mono":
        x, y, w, t = p["bar"]
        bar = f"M{f(x)} {f(y)}H{f(x + w)}V{f(y + t)}H{f(x)}Z"
        doc.body.append('<path d="%s" fill="#fff"/>' % (bar + notch(*p["mono"])))
        return
    clip = doc.clip(squircle(0, 0, m["S"], m["R"]))
    doc.body.append('<path d="%s" fill="#000" clip-path="%s"/>' % (notch(*p["tile"]), clip))
    if style == "color" and p["dot"]:
        x, y, w, h, _ = p["tile"]
        doc.body.append(
            '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(x + w / 2), f(y + h / 2), f(p["dot"]), LAGUNA)
        )
