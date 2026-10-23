#!/usr/bin/env python3
# Generates Isla's app icons (tile, mono, color) from one glyph registry.
"""Generates Isla's app icons in three styles from one glyph registry.

Glyphs are drawn on a 24-unit box: Simple Icons' CC0 brand paths in
glyphs/, a potrace trace of Paseo's mark, Sunshine's logo fitted to the
box from its app icon, and a few drawn here. Each style composes them
into a 48-unit master (24 px and up) and an 18-unit small master with a
larger glyph (tray, menus: 8-23 px), with every coordinate baked so the
SVGs carry no transforms.

    python3 generate.py            # rewrites ./{tile,mono,color}
    python3 generate.py <out-dir>  # writes <out-dir>/<style>/{scalable,small}

An app is one APPS entry; give it aliases in default.nix if it goes by
other icon names. A tray app that names its icon per state (NordVPN) gets
one entry per state, its tray's names as their aliases. Isla's own icon
is generated too, not hand-drawn: its entry has `draw` (shapes.isla_mark,
the notch laid on the canvas instead of a 24-unit glyph) and `tile`, a
fill for the dark tile in place of black.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import svgpath as P  # noqa: E402
from shapes import LAGUNA, isla_mark, squircle  # noqa: E402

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


# ------------------------------------------------------------------ apps
# dark: glyph colors on the black tile (style "tile"); light: on the light
# tile (style "color"). A color is "#rrggbb" or a gradient
# ("lin", x1, y1, x2, y2, [(offset, color), ...]) in bounding-box units.
# scale: optical size, so a circle and a thin letter read as equal.
# draw(doc, style, m): an app drawn on the canvas, no glyph, colors or scale.
# tile: the dark tile's fill when it is not black.

W = "#ffffff"
K = "#000000"

APPS = [
    dict(id="isla", name="Isla", draw=isla_mark, tile=LAGUNA),
    dict(id="google-chrome", name="Google Chrome", glyph=lambda: g_si("googlechrome", [[0], [1], [2], [3]]),
         dark=["#ea4335", "#34a853", "#fbbc04", "#4285f4"], scale=0.94),
    dict(id="whatsapp", name="WhatsApp", glyph=lambda: g_si("whatsapp"), dark=["#25d366"], scale=0.94),
    dict(id="spotify", name="Spotify", glyph=lambda: g_si("spotify"), dark=["#1ed760"], scale=0.94),
    dict(id="slack", name="Slack", glyph=lambda: g_si("slack", [[2, 3], [5, 4], [6, 7], [0, 1]]),
         dark=["#36c5f0", "#2eb67d", "#ecb22e", "#e01e5a"], scale=0.88),
    dict(id="discord", name="Discord", glyph=lambda: g_si("discord"), dark=["#6b76f4"], light=["#5865f2"], scale=0.96),
    dict(id="telegram", name="Telegram", glyph=lambda: g_si("telegram"), dark=["#2aabee"], light=["#229ed9"], scale=0.94),
    dict(id="vscode", name="Visual Studio Code", glyph=lambda: g_si("visualstudiocode"),
         dark=[("lin", 0, 0, 0, 1, [(0, "#4fc1ff"), (1, "#0a7ad4")])],
         light=[("lin", 0, 0, 0, 1, [(0, "#2aa6f5"), (1, "#0065a9")])], scale=0.88),
    dict(id="com.mitchellh.ghostty", name="Ghostty", glyph=lambda: g_si("ghostty"), dark=["#7d8cff"], light=["#3551f3"], scale=0.9),
    dict(id="org.gnome.Nautilus", name="Files", glyph=g_files, dark=["#1c71d8", "#62a0ea"], light=["#1a5fb4", "#3584e4"],
         mono=[0.45, 1], scale=1.04),
    dict(id="steam", name="Steam", glyph=lambda: g_si("steam"),
         dark=[("lin", 0, 0, 0, 1, [(0, "#8fd3ff"), (1, "#2c8ff0")])],
         light=[("lin", 0, 0, 0, 1, [(0, "#1b2838"), (1, "#2a5f8f")])], scale=0.94),
    dict(id="solaar", name="Solaar", glyph=g_solaar, dark=["#22c7b4"], light=["#009099"], scale=0.94),
    dict(id="obsidian", name="Obsidian", glyph=lambda: g_si("obsidian"),
         dark=[("lin", 0, 0, 1, 1, [(0, "#c4b0ff"), (1, "#7c4ef0")])],
         light=[("lin", 0, 0, 1, 1, [(0, "#a88bfa"), (1, "#6c31e3")])], scale=0.9),
    dict(id="firefox", name="Firefox", glyph=lambda: g_si("firefoxbrowser"),
         dark=[("lin", 1, 0, 0, 1, [(0, "#ffd84f"), (0.45, "#ff7139"), (1, "#e31587")])], scale=0.94),
    dict(id="thunderbird", name="Thunderbird", glyph=lambda: g_si("thunderbird"),
         dark=[("lin", 0, 0, 0, 1, [(0, "#5cc4ff"), (1, "#1373ff")])],
         light=[("lin", 0, 0, 0, 1, [(0, "#2ea8ff"), (1, "#0a5ad8")])], scale=0.94),
    dict(id="paseo", name="Paseo", glyph=lambda: g_traced("paseo-traced", 512), dark=[W], scale=0.84),
    dict(id="chatgpt", name="ChatGPT", glyph=lambda: g_si("openai"), dark=[W], scale=0.92),
    dict(id="gemini", name="Gemini", glyph=lambda: g_si("googlegemini"),
         dark=[("lin", 0, 0, 1, 1, [(0, "#4f8ff7"), (0.55, "#9b72cb"), (1, "#e06f7a")])], scale=1.06),
    dict(id="youtube-music", name="YouTube Music", glyph=lambda: g_si("youtubemusic"), dark=["#ff1f45"], light=["#ff0033"], scale=0.94),
    dict(id="x", name="X", glyph=lambda: g_si("x"), dark=[W], scale=0.8),
    dict(id="instagram", name="Instagram", glyph=lambda: g_si("instagram"),
         dark=[("lin", 0, 1, 1, 0, [(0, "#ffd600"), (0.3, "#ff7a00"), (0.6, "#ff0069"), (1, "#7d3cff")])], scale=0.88),
    dict(id="soundcloud", name="SoundCloud", glyph=lambda: g_si("soundcloud"),
         dark=[("lin", 0, 0, 0, 1, [(0, "#ff9a1f"), (1, "#ff4a00")])], scale=1.0),
    dict(id="keychron", name="Keychron", glyph=g_keychron, dark=[W, W], scale=0.94),
    dict(id="zed", name="Zed", glyph=lambda: g_si("zedindustries"), dark=["#6aa5ff"], light=["#084ccf"], scale=0.88),
    dict(id="sunshine", name="Sunshine", glyph=lambda: g_si("sunshine", [[0], [1], [2], [3]]),
         dark=["#fdd107", "#f89a1c", "#ef3e23", "#f26222"], scale=0.94),
    # NordVPN's tray icon is its state: the brand blue on, dimmed off. A
    # dome shorter than wide, so scaled past the round marks.
    dict(id="nordvpn", name="NordVPN", glyph=lambda: g_si("nordvpn"), dark=["#4687ff"], scale=0.98),
    dict(id="nordvpn-disconnected", name="NordVPN, disconnected", glyph=lambda: g_si("nordvpn"),
         dark=["#8e8e93"], mono=[0.45], scale=0.98),
]


def light_of(app):
    if "light" in app:
        return app["light"]
    return [K if c == W else c for c in app["dark"]]


# ---------------------------------------------------------------- styles

# Per master: canvas, tile radius, glyph box on a tile, glyph box bare.
MASTERS = {
    "scalable": dict(S=48, R=10.8, box=30, bare=38),
    "small": dict(S=18, R=4.1, box=14, bare=16),
}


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
        return (
            '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s%s</svg>\n'
            % (self.S, self.S, self.S, self.S, defs, "".join(self.body))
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


def render(app, style, master):
    m = MASTERS[master]
    doc = Doc(m["S"])
    if style == "tile":
        tile_dark(doc, m, app.get("tile", "#000"))
    elif style == "color":
        tile_light(doc, m)
    if "draw" in app:
        app["draw"](doc, style, m)
        return doc.svg()
    layers = app["glyph"]()
    if style == "tile":
        place_glyph(doc, layers, app["dark"], m["box"], app["scale"])
    elif style == "color":
        place_glyph(doc, layers, light_of(app), m["box"], app["scale"])
    elif style == "mono":
        place_glyph(doc, layers, [W], m["bare"], app["scale"], app.get("mono"))
    return doc.svg()


STYLES = ["tile", "mono", "color"]


def main(out):
    for style in STYLES:
        for master in MASTERS:
            d = os.path.join(out, style, master)
            os.makedirs(d, exist_ok=True)
            for app in APPS:
                with open(os.path.join(d, app["id"] + ".svg"), "w") as f:
                    f.write(render(app, style, master))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else HERE)
