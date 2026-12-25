# The fake Steam's image encoders: PNG, GIF (LZW) and a baseline JPEG of flat blocks, in pure Python.

import struct
import zlib

# Annex K's luminance DC table (categories 0 to 11); the AC table holds only
# EOB: every 8x8 block of the JPEG is flat.
DC_BITS = [0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]


def png(width, height, colors, pixels):
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    rows = b"".join(b"\0" + pixels[y * width : (y + 1) * width] for y in range(height))
    header = struct.pack(">IIBBBBB", width, height, 8, 3, 0, 0, 0)
    plte = b"".join(bytes(c) for c in colors)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"PLTE", plte)
        + chunk(b"IDAT", zlib.compress(rows, 6))
        + chunk(b"IEND", b"")
    )


def lzw(pixels, min_size):
    """GIF's variable width LZW, codes packed little end first."""
    clear, end = 1 << min_size, (1 << min_size) + 1
    out, acc, nbits = bytearray(), 0, 0
    size, nxt, table = min_size + 1, end + 1, {}

    def emit(code):
        nonlocal acc, nbits
        acc |= code << nbits
        nbits += size
        while nbits >= 8:
            out.append(acc & 0xFF)
            acc >>= 8
            nbits -= 8

    emit(clear)
    prefix = pixels[0]
    for b in pixels[1:]:
        key = prefix << 8 | b
        if key in table:
            prefix = table[key]
            continue
        emit(prefix)
        if nxt < 4095:
            table[key] = nxt
            nxt += 1
            if nxt - 1 == 1 << size:
                size += 1
        else:
            emit(clear)
            size, nxt, table = min_size + 1, end + 1, {}
        prefix = b
    emit(prefix)
    emit(end)
    if nbits:
        out.append(acc & 0xFF)
    return bytes(out)


def gif(width, height, colors, pixels):
    data = lzw(pixels, 4)
    blocks = b"".join(bytes([len(data[i : i + 255])]) + data[i : i + 255] for i in range(0, len(data), 255))
    screen = struct.pack("<HHBBB", width, height, 0xF3, 0, 0)
    image = b"," + struct.pack("<HHHHB", 0, 0, width, height, 0)
    return b"GIF89a" + screen + b"".join(bytes(c) for c in colors) + image + b"\x04" + blocks + b"\0;"


def huffman_codes(bits):
    """Canonical codes (value, length) for symbols 0, 1, ... in order."""
    codes, code = [], 0
    for length, count in enumerate(bits, 1):
        for _ in range(count):
            codes.append((code, length))
            code += 1
        code <<= 1
    return codes


def jpeg(width, height, colors, pixels):
    """A baseline JPEG, 4:4:4, every block flat: its centre pixel's colour."""
    dc = huffman_codes(DC_BITS)
    out, acc, nbits = bytearray(), 0, 0

    def put(code, length):
        nonlocal acc, nbits
        acc = acc << length | code
        nbits += length
        while nbits >= 8:
            byte = acc >> (nbits - 8) & 0xFF
            out.append(byte)
            if byte == 0xFF:
                out.append(0)
            nbits -= 8

    pred = [0, 0, 0]
    for by in range(0, height, 8):
        for bx in range(0, width, 8):
            r, g, b = colors[pixels[min(height - 1, by + 4) * width + min(width - 1, bx + 4)]]
            ycc = (
                0.299 * r + 0.587 * g + 0.114 * b,
                128 - 0.168736 * r - 0.331264 * g + 0.5 * b,
                128 + 0.5 * r - 0.418688 * g - 0.081312 * b,
            )
            for c, value in enumerate(ycc):
                level = round(value) - 128
                diff, pred[c] = level - pred[c], level
                cat = abs(diff).bit_length()
                put(*dc[cat])
                if cat:
                    put(diff if diff > 0 else diff + (1 << cat) - 1, cat)
                put(0, 1)
    if nbits:
        put((1 << (8 - nbits)) - 1, 8 - nbits)
    seg = lambda marker, body: b"\xff" + marker + struct.pack(">H", len(body) + 2) + body  # noqa: E731
    head = b"\xff\xd8" + seg(b"\xe0", b"JFIF\0\x01\x01\0\0\x01\0\x01\0\0") + seg(b"\xdb", b"\0" + bytes([8] * 64))
    head += seg(b"\xc0", struct.pack(">BHHB", 8, height, width, 3) + b"\x01\x11\0\x02\x11\0\x03\x11\0")
    head += seg(b"\xc4", b"\x00" + bytes(DC_BITS) + bytes(range(12)) + b"\x10" + bytes([1] + [0] * 15) + b"\0")
    head += seg(b"\xda", b"\x03\x01\x00\x02\x00\x03\x00\x00\x3f\x00")
    return head + bytes(out) + b"\xff\xd9"
