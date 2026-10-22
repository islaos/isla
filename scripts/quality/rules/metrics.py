# Size metrics: code lines per file (tokei), function length and complexity (lizard).
import json
import re
import subprocess

import lizard

from core.repo import Repo

LIZARD_LANGUAGES = {"python", "lua", "js", "ts", "go", "rust"}

# QML has no lizard parser. Its JavaScript lives in `function name(...) {` bodies
# and in signal handler blocks (`onFoo: {`, `onFoo: (x) => {`, `onFoo: function(x) {`).
QML_BLOCK = re.compile(
    r"\bfunction\s+(\w+)\s*\([^)]*\)\s*(?::\s*[\w.<>]+\s*)?\{"
    r"|\b(on[A-Z]\w*)\s*:\s*(?:function\s*\([^)]*\)\s*|\([^)]*\)\s*=>\s*|\w+\s*=>\s*)?\{"
)


def code_lines(repo: Repo) -> dict[str, int]:
    """Code lines per source file, comments and blanks excluded."""
    paths = sorted(repo.checked("file-size"))
    if not paths:
        return {}
    done = subprocess.run(
        ["tokei", "--output", "json", "--hidden", "--no-ignore", *paths],
        cwd=repo.root,
        capture_output=True,
        text=True,
        check=True,
    )
    sizes = {}
    for name, stats in json.loads(done.stdout).items():
        if name == "Total":
            continue
        for report in stats.get("reports", []):
            sizes[report["name"].removeprefix("./")] = report["stats"]["code"]
    return sizes


def skip_string(text: str, start: int) -> int:
    quote = text[start]
    i = start + 1
    while i < len(text) and text[i] != quote:
        i += 2 if text[i] == "\\" else 1
    return i + 1


def skip_comment(text: str, start: int) -> int | None:
    """Index after the comment opening at `start`, or None if there is none."""
    if text.startswith("//", start):
        end = text.find("\n", start)
        return len(text) if end < 0 else end
    if text.startswith("/*", start):
        end = text.find("*/", start + 2)
        return len(text) if end < 0 else end + 2
    return None


def blank(text: str) -> str:
    """Spaces for every character except newlines, so offsets and lines survive."""
    return "".join(c if c == "\n" else " " for c in text)


def mask(text: str) -> str:
    """`text` with string and comment contents blanked, so braces and names in them vanish."""
    out = []
    i = 0
    while i < len(text):
        end = skip_comment(text, i)
        if end is None and text[i] in "\"'`":
            end = skip_string(text, i)
        if end is None:
            out.append(text[i])
            i += 1
        else:
            out.append(blank(text[i:end]))
            i = end
    return "".join(out)


def match_brace(masked: str, start: int) -> int | None:
    """Index of the `}` closing the `{` at `start` in masked text."""
    depth = 0
    for i in range(start, len(masked)):
        depth += {"{": 1, "}": -1}.get(masked[i], 0)
        if depth == 0:
            return i
    return None


def qml_blocks(text: str):
    masked = mask(text)
    for match in QML_BLOCK.finditer(masked):
        open_brace = match.end() - 1
        close = match_brace(masked, open_brace)
        if close is not None:
            yield match.group(1) or match.group(2), text[open_brace : close + 1]


def qml_functions(text: str):
    """(name, nloc, ccn) for each QML function or handler, measured as JavaScript."""
    for name, body in qml_blocks(text):
        info = lizard.analyze_file.analyze_source_code("block.js", f"function {name}() {body}\n")
        for func in info.function_list:
            if func.name == name:
                yield name, func.nloc, func.cyclomatic_complexity


def file_functions(repo: Repo, path: str, lang: str):
    if lang == "qml":
        yield from qml_functions(repo.text(path))
    elif lang in LIZARD_LANGUAGES:
        info = lizard.analyze_file(str(repo.root / path))
        for func in info.function_list:
            yield func.name, func.nloc, func.cyclomatic_complexity


def functions(repo: Repo) -> tuple[dict[str, int], dict[str, int]]:
    """Over-limit functions as (size, complexity), keyed `path:name`, worst value per name."""
    size: dict[str, int] = {}
    ccn: dict[str, int] = {}
    max_lines = repo.limits["function_lines"]
    max_ccn = repo.limits["complexity"]
    for path, lang in sorted(repo.sources.items()):
        for name, nloc, complexity in file_functions(repo, path, lang):
            key = f"{path}:{name}"
            if nloc > max_lines and not repo.exempt("function-size", path):
                size[key] = max(size.get(key, 0), nloc)
            if complexity > max_ccn and not repo.exempt("complexity", path):
                ccn[key] = max(ccn.get(key, 0), complexity)
    return size, ccn


def oversized_files(repo: Repo) -> dict[str, int]:
    limit = repo.limits["code_lines"]
    return {p: n for p, n in code_lines(repo).items() if n > limit}
