# External linters, each reduced to a warning count per file.
import json
import os
import re
import shutil
import subprocess
import tempfile
from collections import Counter

import config

SLOW = {"qmllint", "clippy"}
SINGLETON = re.compile(r"^\s*pragma\s+Singleton\b", re.M)


def run(cmd, root, ok=(0, 1)):
    proc = subprocess.run(cmd, cwd=root, capture_output=True, text=True)
    if proc.returncode not in ok:
        raise SystemExit(f"{cmd[0]} failed ({proc.returncode}):\n{proc.stderr}{proc.stdout}")
    return proc


def by_ext(sources, *exts):
    return [p for p in sources if config.ext(p) in exts]


def nixfmt(root, sources, _cfg):
    files = by_ext(sources, "nix")
    err = run(["nixfmt", "--check", *files], root).stderr if files else ""
    return {m: 1 for m in re.findall(r"^(.+): not formatted$", err, re.M)}


def statix(root, sources, _cfg):
    found = {}
    for path in by_ext(sources, "nix"):
        out = run(["statix", "check", "-o", "json", path], root).stdout.strip()
        if out:
            found[path] = len(json.loads(out)["report"])
    return found


def deadnix(root, sources, _cfg):
    files = by_ext(sources, "nix")
    out = run(["deadnix", "-o", "json", *files], root).stdout if files else ""
    reports = [json.loads(line) for line in out.splitlines() if line.strip()]
    return {r["file"]: len(r["results"]) for r in reports if r["results"]}


def shellcheck(root, sources, _cfg):
    files = by_ext(sources, "sh")
    out = run(["shellcheck", "-f", "json1", *files], root).stdout if files else ""
    return dict(Counter(c["file"] for c in json.loads(out or "{}").get("comments", [])))


def rustfmt(root, _sources, cfg):
    found = Counter()
    for crate in cfg.get("rust", {}).get("crates", []):
        manifest = os.path.join(crate, "Cargo.toml")
        out = run(["cargo", "fmt", "--check", "--manifest-path", manifest], root).stdout
        for path in re.findall(r"^Diff in (.+?)(?::\d+:| at line \d+:)", out, re.M):
            found[os.path.relpath(path, root)] += 1
    return dict(found)


def clippy(root, _sources, cfg):
    """Reads the reports the flake builds (clippy.nix): crate=report;..."""
    env = os.environ.get("QUALITY_CLIPPY_REPORTS", "")
    reports = dict(item.split("=", 1) for item in env.split(";") if item)
    found = Counter()
    for crate in cfg.get("rust", {}).get("crates", []):
        if crate not in reports:
            raise SystemExit(f"clippy: no report for {crate}; run `nix run .#quality`")
        seen = set()
        with open(reports[crate], encoding="utf-8") as f:
            for line in f:
                for key in clippy_warnings(line):
                    if key not in seen:
                        seen.add(key)
                        found[os.path.join(crate, key[0])] += 1
    return dict(found)


def clippy_warnings(line):
    msg = json.loads(line) if line.startswith("{") else {}
    if msg.get("reason") != "compiler-message":
        return []
    diag = msg["message"]
    spans = [s for s in diag["spans"] if s["is_primary"]]
    if diag["level"] not in ("warning", "error") or not spans:
        return []
    code = (diag.get("code") or {}).get("code", "")
    return [(spans[0]["file_name"], spans[0]["line_start"], code, diag["message"])]


def qmllint(root, sources, cfg):
    files = by_ext(sources, "qml")
    if not files:
        return {}
    opts = cfg.get("qmllint", {})
    paths = [p for p in os.environ.get("QUALITY_QML_IMPORT_PATHS", "").split(":") if p]
    if not paths or not shutil.which("qmllint"):
        raise SystemExit("qmllint: no QML import paths; run `nix run .#quality`")
    with tempfile.TemporaryDirectory() as tmp:
        where = mirror(root, files, opts.get("modules", {}), tmp)
        args = ["qmllint", "--json", os.path.join(tmp, "out.json")]
        for p in [tmp, *paths]:
            args += ["-I", p]
        run([*args, *where.values()], tmp, ok=(0, 1, 255))
        with open(os.path.join(tmp, "out.json"), encoding="utf-8") as f:
            report = json.load(f)
    back = {v: k for k, v in where.items()}
    filters = [re.compile(f["pattern"]) for f in opts.get("filter", [])]
    found = Counter()
    for entry in report["files"]:
        for w in entry["warnings"]:
            if w["type"] != "info" and not any(r.search(w["message"]) for r in filters):
                found[back[os.path.normpath(os.path.join(tmp, entry["filename"]))]] += 1
    return dict(found)


def mirror(root, files, modules, tmp):
    """Copies each module root to <tmp>/<prefix> with a generated qmldir per
    directory, so `import <prefix>.dir` and singletons resolve as at runtime.
    Returns the path qmllint sees for each file."""
    where = {p: os.path.join(root, p) for p in files}
    for prefix, src in modules.items():
        dest = os.path.join(tmp, *prefix.split("."))
        shutil.copytree(os.path.join(root, src), dest, symlinks=True)
        for d, _, names in os.walk(dest):
            qml = sorted(n for n in names if n.endswith(".qml") and n[0].isupper())
            write_qmldir(d, qml, prefix, dest)
        for p in files:
            if p.startswith(src.rstrip("/") + "/"):
                where[p] = os.path.join(dest, os.path.relpath(p, src))
    return where


def write_qmldir(d, names, prefix, dest):
    qmldir = os.path.join(d, "qmldir")
    if os.path.exists(qmldir):
        return
    rel = os.path.relpath(d, dest)
    lines = [f"module {prefix}" + ("" if rel == "." else "." + rel.replace(os.sep, "."))]
    for name in names:
        with open(os.path.join(d, name), encoding="utf-8", errors="replace") as f:
            single = "singleton " if SINGLETON.search(f.read()) else ""
        lines.append(f"{single}{name[:-4]} 1.0 {name}")
    with open(qmldir, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


ALL = {
    "qmllint": qmllint,
    "clippy": clippy,
    "rustfmt": rustfmt,
    "nixfmt": nixfmt,
    "statix": statix,
    "deadnix": deadnix,
    "shellcheck": shellcheck,
}
