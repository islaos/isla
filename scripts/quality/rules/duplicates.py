# Duplicate code: runs of `duplicate_window` (off when unset) identical significant lines in two places, counted per file.
import re
from collections import defaultdict

from core.repo import Repo
from rules.patterns import split_comments

SIGNIFICANT = re.compile(r"[A-Za-z0-9_]{3}")
SKIPPED = re.compile(r"(import|pragma|from|use|mod|pub use)\b")


def significant_lines(repo: Repo, path: str) -> list[tuple[int, str]]:
    """(line number, normalized code) of the lines that carry meaning: no comments, braces or imports."""
    out = []
    for number, (code, _) in enumerate(split_comments(repo.text(path), repo.sources.get(path)), 1):
        line = " ".join(code.split())
        if SIGNIFICANT.search(line) and not SKIPPED.match(line):
            out.append((number, line))
    return out


def windows(lines: list[tuple[int, str]], size: int):
    """(start index, hash) of each window of `size` lines that is not mostly one repeated line."""
    texts = [line for _, line in lines]
    for start in range(len(texts) - size + 1):
        chunk = texts[start : start + size]
        if len(set(chunk)) * 2 >= size:
            yield start, hash(tuple(chunk))


def index(repo: Repo, size: int):
    """Window hash -> [(path, start index)], plus each path's significant lines."""
    seen = defaultdict(list)
    lines = {}
    for path in sorted(repo.checked("duplicates")):
        lines[path] = significant_lines(repo, path)
        for start, digest in windows(lines[path], size):
            seen[digest].append((path, start))
    return seen, lines


def repeated(spots: list[tuple[str, int]], size: int) -> bool:
    """Whether the window sits in two places that do not overlap."""
    first_path, first_start = spots[0]
    return any(p != first_path or abs(s - first_start) >= size for p, s in spots[1:])


def duplicated_lines(repo: Repo) -> dict[str, int]:
    """Per file, the lines inside a window found elsewhere (another file, or far apart here)."""
    size = repo.limits.get("duplicate_window")
    if not size:
        return {}
    seen, lines = index(repo, size)
    marked = defaultdict(set)
    for spots in seen.values():
        if len(spots) < 2 or not repeated(spots, size):
            continue
        for path, start in spots:
            marked[path].update(number for number, _ in lines[path][start : start + size])
    return {path: len(numbers) for path, numbers in marked.items() if not repo.exempt("duplicates", path)}
