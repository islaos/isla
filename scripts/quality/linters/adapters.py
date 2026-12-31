# Linter adapters: run each external linter and count its findings per file.
import json
import os
from collections import Counter
from pathlib import Path

from core.repo import Repo
from linters.formatters import FORMATTERS
from linters.qml_lint import qmllint
from linters.tools import LinterError, args, crates, files_for, json_stream, relative, run_tool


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


def ruff(repo: Repo) -> Counter:
    files = files_for(repo, "ruff", "python")
    argv = ["ruff", "check", "--no-cache", "--output-format", "json", *args(repo, "ruff"), *files]
    found = json.loads(run_tool(repo, argv)) if files else []
    return Counter(relative(repo, finding["filename"]) for finding in found)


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


LINTERS = {
    "statix": statix,
    "deadnix": deadnix,
    "shellcheck": shellcheck,
    "qmllint": qmllint,
    "clippy": clippy,
    "ruff": ruff,
    **FORMATTERS,
}


def run(repo: Repo, names: list[str]) -> dict[str, dict[str, int]]:
    results = {}
    for name in names:
        if name not in LINTERS:
            raise LinterError(f"unknown linter `{name}` in config (known: {', '.join(LINTERS)})")
        counts = LINTERS[name](repo)
        results[name] = {p: n for p, n in counts.items() if p in repo.sources and not repo.exempt(name, p)}
    return results
