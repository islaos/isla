# The fake Steam library's files: paths, the atomic writer, libraryfolders.vdf, the clips and the clips' copy.

import contextlib
import os
import stat
import subprocess
import sys

WE = "431960"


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
    libraries = [
        (p["steam"], {"730": "0"}),
        (p["we"], {WE: "1048576000", "730": "73413231927"} if we else {"730": "73413231927"}),
        (p["drive"], {"228980": "157818239"}),
    ]
    out = ['"libraryfolders"', "{"]
    for k, (path, apps) in enumerate(libraries):
        out += [
            '\t"%d"' % k,
            "\t{",
            '\t\t"path"\t\t"%s"' % path,
            '\t\t"label"\t\t""',
            '\t\t"contentid"\t\t"%d"' % (4954646577105591788 + k),
        ]
        out += [
            '\t\t"totalsize"\t\t"0"',
            '\t\t"update_clean_bytes_tally"\t\t"0"',
            '\t\t"time_last_update_verified"\t\t"1791948723"',
            '\t\t"apps"',
            "\t\t{",
        ]
        out += ['\t\t\t"%s"\t\t"%s"' % app for app in apps.items()] + ["\t\t}", "\t}"]
    write(p["vdf"], ("\n".join(out + ["}"]) + "\n").encode())


def write(path, data):
    """Via a fresh `.tmp` beside it: a stale one (or a link planted there)
    goes first, then O_EXCL|O_NOFOLLOW makes sure the file written is new."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with contextlib.suppress(FileNotFoundError):
        os.unlink(tmp)
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW | os.O_CLOEXEC, 0o644)
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    os.replace(path + ".tmp", path)


def clips(p, ffmpeg):
    """clip.mp4 (h264), clip.webm (vp9), clip.mkv (the mp4 remuxed): 2 s of 320x180."""
    os.makedirs(p["clips"], exist_ok=True)
    src = ["-f", "lavfi", "-i", "testsrc2=s=320x180:r=24:d=2"]
    jobs = [
        (
            "clip.mp4",
            src + ["-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", "-movflags", "+faststart"],
        ),
        (
            "clip.webm",
            src
            + ["-c:v", "libvpx-vp9", "-deadline", "realtime", "-cpu-used", "8", "-b:v", "300k", "-pix_fmt", "yuv420p"],
        ),
        ("clip.mkv", ["-i", os.path.join(p["clips"], "clip.mp4"), "-c", "copy"]),
    ]
    for name, args in jobs:
        out = os.path.join(p["clips"], name)
        if not os.path.exists(out):
            cmd = [ffmpeg, "-hide_banner", "-loglevel", "error", "-y", *args, "-threads", "2", out]
            subprocess.run(cmd, check=True, stdin=subprocess.DEVNULL, preexec_fn=lambda: os.nice(10))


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
