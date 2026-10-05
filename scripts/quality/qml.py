# Finds the JavaScript in QML: `function` bodies and `onFoo: { ... }` handlers.
import re

NAME = r"[A-Za-z_$][\w$]*"
FUNCTION = re.compile(rf"\bfunction\s+({NAME})\s*\([^)]*\)\s*(?::\s*[\w.<>]+\s*)?\{{")
HANDLER = re.compile(
    r"\b(on[A-Z]\w*)\s*:\s*(?:function\s*\([^)]*\)\s*|\([^)]*\)\s*=>\s*|\w+\s*=>\s*)?\{"
)
# A `/` after one of these starts a regex literal, not a division.
REGEX_BEFORE = set("(,=:[!&|?{};") | {""}
QUOTES = "\"'`"


def mask(text):
    """Blanks comments and the inside of strings and regex literals, keeping
    every newline and quote, so braces and line numbers can be read safely."""
    out, i, n = list(text), 0, len(text)
    while i < n:
        c, nxt = text[i], text[i + 1 : i + 2]
        if c == "/" and nxt in "/*":
            end = text.find("\n", i) if nxt == "/" else text.find("*/", i + 2) + 2
            end = n if end <= 1 or end == -1 else end
            blank(out, i, end)
            i = end
        elif c in QUOTES:
            i = skip_literal(text, out, i, c)
        elif c == "/" and prev_token(text, i) in REGEX_BEFORE:
            i = skip_literal(text, out, i, "/")
        else:
            i += 1
    return "".join(out)


def blank(out, start, end):
    for k in range(start, end):
        if out[k] != "\n":
            out[k] = " "


def skip_literal(text, out, start, quote):
    """Blanks a literal's body; plain strings and regexes end at a newline."""
    i, n, in_class = start + 1, len(text), False
    while i < n:
        c = text[i]
        if c == "\\":
            i += 2
            continue
        if c == "\n" and quote != "`":
            return start + 1 if quote == "/" else i
        if quote == "/" and c in "[]":
            in_class = c == "["
        elif c == quote and not in_class:
            blank(out, start + 1, i)
            return i + 1
        i += 1
    blank(out, start + 1, n)
    return n


def prev_token(text, i):
    j = i - 1
    while j >= 0 and text[j] in " \t":
        j -= 1
    if j < 0 or text[j] == "\n":
        return ""
    if text[max(0, j - 5) : j + 1] == "return":
        return "("
    return text[j]


def closing(masked, open_at):
    depth = 0
    for k in range(open_at, len(masked)):
        if masked[k] == "{":
            depth += 1
        elif masked[k] == "}":
            depth -= 1
            if depth == 0:
                return k
    return len(masked) - 1


def blocks(text):
    """(name, start line, code lines, JS source) for each function and handler."""
    masked = mask(text)
    found = []
    for pattern in (FUNCTION, HANDLER):
        for m in pattern.finditer(masked):
            brace = m.end() - 1
            end = closing(masked, brace)
            start_line = masked.count("\n", 0, m.start()) + 1
            body = masked[brace : end + 1]
            lines = masked[masked.rfind("\n", 0, m.start()) + 1 : end + 1].split("\n")
            nloc = sum(1 for line in lines if line.strip())
            found.append((m.group(1), start_line, nloc, f"function {m.group(1)}() {body}"))
    return found
