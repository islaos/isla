# Formatter adapters: count the files each formatter would change.
import shutil
import tempfile
from collections import Counter
from pathlib import Path

from core.repo import Repo
from linters.tools import crates, files_for, relative, run_tool


def rustfmt(repo: Repo) -> Counter:
    counts: Counter = Counter()
    for crate in crates(repo):
        out = run_tool(repo, ["cargo", "fmt", "--", "--check", "-l"], cwd=repo.root / crate)
        counts.update(relative(repo, line, repo.root / crate) for line in out.splitlines() if line.strip())
    return counts


def ruff_format(repo: Repo) -> Counter:
    files = files_for(repo, "ruff-format", "python")
    argv = ["ruff", "format", "--no-cache", "--check", "--output-format", "concise", *files]
    out = run_tool(repo, argv) if files else ""
    return Counter(relative(repo, line.split(":", 1)[0]) for line in out.splitlines() if ": unformatted" in line)


def shfmt(repo: Repo) -> Counter:
    files = files_for(repo, "shfmt", "shell")
    out = run_tool(repo, ["shfmt", "--list", "--indent", "2", *files]) if files else ""
    return Counter(relative(repo, line) for line in out.splitlines())


def stylua(repo: Repo) -> Counter:
    files = files_for(repo, "stylua", "lua")
    out = run_tool(repo, ["stylua", "--check", "--output-format", "summary", *files]) if files else ""
    return Counter(relative(repo, line) for line in out.splitlines() if line.endswith(".lua"))


def prettier(repo: Repo) -> Counter:
    files = [path for lang in ("js", "jsx", "css") for path in files_for(repo, "prettier", lang)]
    out = run_tool(repo, ["prettier", "--list-different", *files]) if files else ""
    return Counter(relative(repo, line) for line in out.splitlines())


def qmlformat(repo: Repo) -> Counter:
    """qmlformat only writes files: it formats a copy, compared with the original."""
    files = files_for(repo, "qmlformat", "qml")
    if not files:
        return Counter()
    with tempfile.TemporaryDirectory() as tmp:
        copies = {path: Path(tmp, path) for path in files}
        for path, copy in copies.items():
            copy.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(repo.root / path, copy)
        run_tool(repo, ["qmlformat", "--settings", ".qmlformat.ini", "--inplace", *map(str, copies.values())])
        return Counter(path for path, copy in copies.items() if copy.read_bytes() != (repo.root / path).read_bytes())


def clang_format(repo: Repo) -> Counter:
    """The C++ and shader files that .clang-format would change."""
    files = [path for lang in ("cpp", "glsl") for path in files_for(repo, "clang-format", lang)]
    out = run_tool(repo, ["clang-format", "--dry-run", *files], stream="stderr") if files else ""
    changed = {line.split(":", 1)[0] for line in out.splitlines() if "[-Wclang-format-violations]" in line}
    return Counter(relative(repo, path) for path in changed)


FORMATTERS = {
    "rustfmt": rustfmt,
    "ruff-format": ruff_format,
    "clang-format": clang_format,
    "shfmt": shfmt,
    "stylua": stylua,
    "prettier": prettier,
    "qmlformat": qmlformat,
}
