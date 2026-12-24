# Layout rules: loose files and subdirectories per directory, and the README every directory opens with.
import posixpath
from collections import Counter

from core.repo import Repo, ancestors

README = "README.md"


def folder_readme(repo: Repo) -> bool:
    """`folder_readme = true` in the config: every directory carries a README.md."""
    return bool(repo.config.get("folder_readme", False))


def directories(repo: Repo) -> set[str]:
    """Every directory holding a listed file, the root (".") included."""
    dirs = {"."}
    for path in repo.files:
        dirs.update(ancestors(path)[1:])
    return dirs


def counted(repo: Repo, path: str) -> bool:
    """Whether `path` takes a slot in its directory's loose-file budget."""
    name = posixpath.basename(path)
    if name.startswith("."):
        return False
    return not (name == README and (folder_readme(repo) or "pages" in repo.config))


def loose_files(repo: Repo) -> dict[str, int]:
    counts = Counter(posixpath.dirname(p) or "." for p in repo.files if counted(repo, p))
    limit = repo.limits["loose_files"]
    return {
        d: n for d, n in counts.items() if n > limit and not repo.exempt("loose-files", d)
    }


def subdirs(repo: Repo) -> dict[str, int]:
    """Directories with more visible subdirectories than `subdirs`; off when the limit is unset."""
    limit = repo.limits.get("subdirs")
    if not limit:
        return {}
    children = Counter(
        posixpath.dirname(d) or "."
        for d in directories(repo) - {"."}
        if not posixpath.basename(d).startswith(".")
    )
    return {
        d: n
        for d, n in children.items()
        if n > limit and not hidden(d) and not repo.exempt("subdirs", d)
    }


def hidden(directory: str) -> bool:
    return any(part.startswith(".") for part in directory.split("/") if part != ".")


def title_line(lines: list[str]) -> int | None:
    """Index of the first non-blank line that is not inside a leading HTML block (a
    centered logo, badges), or None when the text holds nothing else."""
    start = next((i for i, line in enumerate(lines) if line), None)
    while start is not None and lines[start].startswith("<"):
        end = next((i for i in range(start, len(lines)) if not lines[i]), len(lines))
        start = next((i for i in range(end, len(lines)) if lines[i]), None)
    return start


def purpose(text: str) -> str | None:
    """The sentence a README states its directory's purpose in: the first paragraph after
    the `# Title` it opens with, its wrapped lines joined; None if a heading comes first.
    HTML blocks before the title are skipped."""
    lines = [line.strip() for line in text.splitlines()]
    start = title_line(lines)
    if start is None or not lines[start].startswith("# "):
        return None
    rest = lines[start + 1 :]
    first = next((i for i, line in enumerate(rest) if line), None)
    if first is None or rest[first].startswith("#"):
        return None
    paragraph = []
    for line in rest[first:]:
        if not line or line.startswith("#"):
            break
        paragraph.append(line)
    return " ".join(paragraph)


def readmes(repo: Repo) -> dict[str, str | None]:
    """Directory -> purpose line from its README.md, None when missing or malformed."""
    if not folder_readme(repo):
        return {}
    listed = set(repo.files)
    found = {}
    for d in sorted(directories(repo)):
        if hidden(d) or repo.exempt("folder-readme", d):
            continue
        path = README if d == "." else f"{d}/{README}"
        found[d] = purpose(repo.text(path)) if path in listed else None
    return found


def missing_readmes(found: dict[str, str | None]) -> dict[str, int]:
    return {d: 1 for d, line in found.items() if line is None}
