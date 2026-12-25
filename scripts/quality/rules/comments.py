# Splits source text into code and comments, for the rules that read only one of them.
from rules.naming import COMMENT_MARKERS

# Block comment delimiters per language; the line markers come from COMMENT_MARKERS.
BLOCK_COMMENTS = {
    "nix": ("/*", "*/"),
    "js": ("/*", "*/"),
    "jsx": ("/*", "*/"),
    "ts": ("/*", "*/"),
    "go": ("/*", "*/"),
    "css": ("/*", "*/"),
    "qml": ("/*", "*/"),
    "rust": ("/*", "*/"),
    "lua": ("--[[", "]]"),
    "cpp": ("/*", "*/"),
    "glsl": ("/*", "*/"),
}


def next_marker(line: str, start: int, markers: tuple[str, ...]) -> tuple[int, str] | None:
    """The first marker at or after `start` that opens the line or follows whitespace,
    so `#` inside `github:owner/repo#attr` or `//` inside a URL is not a comment."""
    for pos in range(start, len(line)):
        if pos and not line[pos - 1].isspace():
            continue
        for marker in markers:
            if line.startswith(marker, pos):
                return pos, marker
    return None


def segments(line: str, in_block: bool, block: tuple[str, str] | None, markers: tuple[str, ...]):
    """The line cut into (is comment, text, whether a block comment is still open after it)."""
    pos = 0
    while pos < len(line):
        if in_block:
            end = line.find(block[1], pos)
            stop = len(line) if end < 0 else end + len(block[1])
            in_block = end < 0
            yield True, line[pos:stop], in_block
            pos = stop
            continue
        start, marker = next_marker(line, pos, markers) or (len(line), "")
        yield False, line[pos:start], False
        in_block = bool(block) and marker == block[0]
        stop = start + len(marker) if in_block else len(line)
        yield True, line[start:stop], in_block
        pos = stop


def joined(parts: list[tuple[bool, str, bool]], comments: bool) -> str:
    return "".join(text for is_comment, text, _ in parts if is_comment == comments)


def syntax(lang: str) -> tuple[tuple[str, str] | None, tuple[str, ...]]:
    """The block delimiters of a language, and every marker that opens a comment in it."""
    block = BLOCK_COMMENTS.get(lang)
    opening = block[:1] if block else ()
    return block, opening + tuple(m for m in COMMENT_MARKERS.get(lang, ()) if m not in opening)


def split_comments(text: str, lang: str | None) -> list[tuple[str, str]]:
    """Each line as (code, comment), following block comments across lines.

    A heuristic, not a parser: a marker inside a string literal that follows
    whitespace (`"a # b"`) is taken for a comment."""
    block, markers = syntax(lang or "")
    out, in_block = [], False
    for line in text.splitlines():
        parts = list(segments(line, in_block, block, markers))
        in_block = parts[-1][2] if parts else in_block
        out.append((joined(parts, False), joined(parts, True)))
    return out
