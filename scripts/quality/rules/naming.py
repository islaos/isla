# Naming and header rules: each language's file name convention, and the one-line header every source opens with.
import posixpath
import re

from core.repo import Repo, ancestors

KEBAB = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")
PASCAL = re.compile(r"[A-Z][A-Za-z0-9]*")
SNAKE = re.compile(r"[a-z0-9]+(?:_[a-z0-9]+)*")

UPPER_DOCS = {
    "README.md",
    "AGENTS.md",
    "CLAUDE.md",
    "DESIGN.md",
    "PROTOCOL.md",
    "INDEX.md",
    "LICENSE",
    "SECURITY.md",
    "CHANGELOG.md",
}
QML_SPECIAL = {"shell.qml", "qmldir"}

# Languages whose file stem follows its own convention; everything else is kebab-case.
# Python modules must be importable, so snake_case (`__init__.py` included).
# A JSX file is a component (PascalCase) or a plain module (kebab-case).
STEM_RULES = {
    "qml": (PASCAL,),
    "jsx": (PASCAL, KEBAB),
    "rust": (SNAKE,),
    "go": (SNAKE,),
    "python": (SNAKE,),
}

COMMENT_MARKERS = {
    "nix": ("#",),
    "shell": ("#",),
    "python": ("#",),
    "lua": ("--",),
    "js": ("//", "/*"),
    "jsx": ("//", "/*"),
    "ts": ("//", "/*"),
    "go": ("//", "/*"),
    "css": ("/*",),
    "qml": ("//", "/*"),
    "rust": ("//", "/*"),
    "cpp": ("//", "/*"),
    "glsl": ("//", "/*"),
}
PREAMBLE = re.compile(r"#!|pragma\s|//@ ?pragma\s|//go:build|// \+build|.*SPDX-License-Identifier|#\s*-\*-")


def bare(name: str) -> str:
    """`name` without the one leading `.` (hidden) or `_` (skipped by a loader, such as
    import-tree or a private Python module) that marks it."""
    return name[1:] if name[:1] in "._" else name


def file_name_ok(name: str, lang: str | None) -> bool:
    if name in UPPER_DOCS or name in QML_SPECIAL:
        return True
    parts = bare(name).split(".")
    rule = STEM_RULES.get(lang or "")
    if rule is None:
        return all(KEBAB.fullmatch(part) for part in parts)
    stem = parts[0].strip("_") if lang == "python" else parts[0]
    return any(r.fullmatch(stem) for r in rule)


def naming(repo: Repo) -> dict[str, int]:
    bad = {}
    dirs = set()
    for path in repo.files:
        dirs.update(ancestors(path)[1:])
        lang = repo.sources.get(path)
        if lang is None and not path.endswith(".md"):
            continue
        if not file_name_ok(posixpath.basename(path), lang):
            bad[path] = 1
    for directory in dirs:
        if not KEBAB.fullmatch(bare(posixpath.basename(directory))):
            bad[directory] = 1
    return {p: v for p, v in bad.items() if not repo.exempt("naming", p)}


def comment_body(line: str, lang: str) -> str | None:
    """The text of `line` if it is a comment in `lang`, else None."""
    marker = next((m for m in COMMENT_MARKERS[lang] if line.startswith(m)), None)
    if marker is None:
        return None
    return line[len(marker) :].removesuffix("*/").lstrip("!*/#- ").strip()


def header_line(text: str, lang: str) -> str | None:
    """The one-line description a file opens with, or None if it has none."""
    lines = [line.strip() for line in text.splitlines()]
    i = 0
    while i < len(lines) and PREAMBLE.match(lines[i]):
        i += 1
        while i < len(lines) and not lines[i]:
            i += 1
    if i == len(lines):
        return None
    body = comment_body(lines[i], lang)
    if body == "" and lines[i].startswith("/*") and i + 1 < len(lines):
        # A doc block whose opener stands alone (`/**`): its first text line.
        body = lines[i + 1].lstrip("*/ ").strip()
    return body or None


def headers(repo: Repo) -> dict[str, str | None]:
    return {p: header_line(repo.text(p), lang) for p, lang in repo.checked("header").items()}


def missing_headers(found: dict[str, str | None]) -> dict[str, int]:
    return {p: 1 for p, desc in found.items() if desc is None}
