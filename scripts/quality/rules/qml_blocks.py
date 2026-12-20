# The JavaScript inside QML: `function` bodies and signal handler blocks, cut out of the source text.
import re

# QML has no lizard parser. Its JavaScript lives in `function name(...) {` bodies
# and in signal handler blocks (`onFoo: {`, `onFoo: (x) => {`, `onFoo: function(x) {`).
# Group 1/2: a function's name and parameters; 3: a handler's name; 4/5: its arrow
# or function parameters.
QML_BLOCK = re.compile(
    r"\bfunction\s+(\w+)\s*\(([^)]*)\)\s*(?::\s*[\w.<>]+\s*)?\{"
    r"|\b(on[A-Z]\w*)\s*:\s*(?:function\s*\(([^)]*)\)\s*|\(([^)]*)\)\s*=>\s*|(\w+)\s*=>\s*)?\{"
)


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


def block_parts(match: re.Match) -> tuple[str, str]:
    """(name, parameter list) of a matched function or handler."""
    if match.group(1):
        return match.group(1), match.group(2)
    return match.group(3), match.group(4) or match.group(5) or match.group(6) or ""


def qml_blocks(text: str):
    """(name, params, body) for each function and handler block; body runs from `{` to `}`."""
    masked = mask(text)
    for match in QML_BLOCK.finditer(masked):
        open_brace = match.end() - 1
        close = match_brace(masked, open_brace)
        if close is not None:
            name, params = block_parts(match)
            yield name, params, text[open_brace : close + 1]
