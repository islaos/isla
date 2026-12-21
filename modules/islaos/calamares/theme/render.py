# Fills Calamares' branding templates with Isla's tokens: the build's dark defaults, or the live user's current Isla colors at launch.
"""Render islaOS' Calamares branding from Isla's theme.

The branding files carry {{name}} marks for every color and @out@ for the
config root. Usage:

    render.py SRC DEST --root DIR [--tokens FILE] [--colors FILE] [--mode dark|light]

TOKENS is the JSON the Isla shell writes while the live session runs
(shell/live/InstallerTheme.qml): opaque "#rrggbb" values for sheet, raised,
chip, selected, accent, inkOnAccent, ink, inkDim, inkFaint and danger, and
the mode. Without it, COLORS (Isla's colors.json) gives the mode and the
accent, and the built-in dark or light set stands in. Everything else the
templates need (hover fills, lines, disabled grays) is derived from those.
"""

import argparse
import re
import shutil
import sys
from pathlib import Path

# python -I leaves the script's directory off the path.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from isla_tokens import derive, resolve  # noqa: E402

TEXT_SUFFIXES = {".qss", ".qml", ".desc", ".svg"}

def render(src: Path, dest: Path, root: str, tokens: dict) -> None:
    if dest.exists():
        shutil.rmtree(dest)
    for path in sorted(src.rglob("*")):
        target = dest / path.relative_to(src)
        if path.is_dir():
            target.mkdir(parents=True, exist_ok=True)
        elif path.suffix in TEXT_SUFFIXES:
            text = path.read_text().replace("@out@", root)
            text = re.sub(r"\{\{(\w+)\}\}", lambda m: tokens[m.group(1)], text)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(text)
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(path, target)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("src", type=Path, help="the branding template directory (holds branding.desc)")
    ap.add_argument("dest", type=Path, help="where the rendered branding goes (replaced)")
    ap.add_argument("--root", required=True, help="the config root @out@ becomes")
    ap.add_argument("--tokens", help="the Isla shell's token snapshot (JSON)")
    ap.add_argument("--colors", help="Isla's colors.json, for the mode when there is no snapshot")
    ap.add_argument("--mode", choices=["dark", "light"], help="forces the mode")
    args = ap.parse_args()
    render(args.src, args.dest, args.root, derive(resolve(args.tokens, args.colors, args.mode)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
