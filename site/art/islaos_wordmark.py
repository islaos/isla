#!/usr/bin/env python3
# Draws the islaOS wordmark and the horizontal lockups (dark and light pages) as SVG paths from the page's own Heros fonts.
#
#   nix shell --impure --expr '(builtins.getFlake "nixpkgs").legacyPackages.${builtins.currentSystem}.python3.withPackages (p: [ p.fonttools p.brotli ])' \
#     -c python3 art/islaos_wordmark.py
#
# "isla" is Heros Bold and "OS" Heros Regular, both lowercase-led so the system
# reads apart from the desktop's capitalised "Isla" wordmark; the lockup puts
# the existing mark (assets/img/logo/mark.svg) before it, as the Isla lockup
# does. Writes assets/img/logo/islaos/wordmark-white.svg, lockup-dark.svg and
# lockup-light.svg, and art/src/wordmark-islaos-abyss.svg.
import os
import re

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

SITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FONTS = os.path.join(SITE, "assets", "fonts")
LOGO = os.path.join(SITE, "assets", "img", "logo")

# The Isla wordmark's letters stand 74 units tall in its 100 unit lockup
# (cap height), with -0.02em tracking (kit/tokens.css, --type-wordmark-tracking).
CAP = 74.0
TRACKING = -0.02
GAP_OS = 0.04  # extra room between "isla" and "OS", in em
OVERSHOOT = 2  # room for round letters, which pass the cap height and baseline


def run(font_file, text, x, baseline, scale):
    """The text's outline as one SVG path in the lockup's units, and the x after it."""
    font = TTFont(os.path.join(FONTS, font_file))
    glyphs = font.getGlyphSet()
    cmap = font.getBestCmap()
    upem = font["head"].unitsPerEm
    path = SVGPathPen(glyphs, ntos=lambda n: f"{n:.3f}".rstrip("0").rstrip("."))
    for ch in text:
        name = cmap[ord(ch)]
        pen = TransformPen(path, (scale, 0, 0, -scale, x, baseline))
        glyphs[name].draw(pen)
        x += (glyphs[name].width + TRACKING * upem) * scale
    return path.getCommands(), x


def cap_scale():
    font = TTFont(os.path.join(FONTS, "heros-bold.woff2"))
    glyphs = font.getGlyphSet()
    pen = BoundsPen(glyphs)
    glyphs[font.getBestCmap()[ord("I")]].draw(pen)
    return CAP / pen.bounds[3]


def wordmark(x0, baseline):
    """The paths of "islaOS" from x0 with its baseline at `baseline`, and its right edge."""
    k = cap_scale()
    upem = TTFont(os.path.join(FONTS, "heros-bold.woff2"))["head"].unitsPerEm
    bold, x = run("heros-bold.woff2", "isla", x0, baseline, k)
    regular, x = run("heros-regular.woff2", "OS", x + GAP_OS * upem * k, baseline, k)
    return bold, regular, x - TRACKING * upem * k


def write(path, svg):
    """Writes `svg` to `path`, relative to site/."""
    with open(os.path.join(SITE, path), "w") as f:
        f.write(svg)
    print(path)


def main():
    bold, regular, right = wordmark(0, 87)
    w = f"{right:.3f}"
    # White for dark grounds; Abyss for the artwork's Laguna field (art/src).
    for name, ink in (("assets/img/logo/islaos/wordmark-white.svg", "#ffffff"), ("art/src/wordmark-islaos-abyss.svg", "#031020")):
        write(
            name,
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 {13 - OVERSHOOT} {w} {CAP + 2 * OVERSHOOT:g}" width="{w}" height="{CAP + 2 * OVERSHOOT:g}" role="img" aria-label="islaOS">'
            f'<path d="{bold}" fill="{ink}"/><path d="{regular}" fill="{ink}" fill-opacity="0.72"/></svg>\n',
        )
    mark = open(os.path.join(LOGO, "mark.svg")).read()
    bold, regular, right = wordmark(124, 87)
    w = f"{right:.3f}"
    # The dark lockup sits on dark pages (white letters), the light one on light pages.
    for mode, ink in (("dark", "#ffffff"), ("light", "#0e1116")):
        clip = f"islaos-lh-{mode}c"
        inner = re.sub(r"^<svg [^>]*>", '<svg x="0" y="0" viewBox="0 0 100 100" width="100" height="100" aria-hidden="true">', mark.strip())
        inner = inner.replace('id="isla-markc"', f'id="{clip}"').replace("#isla-markc", f"#{clip}")
        write(
            f"assets/img/logo/islaos/lockup-{mode}.svg",
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} 100" width="{w}" height="100" role="img" aria-label="islaOS">'
            f'{inner}<path d="{bold}" fill="{ink}"/><path d="{regular}" fill="{ink}" fill-opacity="0.72"/></svg>\n',
        )


main()
