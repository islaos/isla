#!/usr/bin/env python3
# Opens every Features row in a running sandbox, from the map and from the Settings app's Features, and checks that each opened its feature.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX ISLA_SANDBOX_BIN=.../bin/isla-sandbox \
#   [FOOT=.../bin/foot] python3 tools/guide/rows.py [map|settings]... [--only ID,ID]
# Needs a sandbox started with --with-system-fakes and ISLA_DEV=1
# (isladevguide). The window switcher and Screenshot of the window need a
# window (FOOT, started in the sandbox); Join the meeting, with no joinable meeting there, passes
# when the view closed and nothing opened (Super+Alt+J's own result). Per row:
# everything closes (isladevguide reset), the row is clicked in that
# view, then the island's state is polled for up to 3 s until the
# feature's own mark shows ({openView, launcher, apps, settings, control,
# tool, ...}). A toggle passes when its state flipped and is flipped back
# after. A full run first checks the first look (guideSeen empty): the
# last fourteen days' features are new. Prints one line per row and a
# summary, and exits 1 when the first look or any row failed.
import json
import os
import subprocess
import sys
import time

SANDBOX = os.environ["ISLA_SANDBOX"]
BIN = os.environ.get("ISLA_SANDBOX_BIN", "isla-sandbox")
LOCK_MARK = os.path.join(SANDBOX, "guide-lock-mark")
SCREEN = "DP-2"


def sb(*args):
    out = subprocess.run([BIN, "-s", SANDBOX, *args], capture_output=True, text=True, timeout=30)
    return out.stdout.strip()


def ipc(target, fn, *args):
    return sb("qs", "ipc", "call", target, fn, *args)


def as_json(text, empty):
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        return empty


def state():
    return as_json(ipc("isladevguide", "state"), {})


def card(name):
    return lambda s, b: s["openView"] == "glance" and s["openKey"] == name


def page(name):
    return lambda s, b: s["control"] == name


def section(name):
    return lambda s, b: s["settings"] == name


def app(name):
    return lambda s, b: name in s["apps"]


def flip(key):
    return lambda s, b: s[key] != b[key]


def lock_mark(s, b):
    return os.path.exists(LOCK_MARK)


def dpms_off(s, b):
    mons = as_json(sb("hyprctl", "monitors", "-j"), [])
    return any(m.get("name") == SCREEN and not m.get("dpmsStatus", True) for m in mons)


def notif_gone(s, b):
    temps = as_json(ipc("isladev", "deckState", SCREEN), {}).get("temps", [])
    return not any(k.startswith("notif") for k in temps)


def stays(s, b):
    return s["guide"] == b["guide"] and s["settings"] == b["settings"] and s["openView"] == b["openView"]


def quiet(s, b):
    return not s["guide"] and s["settings"] == "" and s["openView"] == "" and s["apps"] == []


def shots():
    folder = os.path.join(SANDBOX, "pictures", "Screenshots")
    return len(os.listdir(folder)) if os.path.isdir(folder) else 0


def shot_saved(s, b):
    return shots() > b["shots"]


EXPECT = {
    "files": app("files"), "spotify": app("spotify"), "calendar": app("calendar"), "meeting": quiet,
    "whatsapp": app("whatsapp"), "slack": app("slack"), "discord": app("discord"), "telegram": app("telegram"), "ytmusic": app("ytmusic"),
    "settings": lambda s, b: s["settings"] != "",
    "launcher": lambda s, b: s["launcher"] == "apps", "calculator": lambda s, b: s["launcher"] == "calc",
    "emoji": lambda s, b: s["launcher"] == "emoji", "clipboard": lambda s, b: s["launcher"] == "clip",
    "capture": lambda s, b: s["capture"] == "screenshot",
    "shot-monitor": shot_saved, "shot-window": shot_saved,
    "record-region": lambda s, b: s["tool"] == "record" or s["recorder"] != "idle",
    "record-monitor": lambda s, b: s["recorder"] != "idle",
    "annotate": lambda s, b: s["annotate"] != "", "color": lambda s, b: s["tool"] == "color",
    "text": lambda s, b: s["tool"] == "text", "overview": lambda s, b: s["overview"],
    "switcher": lambda s, b: s["switcher"], "wallpaper": page("wallpaper"),
    "shaders": page("wallpaper"), "videos": page("wallpaper"), "workshop": page("workshop"),
    "wallhaven": page("wallhaven"), "dark": flip("palette"), "appearance": section("appearance"),
    "keyboard": section("keyboard"), "control": page("front"), "sound": page("sound"),
    "network": page("network"), "bluetooth": page("bluetooth"), "display": page("display"),
    "displays": section("displays"), "media-keys": page("sound"), "night": flip("night"),
    "monitors-off": dpms_off, "power-mode": page("power"), "awake": page("power"), "game": flip("game"),
    "inuse": page("front"), "system": card("system"), "vpn": card("vpn"), "tailscale": card("tailscale"),
    "nixos": card("nixos"), "location": section("location"), "privacy": section("privacy"),
    "polkit": stays, "lock": lock_mark, "lockidle": section("lockidle"), "suspend": lock_mark,
    "logout": lambda s, b: s["session"] == "logout", "reboot": lambda s, b: s["session"] == "reboot",
    "poweroff": lambda s, b: s["session"] == "poweroff", "emergency": stays,
    "features": lambda s, b: s["guide"], "panel": lambda s, b: s["openView"] == "panel",
    "notifications": lambda s, b: s["openView"] == "notifications", "clear-notifications": notif_gone,
    "dnd": flip("dnd"), "timer": card("timer"), "weather": card("weather"), "media": card("media"),
    "lyrics": card("lyrics"), "agents": card("agents"), "notes": card("notes"),
    "glances": lambda s, b: s["index"] != b["index"], "bubbles": lambda s, b: s["bubbles"] != b["bubbles"],
    "quick-actions": lambda s, b: s["menu"], "edit": lambda s, b: s["edit"], "pin": flip("pinned"),
    "keep-open": stays, "size": section("island"), "demo": flip("demo"), "island": section("island"),
}
# Toggles, by the state key they flip: clicked once more to put them back.
TOGGLES = {"dark": "palette", "night": "night", "game": "game", "dnd": "dnd", "pin": "pinned", "demo": "demo"}


