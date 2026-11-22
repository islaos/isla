#!/usr/bin/env python3
# Builds and changes the sandbox's fake Steam library tree (libraryfolders.vdf, the Wallpaper Engine library on a fake removable drive, its Workshop items) for `isla-sandbox fake steam`.
"""Fake Steam library, standard library only (ffmpeg for the clips).

library.py DIR build FFMPEG   DIR/steam (the Steam root, apps 730),
                              DIR/media/SDDA/SteamLibrary (apps 431960 and
                              730, the WE library, its items from
                              library_cases.py), DIR/media/drive/SteamLibrary
                              listed but absent (unmounted); the clips in
                              DIR/media/SDDA/clips (on the same drive, so
                              items hardlink them), made once with FFMPEG.
                              system.sh then moves SDDA to .SDDA-store and
                              bind mounts it back: a real mount, which its
                              `fake steam unmount|mount` take away and back.
library.py DIR we off|on      the vdf without or with 431960
library.py DIR empty|fill     no items, or the default set
library.py DIR fresh          no steamapps/workshop at all: Wallpaper Engine
                              installed, nothing subscribed yet
library.py DIR items N        N synthetic playable items (12000000NN),
                              hardlinks of one clip, beside the others
library.py DIR add            one new item, as Steam downloads one (the
                              workshop folders made first when missing)
library.py DIR clips DEST     the three clean clips (mp4, webm, mkv) copied
                              into DEST, a folder under DIR: the safe way
                              to get test videos (the items' tree is
                              hostile, see library_cases.py)
library.py DIR running default|one|none
                              the running games Settings > Games shows
                              (games.py: the fake games, built with the
                              library)
"""

import json
import os
import re
import shutil
import subprocess
import stat
import sys

import games
from art import draw
from library_cases import DEFAULT, encode, project

WE = "431960"
SYNTHETIC = 1200000000
ADDED = 1300000000


def paths(root):
    return {
        "root": root,
        "steam": os.path.join(root, "steam"),
        "vdf": os.path.join(root, "steam", "steamapps", "libraryfolders.vdf"),
        "we": os.path.join(root, "media", "SDDA", "SteamLibrary"),
        "drive": os.path.join(root, "media", "drive", "SteamLibrary"),
        "clips": os.path.join(root, "media", "SDDA", "clips"),
        "stored_clips": os.path.join(root, "media", ".SDDA-store", "clips"),
        "workshop": os.path.join(root, "media", "SDDA", "SteamLibrary", "steamapps", "workshop"),
        "content": os.path.join(root, "media", "SDDA", "SteamLibrary", "steamapps", "workshop", "content", WE),
        "downloads": os.path.join(root, "media", "SDDA", "SteamLibrary", "steamapps", "workshop", "downloads", WE),
    }


def vdf(p, we):
    """libraryfolders.vdf as Steam writes it, tabs and all."""
    libraries = [(p["steam"], {"730": "0"}), (p["we"], {WE: "1048576000", "730": "73413231927"} if we else {"730": "73413231927"}), (p["drive"], {"228980": "157818239"})]
    out = ['"libraryfolders"', "{"]
    for k, (path, apps) in enumerate(libraries):
        out += ['\t"%d"' % k, "\t{", '\t\t"path"\t\t"%s"' % path, '\t\t"label"\t\t""', '\t\t"contentid"\t\t"%d"' % (4954646577105591788 + k)]
        out += ['\t\t"totalsize"\t\t"0"', '\t\t"update_clean_bytes_tally"\t\t"0"', '\t\t"time_last_update_verified"\t\t"1791948723"', '\t\t"apps"', "\t\t{"]
        out += ['\t\t\t"%s"\t\t"%s"' % app for app in apps.items()] + ["\t\t}", "\t}"]
    write(p["vdf"], ("\n".join(out + ["}"]) + "\n").encode())


