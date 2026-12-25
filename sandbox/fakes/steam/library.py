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
import sys

import games
from tree import add, build, empty, fill, fresh, items
from vfs import copy_clips, paths, vdf, write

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
