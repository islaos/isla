# Linter adapters: run each external linter and count its findings per file.
import json
import os
import re
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

from core.repo import Repo
from linters import qml_imports


class LinterError(Exception):
    """A linter could not run or produced output the checker cannot read."""


def run_tool(repo: Repo, argv: list[str], cwd: Path | None = None) -> str:
    try:
        done = subprocess.run(argv, cwd=cwd or repo.root, capture_output=True, text=True)
    except FileNotFoundError as err:
        raise LinterError(f"{argv[0]} is not on PATH") from err
    if done.returncode != 0 and not done.stdout.strip():
        raise LinterError(f"{' '.join(argv[:3])} failed:\n{done.stderr.strip()}")
    return done.stdout


def json_stream(text: str):
    """Parse concatenated or line-separated JSON documents."""
    decoder = json.JSONDecoder()
    i = 0
    while (i := skip_space(text, i)) < len(text):
        value, i = decoder.raw_decode(text, i)
        yield value


def skip_space(text: str, i: int) -> int:
    while i < len(text) and text[i].isspace():
        i += 1
    return i


def relative(repo: Repo, name: str, base: Path | None = None) -> str:
    path = Path(name) if Path(name).is_absolute() else (base or repo.root) / name
    return os.path.relpath(path.resolve(), repo.root.resolve())


def args(repo: Repo, linter: str) -> list[str]:
    return list(repo.config.get("linter_args", {}).get(linter, []))


def files_for(repo: Repo, linter: str, lang: str) -> list[str]:
    return sorted(p for p, kind in repo.checked(linter).items() if kind == lang)


def statix(repo: Repo) -> Counter:
    out = run_tool(repo, ["statix", "check", "-o", "json", *args(repo, "statix"), "."])
    counts: Counter = Counter()
    for doc in json_stream(out):
        for report in doc.get("report", []):
            counts[relative(repo, doc["file"])] += len(report.get("diagnostics", [])) or 1
    return counts


def deadnix(repo: Repo) -> Counter:
    files = files_for(repo, "deadnix", "nix")
    out = run_tool(repo, ["deadnix", "-o", "json", *args(repo, "deadnix"), *files]) if files else ""
    return Counter({relative(repo, d["file"]): len(d["results"]) for d in json_stream(out)})


def shellcheck(repo: Repo) -> Counter:
    files = files_for(repo, "shellcheck", "shell")
    out = run_tool(repo, ["shellcheck", "-f", "json1", *args(repo, "shellcheck"), *files]) if files else ""
    comments = json.loads(out)["comments"] if out else []
    return Counter(relative(repo, c["file"]) for c in comments)


def qmllint(repo: Repo) -> Counter:
    files = files_for(repo, "qmllint", "qml")
    if not files:
        return Counter()
    filters = qmllint_filters(repo)
    with tempfile.TemporaryDirectory() as tmp:
        where = qml_imports.mirror(repo, files, Path(tmp))
        paths = [a for p in [tmp, *qml_imports.import_paths()] for a in ("-I", p)]
        argv = ["qmllint", "--json", "-", *paths, *args(repo, "qmllint"), *where.values()]
        out = run_tool(repo, argv, cwd=Path(tmp))
    back = {os.path.normpath(v): k for k, v in where.items()}
    counts: Counter = Counter()
    for entry in json.loads(out).get("files", []):
        found = [
            w
            for w in entry.get("warnings", [])
            if w.get("type") != "info" and not any(f.search(w.get("message", "")) for f in filters)
        ]
        if found:
            name = os.path.normpath(os.path.join(tmp, entry["filename"]))
            counts[back.get(name) or relative(repo, entry["filename"])] += len(found)
    return counts


def qmllint_filters(repo: Repo) -> list[re.Pattern]:
    """`[[qmllint_filter]]` patterns dropping tool noise, each with a reason."""
    out = []
    for entry in repo.config.get("qmllint_filter", []):
        if "pattern" not in entry or not str(entry.get("reason", "")).strip():
            raise LinterError(f"qmllint_filter needs `pattern` and a one-line `reason`: {entry}")
        out.append(re.compile(entry["pattern"]))
    return out


def crates(repo: Repo) -> list[str]:
    return list(repo.config.get("rust_crates", []))


def clippy_output(repo: Repo, crate: str) -> str:
    """A report built by Nix (QUALITY_CLIPPY_REPORTS=crate=file;...), else a live run."""
    env = os.environ.get("QUALITY_CLIPPY_REPORTS", "")
    reports = dict(item.split("=", 1) for item in env.split(";") if item)
    if crate in reports:
        return Path(reports[crate]).read_text(encoding="utf-8")
    argv = ["cargo", "clippy", "--quiet", "--message-format=json", *args(repo, "clippy")]
    return run_tool(repo, argv, cwd=repo.root / crate)


def clippy(repo: Repo) -> Counter:
    counts: Counter = Counter()
    for crate in crates(repo):
        for doc in json_stream(clippy_output(repo, crate)):
            message = doc.get("message") or {}
            spans = [s for s in message.get("spans", []) if s.get("is_primary")]
            if doc.get("reason") == "compiler-message" and spans and message.get("level") in ("warning", "error"):
                counts[relative(repo, spans[0]["file_name"], repo.root / crate)] += 1
    return counts


def rustfmt(repo: Repo) -> Counter:
    counts: Counter = Counter()
    for crate in crates(repo):
        out = run_tool(repo, ["cargo", "fmt", "--", "--check", "-l"], cwd=repo.root / crate)
        counts.update(relative(repo, line, repo.root / crate) for line in out.splitlines() if line.strip())
    return counts


LINTERS = {
    "statix": statix,
    "deadnix": deadnix,
    "shellcheck": shellcheck,
    "qmllint": qmllint,
    "clippy": clippy,
    "rustfmt": rustfmt,
}


def run(repo: Repo, names: list[str]) -> dict[str, dict[str, int]]:
    results = {}
    for name in names:
        if name not in LINTERS:
            raise LinterError(f"unknown linter `{name}` in config (known: {', '.join(LINTERS)})")
        counts = LINTERS[name](repo)
        results[name] = {
            p: n for p, n in counts.items() if p in repo.sources and not repo.exempt(name, p)
        }
    return results
