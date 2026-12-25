# Size metrics: code lines per file (tokei); per function lines, complexity, parameters and nesting (lizard).
import json
import subprocess
from typing import NamedTuple

import lizard

from core.repo import Repo
from rules.qml_blocks import qml_blocks
from rules.shell_blocks import shell_blocks

LIZARD_LANGUAGES = {"python", "lua", "js", "jsx", "ts", "go", "rust", "cpp", "glsl"}
ANALYZER = lizard.FileAnalyzer(lizard.get_extensions(["nd"]))

# Rule name -> (limit name in the config, Func field it measures).
FUNCTION_RULES = {
    "function-size": ("function_lines", "nloc"),
    "complexity": ("complexity", "ccn"),
    "params": ("max_params", "params"),
    "nesting": ("max_nesting", "depth"),
}


class Func(NamedTuple):
    name: str
    nloc: int
    ccn: int
    params: int
    depth: int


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


def lizard_funcs(filename: str, code: str):
    for func in ANALYZER.analyze_source_code(filename, code).function_list:
        depth = getattr(func, "max_nesting_depth", 0)
        yield Func(func.name, func.nloc, func.cyclomatic_complexity, func.parameter_count, depth)


def parsed_as(path: str, lang: str) -> str:
    """The file name lizard picks its reader by: it knows GLSL only as C."""
    return "shader.c" if lang == "glsl" else path


def qml_functions(text: str):
    """Each QML function or handler, measured as JavaScript."""
    for name, params, body in qml_blocks(text):
        for func in lizard_funcs("block.js", f"function {name}({params}) {body}\n"):
            if func.name == name:
                yield func


def component(func: Func) -> Func:
    """A React component takes one props object, however many fields it destructures."""
    return func._replace(params=min(func.params, 1)) if func.name[:1].isupper() else func


def file_functions(repo: Repo, path: str, lang: str):
    if lang == "qml":
        yield from qml_functions(repo.text(path))
    elif lang == "shell":
        for name, _, nloc, ccn in shell_blocks(repo.text(path)):
            yield Func(name, nloc, ccn, 0, 0)
    elif lang in LIZARD_LANGUAGES:
        for func in lizard_funcs(parsed_as(path, lang), repo.text(path)):
            yield component(func) if lang == "jsx" else func


def functions(repo: Repo) -> dict[str, dict[str, int]]:
    """Over-limit functions per rule, keyed `path:name`, worst value per name."""
    found: dict[str, dict[str, int]] = {rule: {} for rule in FUNCTION_RULES}
    limits = {rule: repo.limits.get(limit) for rule, (limit, _) in FUNCTION_RULES.items()}
    for path, lang in sorted(repo.sources.items()):
        for func in file_functions(repo, path, lang):
            for rule, (_, field) in FUNCTION_RULES.items():
                value = getattr(func, field)
                if limits[rule] and value > limits[rule] and not repo.exempt(rule, path):
                    key = f"{path}:{func.name}"
                    found[rule][key] = max(found[rule].get(key, 0), value)
    return found


def oversized_files(repo: Repo) -> dict[str, int]:
    limit = repo.limits["code_lines"]
    return {p: n for p, n in code_lines(repo).items() if n > limit}
