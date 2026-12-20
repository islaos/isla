# Shell functions: lizard has no shell parser, so `name() {` ... `}` blocks are cut by indentation and measured here.
import re

FUNCTION = re.compile(r"^(\s*)(?:function\s+)?([A-Za-z_][\w:.-]*)\s*(?:\(\s*\))?\s*\{(.*)$")
HEREDOC = re.compile(r"<<-?\s*(['\"]?)(\w+)\1")
BRANCH = re.compile(r"(?<![\w-])(?:if|elif|while|until|for)(?![\w-])|&&|\|\||;;")


def is_function_start(line: str) -> bool:
    match = FUNCTION.match(line)
    if not match:
        return False
    # `name {` without `()` needs the `function` keyword; a bare `if x; then {` is not one.
    return "()" in line.replace(" ", "") or line.lstrip().startswith("function ")


def code_only(lines: list[str]) -> list[str]:
    """Lines without blanks, comments and heredoc bodies (their text is data, not code)."""
    out, end = [], None
    for line in lines:
        if end is not None:
            end = None if line.strip() == end else end
            continue
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        out.append(line)
        if heredoc := HEREDOC.search(line):
            end = heredoc.group(2)
    return out


def shell_blocks(text: str):
    """(name, params, nloc, branches) for each shell function, closed by `}` at its indent."""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        match = FUNCTION.match(lines[i])
        if not (match and is_function_start(lines[i])):
            i += 1
            continue
        indent, name, rest = match.groups()
        end = i if rest.rstrip().endswith("}") else None
        j = i + 1
        while end is None and j < len(lines):
            end = j if lines[j].rstrip() == f"{indent}}}" else None
            j += 1
        if end is None:
            i += 1
            continue
        body = code_only(lines[i : end + 1])
        branches = sum(len(BRANCH.findall(line.split(" #")[0])) for line in body)
        yield name, "", len(body), branches + 1
        i = end + 1
