#!/usr/bin/env python3
# The fake Steam games for Settings > Games: appmanifests and game folders in the fake Steam root, and the running games fixture (`ISLA_GAMES_RUNNING`).
"""Fake Steam games, standard library only; library.py calls them.

build(p, write)    DIR/steam/steamapps/appmanifest_*.acf and their folders
                   under steamapps/common: a Unity game through Proton
                   (Cities: Skylines II, its crash handler and redist
                   beside it), one with several exes (Baldur's Gate 3), a
                   native one (Factorio, an ELF at bin/x64), one more
                   Proton game (Hades) and two tools the library skips
                   (Proton 9.0, Steam Linux Runtime 3.0); then the
                   running fixture as `default`.
running(p, which, write)
                   DIR/games-running.json: `default` (Cities: Skylines II
                   with the overlay loaded, Baldur's Gate 3 without it),
                   `one` (Cities: Skylines II only) or `none` ([]).
                   isla-system reads it every 2 s while the Games page
                   watches.
"""

import json
import os

# appid, name, installdir, {path under it: bytes, or ("elf", size)}
GAMES = [
    (
        "949230",
        "Cities: Skylines II",
        "Cities Skylines II",
        {
            "Cities2.exe": 700000,
            "Cities2_Data/Managed/readme.txt": 10,
            "UnityCrashHandler64.exe": 90000,
            "_CommonRedist/vcredist/2022/VC_redist.x64.exe": 250000,
        },
    ),
    (
        "1086940",
        "Baldur's Gate 3",
        "Baldurs Gate 3",
        {
            "bin/bg3.exe": 900000,
            "bin/bg3_dx11.exe": 880000,
            "Launcher/LariLauncher.exe": 300000,
            "bin/unins000.exe": 1000,
        },
    ),
    (
        "427520",
        "Factorio",
        "Factorio",
        {"bin/x64/factorio": ("elf", 400000), "bin/x64/libsteam_api.so": ("elf", 300000), "data/changelog.txt": 10},
    ),
    ("1145360", "Hades", "Hades", {"x64/Hades.exe": 600000, "x64Vk/Hades.exe": 600000}),
    ("2805730", "Proton 9.0", "Proton 9.0", {"proton": 100}),
    ("1628350", "Steam Linux Runtime 3.0 (sniper)", "SteamLinuxRuntime_sniper", {"run": 100}),
]

RUNNING = {
    "default": [
        {
            "appid": "949230",
            "name": "Cities: Skylines II",
            "exe": "Cities2",
            "wine": True,
            "pid": 4242,
            "mangohud": True,
        },
        {"appid": "1086940", "name": "Baldur's Gate 3", "exe": "bg3", "wine": True, "pid": 4343, "mangohud": False},
    ],
    "one": [
        {
            "appid": "949230",
            "name": "Cities: Skylines II",
            "exe": "Cities2",
            "wine": True,
            "pid": 4242,
            "mangohud": True,
        }
    ],
    "none": [],
}


def manifest(appid, name, installdir):
    """An appmanifest as Steam writes it, tabs and all (the fields read)."""
    rows = [
        ("appid", appid),
        ("universe", "1"),
        ("name", name),
        ("StateFlags", "4"),
        ("installdir", installdir),
        ("SizeOnDisk", "1048576"),
    ]
    body = "".join('\t"%s"\t\t"%s"\n' % row for row in rows)
    return ('"AppState"\n{\n%s}\n' % body).encode()


def place(path, spec, write):
    """A small stand-in file: zeros of the given size, or an executable
    ELF header padded to it."""
    if isinstance(spec, tuple):
        write(path, b"\x7fELF\x02\x01\x01" + bytes(spec[1] - 7))
        os.chmod(path, 0o755)
    else:
        write(path, bytes(spec))


def build(p, write):
    apps = os.path.join(p["steam"], "steamapps")
    for appid, name, installdir, files in GAMES:
        write(os.path.join(apps, "appmanifest_%s.acf" % appid), manifest(appid, name, installdir))
        for rel, spec in files.items():
            place(os.path.join(apps, "common", installdir, rel), spec, write)
    running(p, "default", write)


def running(p, which, write):
    write(os.path.join(p["root"], "games-running.json"), (json.dumps(RUNNING[which], indent=1) + "\n").encode())
