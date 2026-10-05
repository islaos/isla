# Size rules: code lines per file (tokei), lines and complexity per function (lizard).
import json
import os
import subprocess

import lizard

import config
import qml


def file_sizes(root, sources, limit):
    if not sources:
        return {}
    out = subprocess.run(
        ["tokei", "--no-ignore", "--output", "json", *sources],
        cwd=root,
        check=True,
        capture_output=True,
    ).stdout
    sizes = {}
    for lang in json.loads(out).values():
        for report in lang.get("reports", []):
            name = os.path.normpath(report["name"])
            sizes[name] = sizes.get(name, 0) + report["stats"]["code"]
    return {p: n for p, n in sizes.items() if n > limit}


def functions(root, path, cfg):
    """(name, code lines, complexity or None) for each function in the file."""
    kind = cfg.get("functions", {})
    full = os.path.join(root, path)
    if config.ext(path) in kind.get("lizard", []):
        info = lizard.analyze_file(full)
        return [(f.name, f.nloc, f.cyclomatic_complexity) for f in info.function_list]
    if config.ext(path) in kind.get("qml", []):
        with open(full, encoding="utf-8", errors="replace") as f:
            text = f.read()
        return [(name, nloc, js_complexity(name, js)) for name, _, nloc, js in qml.blocks(text)]
    return []


def js_complexity(name, js):
    info = lizard.analyze_file.analyze_source_code("block.js", js)
    for f in info.function_list:
        if f.name == name:
            return f.cyclomatic_complexity
    return None


def function_metrics(root, sources, cfg):
    """function-size and complexity violations, keyed `path:function`.
    Same-named functions in one file share a key and keep the worst value."""
    limits = cfg["limits"]
    size, ccn = {}, {}
    for path in sources:
        for name, nloc, complexity in functions(root, path, cfg):
            key = f"{path}:{name}"
            if nloc > limits["function-lines"]:
                size[key] = max(size.get(key, 0), nloc)
            if complexity is not None and complexity > limits["complexity"]:
                ccn[key] = max(ccn.get(key, 0), complexity)
    return size, ccn
