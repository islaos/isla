# The fake Steam's preview images: one drawing per item, written as PNG, GIF or baseline JPEG in pure Python, plus the bad previews' header patches.
"""Preview images of the fake Steam (api.py, library.py), standard library only."""

import colorsys
import struct
import zlib

from steamdata.codecs import gif, jpeg, png

SIZES = [(320, 180), (480, 270), (640, 360), (400, 225)]


def palette(n):
    """16 colours: eight light shades across the width, eight dark ones."""
    hue = (n * 0.6180339887) % 1
    out = []
    for dark in (False, True):
        for k in range(8):
            t = k / 7
            value = (0.45 - 0.2 * t) if dark else (0.95 - 0.35 * t)
            out.append(tuple(int(c * 255) for c in colorsys.hsv_to_rgb((hue + 0.12 * t) % 1, 0.65, value)))
    return out


def render(n, width, height):
    """Palette indexes, row by row: a gradient with rings around a point."""
    shade = [x * 8 // width for x in range(width)]
    cx, cy = width * (0.25 + 0.5 * ((n * 0.37) % 1)), height * 0.5
    band = max(6, min(width, height) // 9)
    dx2 = [(x - cx) ** 2 for x in range(width)]
    out = bytearray()
    for y in range(height):
        dy2 = (y - cy) ** 2
        out += bytes(s + 8 * (int((d + dy2) ** 0.5) // band % 2) for s, d in zip(shade, dx2, strict=True))
    return out


ENCODERS = {"jpg": (jpeg, "image/jpeg"), "png": (png, "image/png"), "gif": (gif, "image/gif")}


def draw(n, fmt, size=None):
    """(bytes, content type) of item n's picture in fmt (jpg, png or gif)."""
    width, height = size or SIZES[n % len(SIZES)]
    encode, mime = ENCODERS[fmt]
    return encode(width, height, palette(n), render(n, width, height)), mime


def giant(data):
    """The same image with a 9000x9000 header (the body still the small one)."""
    if data.startswith(b"\x89PNG"):
        ihdr = b"IHDR" + struct.pack(">II", 9000, 9000) + data[24:29]
        return data[:12] + ihdr + struct.pack(">I", zlib.crc32(ihdr) & 0xFFFFFFFF) + data[33:]
    if data.startswith(b"GIF"):
        return data[:6] + struct.pack("<HH", 9000, 9000) + data[10:]
    sof = data.index(b"\xff\xc0")
    return data[: sof + 5] + struct.pack(">HH", 9000, 9000) + data[sof + 9 :]
