# Loads quality.toml and lists the repo files the rules look at.
import fnmatch
import os
import subprocess
import tomllib

CONFIG = "quality.toml"


def load(root):
    with open(os.path.join(root, CONFIG), "rb") as f:
        cfg = tomllib.load(f)
    for ex in cfg.get("exempt", []):
        if not ex.get("reason", "").strip():
            raise SystemExit(f"{CONFIG}: exemption {ex.get('paths')} needs a reason")
    for flt in cfg.get("qmllint", {}).get("filter", []):
        if not flt.get("reason", "").strip():
            raise SystemExit(f"{CONFIG}: qmllint filter {flt.get('pattern')!r} needs a reason")
    return cfg


def git_files(root):
    """Tracked and untracked-but-not-ignored paths that exist and are not dirs."""
    out = subprocess.run(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
        cwd=root,
        check=True,
        capture_output=True,
    ).stdout.decode()
    paths = sorted({p for p in out.split("\0") if p})
    return [p for p in paths if os.path.lexists(os.path.join(root, p)) and not hidden(p)]


def hidden(path):
    return any(part.startswith(".") for part in path.split("/"))


def is_dir(root, path):
    return os.path.isdir(os.path.join(root, path))


def ext(path):
    name = os.path.basename(path)
    return name.rsplit(".", 1)[1] if "." in name else ""


def matches(path, patterns):
    """A pattern with a `/` matches the whole path, one without matches any component."""
    parts = path.split("/")
    for pat in patterns:
        if "/" in pat:
            if fnmatch.fnmatchcase(path, pat):
                return True
        elif any(fnmatch.fnmatchcase(part, pat) for part in parts):
            return True
    return False


def sources(root, files, cfg):
    """Regular source files: a configured extension, not ignored, not a symlink."""
    src = cfg["source"]
    exts = set(src["headers"])
    return [
        p
        for p in files
        if ext(p) in exts
        and not matches(p, src.get("ignore", []))
        and not os.path.islink(os.path.join(root, p))
    ]


def exempt(cfg, rule, key):
    path = key.split(":", 1)[0]
    for ex in cfg.get("exempt", []):
        if rule in ex["rules"] and matches(path, ex["paths"]):
            return True
    return False
