# The fake Steam library's item tree: the default set, synthetic and added ones, and the whole build.

import os
import shutil

import games
from art import draw
from library_cases import DEFAULT, encode, project
from vfs import clips, vdf, write

SYNTHETIC = 1200000000
ADDED = 1300000000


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
        write(
            os.path.join(p["content"], iid, "project.json"),
            encode(project(iid, "Synthetic %d" % k, "clip.mp4", tags=["Abstract"])),
        )
        place(p, os.path.join(p["content"], iid), "clip.mp4", "mp4")


def add(p):
    """As Steam downloads an item: the workshop folders made when missing
    (the first subscription), the item built in workshop/downloads, then
    moved into content in one rename."""
    os.makedirs(p["content"], exist_ok=True)
    os.makedirs(p["downloads"], exist_ok=True)
    taken = {e.name for e in os.scandir(p["content"])}
    iid = next(str(ADDED + k) for k in range(1, 100000) if str(ADDED + k) not in taken)
    make(
        p,
        p["downloads"],
        iid,
        project(iid, "New download %s" % iid[-3:], "clip.mp4", tags=["Nature"]),
        {"clip.mp4": "mp4"},
    )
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
