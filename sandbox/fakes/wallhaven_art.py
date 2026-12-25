# The fake Wallhaven's made up catalogue (150 wallpapers, enough for a few pages) and its PNG images, drawn in pure Python, for sandbox/fakes/wallhaven.py.
"""Catalogue and images of the fake Wallhaven, standard library only."""

import colorsys
import struct
import threading
import zlib

TAGS = [
    "ocean", "forest", "mountain", "city", "night", "space", "sunset", "abstract",
    "minimal", "rain", "neon", "snow", "desert", "river", "flowers", "cars",
]  # fmt: skip
CATEGORIES = ["general", "anime", "people"]
# Landscape 16:9 from 1920x1080 to 5120x2880, 21:9, 16:10 and a few portraits.
SIZES = [
    (1920, 1080), (2560, 1440), (3840, 2160), (5120, 2880), (3440, 1440),
    (2560, 1080), (2560, 1600), (1080, 1920), (3840, 2160), (1440, 2560),
]  # fmt: skip
COUNT = 150
THUMB = (300, 200)
FULL_WIDTH = 1920


def purity(n):
    if n % 10 == 9:
        return "nsfw"
    return "sketchy" if n % 5 == 4 else "sfw"


def wallpaper(n):
    """The n-th wallpaper, n from 1: the fields the API's data entries carry."""
    wid = "fk%04d" % n
    w, h = SIZES[n % len(SIZES)]
    ext, mime = ("png", "image/png") if n % 2 else ("jpg", "image/jpeg")
    xx = wid[:2]
    hue = hue_of(n)
    colors = [
        "#%02x%02x%02x" % tuple(int(c * 255) for c in colorsys.hsv_to_rgb((hue + k / 5) % 1, 0.6, 0.8))
        for k in range(5)
    ]
    return {
        "id": wid,
        "url": "http://wallhaven.cc/w/" + wid,
        "short_url": "http://whvn.cc/" + wid,
        "views": (n * 7919) % 10000 + 50,
        "favorites": (n * 104729) % 700,
        "source": "",
        "purity": purity(n),
        "category": CATEGORIES[n % 3],
        "dimension_x": w,
        "dimension_y": h,
        "resolution": "%dx%d" % (w, h),
        "ratio": "%.2f" % (w / h),
        "file_size": 400000 + (n * 271828) % 14000000,
        "file_type": mime,
        "created_at": "2026-%02d-%02d %02d:%02d:00" % (1 + (COUNT - n) // 14, 1 + n % 28, n % 24, n % 60),
        "colors": colors,
        "path": "http://w.wallhaven.cc/full/%s/wallhaven-%s.%s" % (xx, wid, ext),
        "thumbs": {
            "large": "http://th.wallhaven.cc/lg/%s/%s.jpg" % (xx, wid),
            "original": "http://th.wallhaven.cc/orig/%s/%s.jpg" % (xx, wid),
            "small": "http://th.wallhaven.cc/small/%s/%s.jpg" % (xx, wid),
        },
        # Not sent: what `q` matches.
        "tags": [TAGS[n % 16], TAGS[(n * 3 + 1) % 16], TAGS[(n * 7 + 5) % 16]],
    }


def hue_of(n):
    return (n * 0.6180339887) % 1


CATALOGUE = [wallpaper(n) for n in range(1, COUNT + 1)]
BY_ID = {w["id"]: (n, w) for n, w in enumerate(CATALOGUE, 1)}


def entry(w):
    """A data entry as the API sends it."""
    return {k: v for k, v in w.items() if k != "tags"}


def png(width, height, rows):
    """A PNG (8-bit RGB) from raw scanlines, each led by its filter byte."""

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b"")


def render(n, width, height):
    """A horizontal gradient in the wallpaper's hue with rings around a point."""
    hue = hue_of(n)
    light = bytearray()
    dark = bytearray()
    for x in range(width):
        t = x / max(1, width - 1)
        for row, value in ((light, 0.95 - 0.35 * t), (dark, 0.45 - 0.2 * t)):
            row.extend(int(c * 255) for c in colorsys.hsv_to_rgb((hue + 0.12 * t) % 1, 0.65, value))
    cx, cy = width * (0.25 + 0.5 * ((n * 0.37) % 1)), height * 0.5
    band = max(6, min(width, height) // 14)
    dx2 = [(x - cx) ** 2 for x in range(width)]
    out = bytearray()
    for y in range(height):
        dy2 = (y - cy) ** 2
        out.append(0)
        start, ring = 0, None
        for x, d in enumerate(dx2):
            r = int((d + dy2) ** 0.5) // band % 2
            if r != ring:
                if ring is not None:
                    out += (dark if ring else light)[start * 3 : x * 3]
                start, ring = x, r
        out += (dark if ring else light)[start * 3 : width * 3]
    return png(width, height, bytes(out))


_CACHE = {}
_LOCK = threading.Lock()


def image(wid, full):
    """The PNG bytes of a thumb (300x200) or a full image (the wallpaper's
    ratio, at most 1920 wide), drawn once and kept."""
    n, w = BY_ID[wid]
    if full:
        width = min(FULL_WIDTH, w["dimension_x"])
        size = (width, round(width * w["dimension_y"] / w["dimension_x"]))
    else:
        size = THUMB
    key = (wid, size)
    with _LOCK:
        if key not in _CACHE:
            _CACHE[key] = render(n, *size)
        return _CACHE[key]
