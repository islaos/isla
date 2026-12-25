#!/usr/bin/env python3
# Generates Isla's app icons (tile, mono, color) from one glyph registry.
"""Generates Isla's app icons in three styles from one glyph registry.

Glyphs are drawn on a 24-unit box: Simple Icons' CC0 brand paths in
glyphs/, Sunshine's logo fitted to the box from its app icon, and a few
drawn here. Each style composes them
into a 48-unit master (24 px and up) and an 18-unit small master with a
larger glyph (tray, menus: 8-23 px), with every coordinate baked so the
SVGs carry no transforms.

    python3 generate.py            # rewrites ./{tile,mono,color}
    python3 generate.py <out-dir>  # writes <out-dir>/<style>/{scalable,small}/<kind>

An app is one APPS entry, its glyph in a folder of glyphs/; give it aliases in default.nix if it goes by
other icon names. A tray app that names its icon per state (NordVPN) gets
one entry per state, its tray's names as their aliases. Isla's own icon
is generated too, not hand-drawn: its entry has `draw` (shapes.isla_mark,
the notch laid on the canvas instead of a 24-unit glyph) and `tile`, a
fill for the dark tile in place of black.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from apps import APPS, W, light_of  # noqa: E402
from svgdoc import MASTERS, Doc, place_glyph, tile_dark, tile_light  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))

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
            for app in APPS:
                os.makedirs(os.path.join(d, app["kind"]), exist_ok=True)
                with open(os.path.join(d, app["kind"], app["id"] + ".svg"), "w") as f:
                    f.write(render(app, style, master))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else HERE)
