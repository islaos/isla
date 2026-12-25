# Isla icon canvas: the SVG document, glyph placement and the dark and light tiles.
import svgpath as P
from shapes import squircle

# ---------------------------------------------------------------- styles

# Per master: canvas, tile radius, glyph box on a tile, glyph box bare.
MASTERS = {"scalable": dict(S=48, R=10.8, box=30, bare=38), "small": dict(S=18, R=4.1, box=14, bare=16)}


class Doc:
    def __init__(self, S):
        self.S = S
        self.defs = []
        self.body = []
        self.n = 0

    def clip(self, d):
        gid = "g%d" % self.n
        self.n += 1
        self.defs.append('<clipPath id="%s"><path d="%s"/></clipPath>' % (gid, d))
        return "url(#%s)" % gid

    def paint(self, color):
        if isinstance(color, str):
            return color
        _, x1, y1, x2, y2, stops = color
        gid = "g%d" % self.n
        self.n += 1
        st = "".join('<stop offset="%s" stop-color="%s"/>' % (P.fmt(o), c) for o, c in stops)
        self.defs.append(
            '<linearGradient id="%s" x1="%s" y1="%s" x2="%s" y2="%s">%s</linearGradient>'
            % (gid, P.fmt(x1), P.fmt(y1), P.fmt(x2), P.fmt(y2), st)
        )
        return "url(#%s)" % gid

    def svg(self):
        defs = "<defs>%s</defs>" % "".join(self.defs) if self.defs else ""
        return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s%s</svg>\n' % (
            self.S,
            self.S,
            self.S,
            self.S,
            defs,
            "".join(self.body),
        )


def place_glyph(doc, layers, colors, box, scale, opacities=None):
    S = doc.S
    size = box * scale
    s = size / 24
    off = (S - size) / 2
    for i, (cmds, kind) in enumerate(layers):
        d = P.serialize(P.transform(cmds, s, off, off))
        col = doc.paint(colors[min(i, len(colors) - 1)])
        op = ""
        if opacities and opacities[i] != 1:
            op = ' fill-opacity="%s"' % P.fmt(opacities[i])
        if kind == "fill":
            doc.body.append('<path d="%s" fill="%s"%s/>' % (d, col, op))
        else:
            _, w, cap = kind
            doc.body.append(
                '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="%s" stroke-linejoin="round"%s/>'
                % (d, col, P.fmt(w * s), cap, op)
            )


def tile_dark(doc, m, fill="#000"):
    S, R = m["S"], m["R"]
    doc.body.append('<path d="%s" fill="%s"/>' % (squircle(0, 0, S, R), fill))
    sheen = doc.paint(("lin", 0, 0, 0, 1, [(0, "#ffffff")]))
    # opacity stops: Qt SVG honours stop-opacity
    doc.defs[-1] = doc.defs[-1].replace(
        '<stop offset="0" stop-color="#ffffff"/>',
        '<stop offset="0" stop-color="#fff" stop-opacity=".13"/><stop offset=".6" stop-color="#fff" stop-opacity="0"/>',
    )
    doc.body.append('<path d="%s" fill="%s"/>' % (squircle(0, 0, S, R), sheen))
    edge = 0.5
    doc.body.append(
        '<path d="%s" fill="none" stroke="#fff" stroke-opacity="%s" stroke-width="1"/>'
        % (squircle(edge, edge, S - 2 * edge, R - edge), ".2" if S < 24 else ".16")
    )


def tile_light(doc, m):
    S, R = m["S"], m["R"]
    fill = doc.paint(("lin", 0, 0, 0, 1, [(0, "#ffffff"), (1, "#e4e7ec")]))
    doc.body.append('<path d="%s" fill="%s"/>' % (squircle(0, 0, S, R), fill))
    edge = 0.5
    doc.body.append(
        '<path d="%s" fill="none" stroke="#000" stroke-opacity=".1" stroke-width="1"/>'
        % squircle(edge, edge, S - 2 * edge, R - edge)
    )
