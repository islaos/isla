# The colors of the installer: Isla's Dark and Light sets, the shell's token snapshot or colors.json read over them, and the shades the templates derive.
"""Token resolution for render.py."""

import json
import re
from pathlib import Path

# Isla's Dark and Light themes (shell/services/theme/builtins.js, derive.js).
DARK = {
    "mode": "dark",
    "sheet": "#000000",
    "raised": "#1f1f1f",
    "chip": "#2b2b2b",
    "selected": "#16304c",
    "accent": "#49a2fe",
    "inkOnAccent": "#000000",
    "ink": "#ffffff",
    "inkDim": "#bfbfbf",
    "inkFaint": "#9b9b9b",
    "danger": "#ff8a80",
}
LIGHT = {
    "mode": "light",
    "sheet": "#eff1f5",
    "raised": "#f9fafc",
    "chip": "#e2e4ea",
    "selected": "#cfe0f7",
    "accent": "#1f63c7",
    "inkOnAccent": "#ffffff",
    "ink": "#474962",
    "inkDim": "#5e6078",
    "inkFaint": "#6f7187",
    "danger": "#b3261e",
}


def rgb(color: str) -> tuple[int, int, int]:
    m = re.fullmatch(r"#([0-9a-fA-F]{6})", color.strip())
    if not m:
        raise ValueError(f"not an opaque #rrggbb color: {color!r}")
    n = int(m.group(1), 16)
    return n >> 16, (n >> 8) & 255, n & 255


def hexed(c: tuple[float, float, float]) -> str:
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in c)


def mix(a: str, b: str, t: float) -> str:
    """`a` moved toward `b` by `t`."""
    return hexed(tuple(x + (y - x) * t for x, y in zip(rgb(a), rgb(b), strict=True)))


def load(path: str | None) -> dict:
    if not path:
        return {}
    try:
        data = json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def resolve(tokens_file: str | None, colors_file: str | None, mode: str | None) -> dict:
    given = load(tokens_file)
    colors = load(colors_file)
    chosen = given.get("mode") or mode or colors.get("mode")
    base = dict(LIGHT if chosen == "light" else DARK)
    if not given and isinstance(colors.get("primary"), str):
        try:
            rgb(colors["primary"])
            base["accent"] = colors["primary"]
        except ValueError:
            pass
    for key in base:
        value = given.get(key)
        if key == "mode" or not isinstance(value, str):
            continue
        try:
            rgb(value)
        except ValueError:
            continue
        base[key] = value
    if not given and base["mode"] == "light":
        base["selected"] = mix(base["sheet"], base["accent"], 0.2)
    return base


def derive(t: dict) -> dict:
    """The tokens plus what the templates derive from them."""
    out = dict(t)
    ink, sheet, raised, chip = t["ink"], t["sheet"], t["raised"], t["chip"]
    out["chipHover"] = mix(chip, ink, 0.05)
    out["chipPress"] = mix(chip, ink, 0.1)
    out["disabled"] = mix(sheet, ink, 0.48)
    out["disabledFill"] = mix(sheet, raised, 0.8)
    out["line"] = mix(raised, ink, 0.12)
    out["handleHover"] = mix(raised, ink, 0.22)
    r, g, b = rgb(ink)
    out["hoverFill"] = f"rgba({r}, {g}, {b}, 0.07)"
    # Qt Quick reads #aarrggbb: the ink at 12%.
    out["ink12"] = "#1f" + ink.lstrip("#")
    return out
