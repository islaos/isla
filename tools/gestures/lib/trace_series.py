# Reads a frame trace for compare_traces.py: the subject's values per frame, where each movement starts, and the frames of the nth one.
import json
import math
import pathlib

STILL_MS, EPS = 150, 0.05


def pick(frame, subject):
    """The subject's raw values in one frame, or None when absent."""
    kind, _, key = subject.partition(":")
    if kind == "pill":
        return {f: float(frame.get(f, 0)) for f in ("w", "h", "r")}
    rects = [b for b in frame.get("bubbles") or [] if b.get("kind") == kind and (not key or b.get("key") == key)]
    if not rects:
        return None
    b = rects[-1]
    return {"w": b["w"], "h": b["h"], "r": b.get("r", 0), "x": b["x"]}


def series(path, subject):
    """[(ms, values, gesture)] for the frames where the subject exists."""
    out = []
    for line in pathlib.Path(path).read_text().splitlines():
        if line.strip():
            f = json.loads(line)
            v = pick(f, subject)
            if v is not None:
                out.append((float(f["ms"]), v, bool(f.get("gesture"))))
    return out


def movements(s):
    """(moved per frame, onsets): an onset is the last still frame before a change that follows
    at least 150 ms without one."""
    moved = [False] + [any(abs(s[i][1][k] - s[i - 1][1][k]) > EPS for k in s[i][1]) for i in range(1, len(s))]
    onsets, still_since = [], -math.inf
    for i in range(1, len(s)):
        if moved[i] and s[i - 1][0] - still_since >= STILL_MS:
            onsets.append(i - 1)
        if moved[i]:
            still_since = s[i][0]
    return moved, onsets


def released(s, start):
    """The last pressed frame before the pointer lets go, from `start` on; when the pointer was
    already let go by `start` (the subject only moves after the release), the last pressed frame
    before it; None without any press."""
    after = next((i - 1 for i in range(max(1, start), len(s)) if s[i - 1][2] and not s[i][2]), None)
    if after is not None:
        return after
    return next((i for i in range(min(start, len(s) - 1), -1, -1) if s[i][2]), None)


def segment(s, n, align, window):
    """(frames, lead ms) of the nth movement: from its onset (or, aligned on "release", the last
    pressed frame from there on) to the next movement or `window` ms, whichever comes first; lead
    is its start minus the first movement's onset."""
    moved, onsets = movements(s)
    if len(onsets) < n:
        return None, 0
    start = onsets[n - 1] if align != "release" else released(s, onsets[n - 1])
    if start is None:
        return None, 0
    # The movement under way from the start (a release may come after a still hold, so
    # its own onset can sit just after the start) runs until the next onset.
    first = next((i for i in range(start + 1, len(s)) if moved[i]), len(s))
    end = next((o for o in onsets if o >= first), len(s))
    if window:
        end = next((i for i in range(start, end) if s[i][0] - s[start][0] > window), end)
    return s[start:end], s[start][0] - s[onsets[0]][0]
