#!/usr/bin/env python3
# Resolves a scene step's "@part" to layout coordinates from `isladev deckState` JSON on stdin (usage: part_point.py PART DX DY).
"""Parts, all on DP-2 (pill centre x 1280, the island hangs from y 0):

pill          the pill's centre
pill-bottom   30 px under the pill
bubble:KEY    the centre of bubble KEY (deck.bubbles.trace() rect)
ear[:KEY]     the centre of the newest ear, or of ear KEY
qa:N          row N (0 first) of the quick actions card under the pill:
              neck 12, card padding 4, head 30, rows 34 (mock engine.css)

Prints "X Y" (integers) or exits 1 with a message on stderr.
"""

import json
import sys

PILL_X = 1280


def rect_centre(rects, kind, key):
    found = [r for r in rects if r.get("kind") == kind and (not key or r.get("key") == key)]
    if not found:
        return None
    r = found[-1]
    return r["x"] + r["w"] / 2, r["y"] + r["h"] / 2


def resolve(deck, part):
    h = deck.get("h", 32)
    name, _, arg = part.partition(":")
    if name == "pill":
        return PILL_X, h / 2
    if name == "pill-bottom":
        return PILL_X, h + 30
    if name == "qa":
        return PILL_X, h + 12 + 4 + 30 + 34 * int(arg or 0) + 17
    if name in ("bubble", "ear"):
        return rect_centre(deck.get("bubbles") or [], name, arg)
    return None


def main():
    part, dx, dy = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
    try:
        deck = json.load(sys.stdin)
    except ValueError:
        deck = {}
    at = resolve(deck, part)
    if at is None:
        print(f"no {part} on DP-2", file=sys.stderr)
        return 1
    print(round(at[0] + dx), round(at[1] + dy))
    return 0


if __name__ == "__main__":
    sys.exit(main())