def prepare(fid):
    if os.path.exists(LOCK_MARK):
        os.remove(LOCK_MARK)
    if fid == "clear-notifications":
        sb("notify", "Guide", "A notification to clear")
        time.sleep(0.8)
    if fid in ("switcher", "shot-window") and os.environ.get("FOOT") and "guide" not in sb("hyprctl", "clients"):
        sb("hyprctl", "dispatch", f'hl.dsp.exec_cmd("{os.environ["FOOT"]} -T guide")')
        time.sleep(1.5)
    if fid in ("bubbles", "quick-actions"):
        # Onto the Scratchpad, a glance that can bubble and has quick
        # actions (put in the pill at the start).
        for _ in range(6):
            if as_json(ipc("isladev", "deckState", SCREEN), {}).get("key") == "notes":
                break
            ipc("isla", "glanceNext")
            time.sleep(0.5)


def open_view(view):
    if view == "settings":
        ipc("isla-settings", "open", "features")
    else:
        ipc("isla-guide", "open", "")
    time.sleep(0.6)


def poll_until(test):
    after = {}
    deadline = time.time() + 3
    while time.time() < deadline:
        time.sleep(0.25)
        after = state()
        if after and test(after):
            return True, after
    return False, after


def run(view, fid):
    # A pick still waiting (Record a region, Pick a color) holds every
    # screen tool.
    sb("run", "pkill", "-x", "slurp")
    sb("run", "pkill", "-x", "hyprpicker")
    ipc("isladevguide", "reset", SCREEN)
    sb("hyprctl", "dispatch", 'hl.dsp.dpms({ action = "enable" })')
    time.sleep(0.5)
    prepare(fid)
    open_view(view)
    before = state()
    before["shots"] = shots()
    said = ipc("isladevguide", "click", SCREEN, view, fid)
    ok, after = poll_until(lambda s: EXPECT[fid](s, before))
    if ok and fid in TOGGLES:
        ipc("isladevguide", "reset", SCREEN)
        time.sleep(0.3)
        open_view(view)
        ipc("isladevguide", "click", SCREEN, view, fid)
        key = TOGGLES[fid]
        ok, _ = poll_until(lambda s: s.get(key) == before[key])
    return ok, said, after


def first_look():
    """Before any look (guideSeen empty) the last fourteen days are new:
    Annotate, from the 10-24 batch, carries the mark on the first open."""
    ipc("isladevguide", "reset", SCREEN)
    ipc("isladevstate", "setPref", "guideSeen", '""')
    time.sleep(0.4)
    before = as_json(ipc("isla-guide", "status"), {})
    ipc("isla-guide", "open", "")
    time.sleep(0.6)
    after = as_json(ipc("isla-guide", "status"), {})
    ipc("isla-guide", "close")
    ok = before.get("hasNew") is True and "annotate" in after.get("newIds", []) and after.get("hasNew") is False
    print(("ok   " if ok else "FAIL ") + "first look marks the last fourteen days" + ("" if ok else "  " + json.dumps(after)))
    return ok


def main():
    args = sys.argv[1:]
    only = None
    if "--only" in args:
        only = args[args.index("--only") + 1].split(",")
        args = args[:args.index("--only")]
    views = args or ["map", "settings"]
    ipc("isladevpower", "locker", "touch " + LOCK_MARK)
    ipc("isladevstate", "setPref", "glancePill", "notes")
    ids = only or list(EXPECT)
    failed = [] if only or first_look() else ["first-look"]
    for view in views:
        for fid in ids:
            ok, said, after = run(view, fid)
            print(("ok   " if ok else "FAIL ") + view + " " + fid + ("" if ok else "  " + said + " " + json.dumps(after)))
            if not ok:
                failed.append(view + ":" + fid)
    ipc("isladevguide", "reset", SCREEN)
    ipc("isladevpower", "locker", "")
    ipc("isladevstate", "setPref", "glancePill", "")
    total = len(ids) * len(views)
    rows = [f for f in failed if f != "first-look"]
    print(f"{total - len(rows)} of {total} rows opened their feature")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
