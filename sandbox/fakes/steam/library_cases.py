# The fake Wallpaper Engine library's default items: playable videos, scene, web and application items, and every malicious project.json and file case, for library.py.
"""Items of the fake WE library (library.py builds them), standard library only.

WARNING: HOSTILE FILES. These items exist to be refused, and some of them
hurt whatever follows or reads them blindly:
  - 1100000026/clip.mp4 is a symlink to a device (/dev/null; it was
    /dev/zero until a `cp` over a glob followed it and filled the shared
    32 GB /tmp in seconds),
  - 1100000033/project.json and 1100000034/pipe.mp4 are FIFOs (a read
    blocks forever),
  - 1100000031/big.mp4 is a 1.1 GiB sparse file,
  - 1100000025, 1100000027, 1100000028 and 1100000029 link out of their
    item.
Never cp, cat, hash or read this tree from a script or a glob. For test
clips use `isla-sandbox fake steam clips DIR` (only the three clean
clips); if you must copy, `find DIR -type f -size -100M` and `cp -P`.

An item is (dir name, project, files). project: a dict (written as JSON),
bytes (written as is), None (no project.json), ("link", TARGET) or "fifo".
A file: "mp4", "webm" or "mkv" (a hardlink of that clip), bytes,
("link", TARGET), ("sparse", SIZE) or "fifo" or "dir". An item that is
("dirlink", TARGET) is a symlink in place of the item dir.
"""

import json

GENRES = ["Anime", "Nature", "Abstract", "Landscape", "Sci-Fi", "Fantasy", "Game", "Cyberpunk", "Pixel art", "Vehicle"]
MZ = b"MZ\x90\x00\x03\x00\x00\x00\x04\x00\x00\x00\xff\xff" + bytes(48)
BIDI_TITLE = "\u202eodnaw\u202c Sunset\u0007 loop\u200f\x1b[2J and a\ttab"
LONG_TITLE = "Lofi girl studying by the window while it rains on the city at night, " * 5


def project(iid, title, file, kind="video", tags=("Nature",), rating="Everyone", **extra):
    """A project.json as Wallpaper Engine writes one; a None field is left out."""
    fields = {
        "contentrating": rating, "description": "", "file": file, "preview": "preview.jpg",
        "tags": list(tags), "title": title, "type": kind, "visibility": "public", "workshopid": iid,
        "general": {"properties": {"schemecolor": {"order": 0, "text": "ui_browse_properties_scheme_color", "type": "color", "value": "0 0 0"}}},
    }  # fmt: skip
    fields.update(extra)
    return {k: v for k, v in fields.items() if v is not None}


def video(iid, title, file="clip.mp4", clip="mp4", **extra):
    return (iid, project(iid, title, file, **extra), {file: clip})


def bad(iid, title, file, files=None, **extra):
    """An item whose project.json or file is wrong; its files default to a good clip."""
    return (iid, project(iid, title, file, **extra), {"clip.mp4": "mp4"} if files is None else files)


def ident(k):
    return "11000000%02d" % k


PLAYABLE = [
    video("2183485629", "Rainy window", "rain.mp4", tags=["Nature", "Relaxing"]),
    video(ident(2), "Neon city drive", "city.webm", "webm", tags=["Cyberpunk", "Vehicle"]),
    video(ident(3), "Aurora over the fjord", "media/clips/aurora.mp4", tags=["Landscape"]),
    video(ident(4), BIDI_TITLE, "sunset.mp4", tags=["Na\u202eture\u0000", "x" * 60] + GENRES + GENRES[:8]),
    video(ident(5), LONG_TITLE, "lofi.mkv", "mkv", tags=["Anime", "Music"]),
    video(ident(6), "Uppercase type", kind="VIDEO", tags=["Abstract"]),
    video(ident(7), "Mature video", rating="Mature", tags=["Anime"]),
    video(ident(8), None, tags=[]),
    # Listed playable: only the native check sees these bytes are no video.
    (ident(9), project(ident(9), "Not really a video", "fake.mp4"), {"fake.mp4": b"this is not a video\n" * 64}),
]

REFUSED = [
    bad(ident(10), "A scene", "scene.json", {"scene.json": b"{}\n", "scene.pkg": b"PKGV0019"}, kind="scene"),
    bad(ident(11), "A web wallpaper", "index.html", {"index.html": b"<!DOCTYPE html><title>web</title>\n"}, kind="web"),
    bad(ident(12), "An application", "launcher.exe", {"launcher.exe": MZ}, kind="application"),
    bad(ident(13), "No type", "clip.mp4", kind=None),
    bad(ident(14), "Unknown type", "clip.mp4", kind="preset"),
    bad(ident(15), "Numeric type", "clip.mp4", kind=5),
    (ident(16), None, {"clip.mp4": "mp4"}),
    bad(ident(17), "Project of 100 KiB", "clip.mp4", description="x" * 100 * 1024),
    (ident(18), b'{"type": "video", "file": "clip.mp4", "title": "Bad JSON",', {"clip.mp4": "mp4"}),
    (ident(19), b"[]\n", {"clip.mp4": "mp4"}),
    bad(ident(20), "Traversal", "../2183485629/rain.mp4"),
    bad(ident(21), "Absolute file", "/etc/hostname"),
    bad(ident(22), "Backslash file", "..\\2183485629\\rain.mp4"),
    bad(ident(23), "No file field", None),
    bad(ident(24), "Control character in file", "clip\n.mp4", {"clip\n.mp4": "mp4"}),
    bad(ident(25), "File links out of the item", "clip.mp4", {"clip.mp4": ("link", "../2183485629/rain.mp4")}),
    bad(ident(26), "File links to a device", "clip.mp4", {"clip.mp4": ("link", "/dev/null")}),
    bad(
        ident(27),
        "A folder on the way links out",
        "media/clips/aurora.mp4",
        {"media": ("link", "../" + ident(3) + "/media")},
    ),
    (ident(28), ("dirlink", "2183485629"), {}),
    (ident(29), ("link", "../2183485629/project.json"), {"clip.mp4": "mp4"}),
    bad(ident(30), "Missing file", "gone.mp4"),
    bad(ident(31), "Sparse 1.1 GiB", "big.mp4", {"big.mp4": ("sparse", 1100 * 1024 * 1024)}),
    bad(ident(32), "An executable", "wallpaper.exe", {"wallpaper.exe": MZ}),
    (ident(33), "fifo", {"clip.mp4": "mp4"}),
    bad(ident(34), "File is a FIFO", "pipe.mp4", {"pipe.mp4": "fifo"}),
    bad(ident(35), "File is a folder", "folder.mp4", {"folder.mp4": "dir"}),
    bad(ident(36), "Empty file field", ""),
]

# Not items at all: listing skips them.
STRAYS = [
    ("notanid", project("notanid", "Not an id", "clip.mp4"), {"clip.mp4": "mp4"}),
    ("123456789012345678901", project("123456789012345678901", "21 digits", "clip.mp4"), {"clip.mp4": "mp4"}),
]

DEFAULT = PLAYABLE + REFUSED + STRAYS


def encode(spec):
    """project.json's bytes for a dict or bytes spec."""
    return spec if isinstance(spec, bytes) else (json.dumps(spec, indent="\t", ensure_ascii=False) + "\n").encode()