def write(path, data):
    """Via a fresh `.tmp` beside it: a stale one (or a link planted there)
    goes first, then O_EXCL|O_NOFOLLOW makes sure the file written is new."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    try:
        os.unlink(tmp)
    except FileNotFoundError:
        pass
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | os.O_CLOEXEC, 0o644)
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    os.replace(path + ".tmp", path)


def clips(p, ffmpeg):
    """clip.mp4 (h264), clip.webm (vp9), clip.mkv (the mp4 remuxed): 2 s of 320x180."""
    os.makedirs(p["clips"], exist_ok=True)
    src = ["-f", "lavfi", "-i", "testsrc2=s=320x180:r=24:d=2"]
    jobs = [
        ("clip.mp4", src + ["-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", "-movflags", "+faststart"]),
        ("clip.webm", src + ["-c:v", "libvpx-vp9", "-deadline", "realtime", "-cpu-used", "8", "-b:v", "300k", "-pix_fmt", "yuv420p"]),
        ("clip.mkv", ["-i", os.path.join(p["clips"], "clip.mp4"), "-c", "copy"]),
    ]
    for name, args in jobs:
        out = os.path.join(p["clips"], name)
        if not os.path.exists(out):
            cmd = [ffmpeg, "-hide_banner", "-loglevel", "error", "-y", *args, "-threads", "2", out]
            subprocess.run(cmd, check=True, stdin=subprocess.DEVNULL, preexec_fn=lambda: os.nice(10))


def place(p, item_dir, name, spec):
    path = os.path.join(item_dir, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if spec in ("mp4", "webm", "mkv"):
        os.link(os.path.join(p["clips"], "clip." + spec), path)
    elif spec == "fifo":
        os.mkfifo(path)
    elif spec == "dir":
        os.mkdir(path)
    elif isinstance(spec, bytes):
        write(path, spec)
    elif spec[0] == "link":
        os.symlink(spec[1], path)
    else:
        with open(path, "wb") as f:
            f.truncate(spec[1])


def make(p, parent, iid, proj, files):
    item_dir = os.path.join(parent, iid)
    if isinstance(proj, tuple) and proj[0] == "dirlink":
        return os.symlink(proj[1], item_dir)
    os.makedirs(item_dir)
    if proj == "fifo":
        os.mkfifo(os.path.join(item_dir, "project.json"))
    elif isinstance(proj, tuple):
        os.symlink(proj[1], os.path.join(item_dir, "project.json"))
    elif proj is not None:
        write(os.path.join(item_dir, "project.json"), encode(proj))
        write(os.path.join(item_dir, "preview.jpg"), draw(sum(map(ord, iid)), "jpg", (320, 180))[0])
    for name, spec in files.items():
        place(p, item_dir, name, spec)
    return None


def empty(p):
    os.makedirs(p["content"], exist_ok=True)
    for entry in os.scandir(p["content"]):
        if entry.is_dir(follow_symlinks=False):
            shutil.rmtree(entry.path)
        else:
            os.unlink(entry.path)


def fill(p):
    empty(p)
    for item in DEFAULT:
        make(p, p["content"], *item)
    write(os.path.join(p["content"], "readme.txt"), b"Not an item: listing skips files.\n")


def items(p, count):
    """Exactly `count` synthetic items beside the rest."""
    os.makedirs(p["content"], exist_ok=True)
    for entry in os.scandir(p["content"]):
        if entry.name.isdigit() and SYNTHETIC <= int(entry.name) < ADDED:
            shutil.rmtree(entry.path)
    for k in range(count):
        iid = str(SYNTHETIC + k)
        os.mkdir(os.path.join(p["content"], iid))
        write(os.path.join(p["content"], iid, "project.json"), encode(project(iid, "Synthetic %d" % k, "clip.mp4", tags=["Abstract"])))
        place(p, os.path.join(p["content"], iid), "clip.mp4", "mp4")


def add(p):
    """As Steam downloads an item: the workshop folders made when missing
    (the first subscription), the item built in workshop/downloads, then
    moved into content in one rename."""
    os.makedirs(p["content"], exist_ok=True)
    os.makedirs(p["downloads"], exist_ok=True)
    taken = {e.name for e in os.scandir(p["content"])}
    iid = next(str(ADDED + k) for k in range(1, 100000) if str(ADDED + k) not in taken)
    make(p, p["downloads"], iid, project(iid, "New download %s" % iid[-3:], "clip.mp4", tags=["Nature"]), {"clip.mp4": "mp4"})
    os.rename(os.path.join(p["downloads"], iid), os.path.join(p["content"], iid))
    return iid


def fresh(p):
    """Wallpaper Engine installed and nothing subscribed: Steam has made no
    steamapps/workshop yet."""
    if os.path.isdir(p["workshop"]):
        shutil.rmtree(p["workshop"])


def build(p, ffmpeg):
    os.makedirs(os.path.join(p["steam"], "steamapps", "common"), exist_ok=True)
    os.makedirs(os.path.join(p["we"], "steamapps", "common", "wallpaper_engine"), exist_ok=True)
    manifest = '"AppState"\n{\n\t"appid"\t\t"431960"\n\t"name"\t\t"Wallpaper Engine"\n\t"installdir"\t\t"wallpaper_engine"\n}\n'
    write(os.path.join(p["we"], "steamapps", "appmanifest_431960.acf"), manifest.encode())
    vdf(p, True)
    clips(p, ffmpeg)
    fill(p)
    games.build(p, write)


def clip_source(p):
    """The clips, also while the drive is not mounted (from its store)."""
    return p["stored_clips"] if os.path.isdir(p["stored_clips"]) else p["clips"]


CLIP_CAP = 100 * 1024 * 1024


def copy_clips(p, dest):
    """Copies only the drive's three clips: each opened without following a
    link, a regular file under CLIP_CAP; DEST must be inside the sandbox and
    outside the fake library."""
    root = os.path.realpath(p["root"])
    dest = os.path.realpath(dest)
    fake = [os.path.realpath(os.path.join(root, d)) for d in ("media", "steam")]
    if not dest.startswith(root + os.sep) or any(dest == f or dest.startswith(f + os.sep) for f in fake):
        sys.exit("steam-fake: clips go to a folder under %s, outside media/ and steam/" % root)
    os.makedirs(dest, exist_ok=True)
    for name in ("clip.mp4", "clip.webm", "clip.mkv"):
        fd = os.open(os.path.join(clip_source(p), name), os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        with os.fdopen(fd, "rb") as src:
            st = os.fstat(fd)
            if not stat.S_ISREG(st.st_mode) or st.st_size > CLIP_CAP:
                sys.exit("steam-fake: %s is not a small regular file" % name)
            write(os.path.join(dest, name), src.read(CLIP_CAP))
        print(os.path.join(dest, name))


# verb: (argument pattern, needs the WE library mounted, action); the
# drive's mount and unmount are system.sh's (a real bind mount needs the
# namespace's capabilities).
VERBS = {
    "build": (r"\S+", False, lambda p, a: build(p, a[0])),
    "we": ("on|off", False, lambda p, a: vdf(p, a == ["on"])),
    "empty": ("", True, lambda p, a: empty(p)),
    "fill": ("", True, lambda p, a: fill(p)),
    "fresh": ("", True, lambda p, a: fresh(p)),
    "items": (r"\d+", True, lambda p, a: items(p, int(a[0]))),
    "add": ("", True, lambda p, a: print(json.dumps({"added": add(p)}))),
    "clips": (r"/\S+", False, lambda p, a: copy_clips(p, a[0])),
    "running": ("default|one|none", False, lambda p, a: games.running(p, a[0], write)),
}


def main(argv):
    verb = VERBS.get(argv[1]) if len(argv) >= 2 else None
    if not verb or not re.fullmatch(verb[0], " ".join(argv[2:])):
        sys.exit(__doc__)
    p = paths(argv[0])
    if verb[1] and not os.path.isdir(p["we"]):
        sys.exit("steam-fake: the WE library is unmounted (fake steam mount)")
    verb[2](p, argv[2:])


if __name__ == "__main__":
    main(sys.argv[1:])
