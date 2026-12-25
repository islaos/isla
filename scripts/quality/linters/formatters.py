# Formatter adapters: count the files each formatter would change.
from collections import Counter

from core.repo import Repo
from linters.tools import crates, files_for, relative, run_tool


def rustfmt(repo: Repo) -> Counter:
    counts: Counter = Counter()
    for crate in crates(repo):
        out = run_tool(repo, ["cargo", "fmt", "--", "--check", "-l"], cwd=repo.root / crate)
        counts.update(relative(repo, line, repo.root / crate) for line in out.splitlines() if line.strip())
    return counts


def clang_format(repo: Repo) -> Counter:
    """The C++ and shader files that .clang-format would change."""
    files = [path for lang in ("cpp", "glsl") for path in files_for(repo, "clang-format", lang)]
    out = run_tool(repo, ["clang-format", "--dry-run", *files], stream="stderr") if files else ""
    changed = {line.split(":", 1)[0] for line in out.splitlines() if "[-Wclang-format-violations]" in line}
    return Counter(relative(repo, path) for path in changed)
