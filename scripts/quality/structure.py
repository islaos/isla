# Structure rules: files per directory, naming, file headers and INDEX.md.
import os
import re
from collections import Counter

import config

KEBAB = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
SNAKE = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*$")
PASCAL = re.compile(r"^[A-Z][A-Za-z0-9]*$")
INDEX = "INDEX.md"


def dir_files(root, files, limit):
    counts = Counter(os.path.dirname(p) or "." for p in files if not config.is_dir(root, p))
    return {d: n for d, n in counts.items() if n > limit}


def naming(root, files, cfg):
    rules = cfg.get("naming", {})
    allow = set(rules.get("allow", []))
    dirs = {os.path.dirname(p) for p in files} | {p for p in files if config.is_dir(root, p)}
    dirs.discard("")
    found = {}
    for d in list(dirs):
        while d:
            dirs.add(d)
            d = os.path.dirname(d)
    for d in dirs:
        if not KEBAB.match(os.path.basename(d)):
            found[d] = 1
    for p in files:
        name = os.path.basename(p)
        if name in allow or config.is_dir(root, p):
            continue
        if not name_ok(name, rules):
            found[p] = 1
    return found


def name_ok(name, rules):
    stem, ext = name.split(".", 1)[0], config.ext(name)
    if ext in rules.get("pascal", []):
        return bool(PASCAL.match(stem))
    if ext in rules.get("snake", []):
        return bool(SNAKE.match(stem))
    return bool(KEBAB.match(stem))


def header(root, path, cfg):
    """The file's one-line description, or None when it has no header comment."""
    src = cfg["source"]
    markers = src["headers"][config.ext(path)]
    skip = [re.compile(r) for r in src.get("preamble", [])]
    with open(os.path.join(root, path), encoding="utf-8", errors="replace") as f:
        for line in f:
            text = line.strip()
            if any(r.search(line) for r in skip):
                continue
            return describe(text, markers)
    return None


def describe(text, markers):
    for marker in sorted(markers, key=len, reverse=True):
        if text.startswith(marker):
            desc = text[len(marker) :].strip()
            for tail in ("*/", '"""', "'''", "-->"):
                desc = desc.removesuffix(tail).strip()
            return desc or None
    return None


def headers(root, sources, cfg):
    """Descriptions by path (None when missing) and the missing-header violations."""
    descs = {p: header(root, p, cfg) for p in sources}
    return descs, {p: 1 for p, d in descs.items() if d is None}


def render_index(descs):
    by_dir = {}
    for path, desc in sorted(descs.items()):
        by_dir.setdefault(os.path.dirname(path) or ".", []).append((path, desc))
    lines = [
        "# Index",
        "",
        "Map of the source files, one line each from the file's header comment.",
        "Generated: run `nix run .#quality -- --write-index` after adding,",
        "moving or re-describing a file. Do not edit by hand.",
    ]
    for d in sorted(by_dir):
        lines += ["", f"## {d}", ""]
        for path, desc in by_dir[d]:
            lines.append(f"- `{os.path.basename(path)}`: {desc or '(no header yet)'}")
    return "\n".join(lines) + "\n"


def index_state(root, descs, write):
    """Returns an error message when INDEX.md is stale (after rewriting it if asked)."""
    want = render_index(descs)
    path = os.path.join(root, INDEX)
    have = open(path, encoding="utf-8").read() if os.path.exists(path) else None
    if have == want:
        return None
    if write:
        with open(path, "w", encoding="utf-8") as f:
            f.write(want)
        return None
    return f"{INDEX} is stale: run `nix run .#quality -- --write-index`"
