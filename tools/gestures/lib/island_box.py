#!/usr/bin/env python3
# Finds the island's black shapes (pill, bubbles, ears) hanging from the top edge of a 1600x800 shot (usage: island_box.py PNG).
"""The island is pure black over a lighter wallpaper (the mock's #2e3245
desktop, the sandbox's #5b6170), so a pixel is "island" when its grey is
at most DARK. Shapes are the 4-connected dark components that touch the
top 3 rows (everything Isla draws hangs from the screen edge), at least
MIN_AREA pixels. ImageMagick (`magick`) decodes the PNG.
"""

import subprocess
import sys

DARK = 22
MIN_AREA = 150
ROWS = 600


def grey(path, width=1600, rows=ROWS):
    raw = subprocess.run(
        ["magick", path, "-crop", f"{width}x{rows}+0+0", "+repage", "-colorspace", "gray", "-depth", "8", "gray:-"],
        check=True,
        capture_output=True,
    ).stdout
    return raw, len(raw) // width


def components(path, width=1600, rows=ROWS):
    """Bounding boxes {x, y, w, h, area} of the dark shapes touching the top (in the first `rows` rows), left to right."""
    raw, rows = grey(path, width, rows)
    dark = bytearray(raw.translate(bytes(1 if v <= DARK else 0 for v in range(256))))
    boxes = []
    for seed in range(min(3, rows) * width):
        if dark[seed]:
            boxes.append(flood(dark, seed, width, rows))
    boxes = [b for b in boxes if b["area"] >= MIN_AREA]
    return sorted(boxes, key=lambda b: b["x"])


def flood(dark, seed, width, rows):
    """Clears one component from `dark` and returns its box."""
    stack = [seed]
    dark[seed] = 0
    x0, y0, x1, y1, area = width, rows, 0, 0, 0
    while stack:
        i = stack.pop()
        y, x = divmod(i, width)
        area += 1
        x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
        for j in (i - 1 if x else -1, i + 1 if x + 1 < width else -1, i - width, i + width):
            if 0 <= j < len(dark) and dark[j]:
                dark[j] = 0
                stack.append(j)
    return {"x": x0, "y": y0, "w": x1 - x0 + 1, "h": y1 - y0 + 1, "area": area}


def pill_of(boxes, centre=800):
    """The shape under the pill's centre column, else the widest."""
    over = [b for b in boxes if b["x"] <= centre < b["x"] + b["w"]]
    pool = over or boxes
    return max(pool, key=lambda b: b["area"]) if pool else None


if __name__ == "__main__":
    for b in components(sys.argv[1]):
        print(f'{b["x"]},{b["y"]} {b["w"]}x{b["h"]} area {b["area"]}')
