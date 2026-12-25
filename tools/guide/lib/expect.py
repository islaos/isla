# What each Features row must do for rows.py: a check on the island's state after the click, and the rows that toggle.
import os

from probe import LOCK_MARK, SCREEN, as_json, ipc, sb, shots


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


def shot_saved(s, b):
    return shots() > b["shots"]


EXPECT = {
    "files": app("files"),
    "spotify": app("spotify"),
    "calendar": app("calendar"),
    "meeting": quiet,
    "whatsapp": app("whatsapp"),
    "slack": app("slack"),
    "discord": app("discord"),
    "telegram": app("telegram"),
    "ytmusic": app("ytmusic"),
    "settings": lambda s, b: s["settings"] != "",
    "launcher": lambda s, b: s["launcher"] == "apps",
    "calculator": lambda s, b: s["launcher"] == "calc",
    "emoji": lambda s, b: s["launcher"] == "emoji",
    "clipboard": lambda s, b: s["launcher"] == "clip",
    "capture": lambda s, b: s["capture"] == "screenshot",
    "shot-monitor": shot_saved,
    "shot-window": shot_saved,
    "record-region": lambda s, b: s["tool"] == "record" or s["recorder"] != "idle",
    "record-monitor": lambda s, b: s["recorder"] != "idle",
    "annotate": lambda s, b: s["annotate"] != "",
    "color": lambda s, b: s["tool"] == "color",
    "text": lambda s, b: s["tool"] == "text",
    "overview": lambda s, b: s["overview"],
    "switcher": lambda s, b: s["switcher"],
    "wallpaper": page("wallpaper"),
    "shaders": page("wallpaper"),
    "videos": page("wallpaper"),
    "workshop": page("workshop"),
    "wallhaven": page("wallhaven"),
    "dark": flip("palette"),
    "appearance": section("appearance"),
    "keyboard": section("keyboard"),
    "control": page("front"),
    "sound": page("sound"),
    "network": page("network"),
    "bluetooth": page("bluetooth"),
    "display": page("display"),
    "displays": section("displays"),
    "media-keys": page("sound"),
    "night": flip("night"),
    "monitors-off": dpms_off,
    "power-mode": page("power"),
    "awake": page("power"),
    "game": flip("game"),
    "inuse": page("front"),
    "system": card("system"),
    "vpn": card("vpn"),
    "tailscale": card("tailscale"),
    "nixos": card("nixos"),
    "location": section("location"),
    "privacy": section("privacy"),
    "polkit": stays,
    "lock": lock_mark,
    "lockidle": section("lockidle"),
    "suspend": lock_mark,
    "logout": lambda s, b: s["session"] == "logout",
    "reboot": lambda s, b: s["session"] == "reboot",
    "poweroff": lambda s, b: s["session"] == "poweroff",
    "emergency": stays,
    "features": lambda s, b: s["guide"],
    "panel": lambda s, b: s["openView"] == "panel",
    "notifications": lambda s, b: s["openView"] == "notifications",
    "clear-notifications": notif_gone,
    "dnd": flip("dnd"),
    "timer": card("timer"),
    "weather": card("weather"),
    "media": card("media"),
    "lyrics": card("lyrics"),
    "notes": card("notes"),
    "glances": lambda s, b: s["index"] != b["index"],
    "bubbles": lambda s, b: s["bubbles"] != b["bubbles"],
    "quick-actions": lambda s, b: s["menu"],
    "edit": lambda s, b: s["edit"],
    "pin": flip("pinned"),
    "keep-open": stays,
    "size": section("island"),
    "demo": flip("demo"),
    "island": section("island"),
}
# Toggles, by the state key they flip: clicked once more to put them back.
TOGGLES = {"dark": "palette", "night": "night", "game": "game", "dnd": "dnd", "pin": "pinned", "demo": "demo"}
