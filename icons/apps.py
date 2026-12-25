# Isla icon registry: one APPS entry per app, with its glyph and colors per style.
from glyph_fns import g_files, g_keychron, g_si, g_solaar
from shapes import LAGUNA, isla_mark

# ------------------------------------------------------------------ apps
# dark: glyph colors on the black tile (style "tile"); light: on the light
# tile (style "color"). A color is "#rrggbb" or a gradient
# ("lin", x1, y1, x2, y2, [(offset, color), ...]) in bounding-box units.
# scale: optical size, so a circle and a thin letter read as equal.
# kind: the category folder of its SVGs, the same under every style.
# draw(doc, style, m): an app drawn on the canvas, no glyph, colors or scale.
# tile: the dark tile's fill when it is not black.

W = "#ffffff"
K = "#000000"

APPS = [
    dict(id="isla", kind="system", name="Isla", draw=isla_mark, tile=LAGUNA),
    dict(
        id="google-chrome",
        kind="web",
        name="Google Chrome",
        glyph=lambda: g_si("googlechrome", [[0], [1], [2], [3]]),
        dark=["#ea4335", "#34a853", "#fbbc04", "#4285f4"],
        scale=0.94,
    ),
    dict(id="whatsapp", kind="chat", name="WhatsApp", glyph=lambda: g_si("whatsapp"), dark=["#25d366"], scale=0.94),
    dict(id="spotify", kind="media", name="Spotify", glyph=lambda: g_si("spotify"), dark=["#1ed760"], scale=0.94),
    dict(
        id="slack",
        kind="chat",
        name="Slack",
        glyph=lambda: g_si("slack", [[2, 3], [5, 4], [6, 7], [0, 1]]),
        dark=["#36c5f0", "#2eb67d", "#ecb22e", "#e01e5a"],
        scale=0.88,
    ),
    dict(
        id="discord",
        kind="chat",
        name="Discord",
        glyph=lambda: g_si("discord"),
        dark=["#6b76f4"],
        light=["#5865f2"],
        scale=0.96,
    ),
    dict(
        id="telegram",
        kind="chat",
        name="Telegram",
        glyph=lambda: g_si("telegram"),
        dark=["#2aabee"],
        light=["#229ed9"],
        scale=0.94,
    ),
    dict(
        id="vscode",
        kind="dev",
        name="Visual Studio Code",
        glyph=lambda: g_si("visualstudiocode"),
        dark=[("lin", 0, 0, 0, 1, [(0, "#4fc1ff"), (1, "#0a7ad4")])],
        light=[("lin", 0, 0, 0, 1, [(0, "#2aa6f5"), (1, "#0065a9")])],
        scale=0.88,
    ),
    dict(
        id="com.mitchellh.ghostty",
        kind="dev",
        name="Ghostty",
        glyph=lambda: g_si("ghostty"),
        dark=["#7d8cff"],
        light=["#3551f3"],
        scale=0.9,
    ),
    dict(
        id="org.gnome.Nautilus",
        kind="system",
        name="Files",
        glyph=g_files,
        dark=["#1c71d8", "#62a0ea"],
        light=["#1a5fb4", "#3584e4"],
        mono=[0.45, 1],
        scale=1.04,
    ),
    dict(
        id="steam",
        kind="media",
        name="Steam",
        glyph=lambda: g_si("steam"),
        dark=[("lin", 0, 0, 0, 1, [(0, "#8fd3ff"), (1, "#2c8ff0")])],
        light=[("lin", 0, 0, 0, 1, [(0, "#1b2838"), (1, "#2a5f8f")])],
        scale=0.94,
    ),
    dict(id="solaar", kind="system", name="Solaar", glyph=g_solaar, dark=["#22c7b4"], light=["#009099"], scale=0.94),
    dict(
        id="obsidian",
        kind="dev",
        name="Obsidian",
        glyph=lambda: g_si("obsidian"),
        dark=[("lin", 0, 0, 1, 1, [(0, "#c4b0ff"), (1, "#7c4ef0")])],
        light=[("lin", 0, 0, 1, 1, [(0, "#a88bfa"), (1, "#6c31e3")])],
        scale=0.9,
    ),
    dict(
        id="firefox",
        kind="web",
        name="Firefox",
        glyph=lambda: g_si("firefoxbrowser"),
        dark=[("lin", 1, 0, 0, 1, [(0, "#ffd84f"), (0.45, "#ff7139"), (1, "#e31587")])],
        scale=0.94,
    ),
    dict(
        id="thunderbird",
        kind="chat",
        name="Thunderbird",
        glyph=lambda: g_si("thunderbird"),
        dark=[("lin", 0, 0, 0, 1, [(0, "#5cc4ff"), (1, "#1373ff")])],
        light=[("lin", 0, 0, 0, 1, [(0, "#2ea8ff"), (1, "#0a5ad8")])],
        scale=0.94,
    ),
    dict(id="chatgpt", kind="web", name="ChatGPT", glyph=lambda: g_si("openai"), dark=[W], scale=0.92),
    dict(
        id="gemini",
        kind="web",
        name="Gemini",
        glyph=lambda: g_si("googlegemini"),
        dark=[("lin", 0, 0, 1, 1, [(0, "#4f8ff7"), (0.55, "#9b72cb"), (1, "#e06f7a")])],
        scale=1.06,
    ),
    dict(
        id="youtube-music",
        kind="media",
        name="YouTube Music",
        glyph=lambda: g_si("youtubemusic"),
        dark=["#ff1f45"],
        light=["#ff0033"],
        scale=0.94,
    ),
    dict(id="x", kind="web", name="X", glyph=lambda: g_si("x"), dark=[W], scale=0.8),
    dict(
        id="instagram",
        kind="web",
        name="Instagram",
        glyph=lambda: g_si("instagram"),
        dark=[("lin", 0, 1, 1, 0, [(0, "#ffd600"), (0.3, "#ff7a00"), (0.6, "#ff0069"), (1, "#7d3cff")])],
        scale=0.88,
    ),
    dict(
        id="soundcloud",
        kind="media",
        name="SoundCloud",
        glyph=lambda: g_si("soundcloud"),
        dark=[("lin", 0, 0, 0, 1, [(0, "#ff9a1f"), (1, "#ff4a00")])],
        scale=1.0,
    ),
    dict(id="keychron", kind="system", name="Keychron", glyph=g_keychron, dark=[W, W], scale=0.94),
    dict(
        id="zed",
        kind="dev",
        name="Zed",
        glyph=lambda: g_si("zedindustries"),
        dark=["#6aa5ff"],
        light=["#084ccf"],
        scale=0.88,
    ),
    dict(
        id="sunshine",
        kind="media",
        name="Sunshine",
        glyph=lambda: g_si("sunshine", [[0], [1], [2], [3]]),
        dark=["#fdd107", "#f89a1c", "#ef3e23", "#f26222"],
        scale=0.94,
    ),
    # NordVPN's tray icon is its state: the brand blue on, dimmed off. A
    # dome shorter than wide, so scaled past the round marks.
    dict(id="nordvpn", kind="system", name="NordVPN", glyph=lambda: g_si("nordvpn"), dark=["#4687ff"], scale=0.98),
    dict(
        id="nordvpn-disconnected",
        kind="system",
        name="NordVPN, disconnected",
        glyph=lambda: g_si("nordvpn"),
        dark=["#8e8e93"],
        mono=[0.45],
        scale=0.98,
    ),
]


def light_of(app):
    if "light" in app:
        return app["light"]
    return [K if c == W else c for c in app["dark"]]
