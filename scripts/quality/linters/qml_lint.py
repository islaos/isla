# The qmllint adapter: lints the QML in one process per CPU and counts the findings per file.
import json
import os
import re
import tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from core.repo import Repo
from linters import qml_imports
from linters.tools import LinterError, args, files_for, relative, run_tool

# Each process loads every import again: more of them cost memory for little time.
MAX_JOBS = 4


def qmllint(repo: Repo) -> Counter:
    files = files_for(repo, "qmllint", "qml")
    if not files:
        return Counter()
    filters = qmllint_filters(repo)
    with tempfile.TemporaryDirectory() as tmp:
        where = qml_imports.mirror(repo, files, Path(tmp))
        paths = [a for p in [tmp, *qml_imports.import_paths()] for a in ("-I", p)]
        entries = qmllint_entries(repo, [*paths, *args(repo, "qmllint")], list(where.values()), Path(tmp))
    back = {os.path.normpath(v): k for k, v in where.items()}
    counts: Counter = Counter()
    for entry in entries:
        name = os.path.normpath(os.path.join(tmp, entry["filename"]))
        source = back.get(name) or relative(repo, entry["filename"])
        counts[source] += sum(counts_as_finding(w, filters) for w in entry.get("warnings", []))
    return +counts  # without the clean files


def counts_as_finding(warning: dict, filters: list[re.Pattern]) -> bool:
    return warning.get("type") != "info" and not any(f.search(warning.get("message", "")) for f in filters)


def qmllint_entries(repo: Repo, options: list[str], files: list[str], cwd: Path) -> list[dict]:
    """What qmllint says of each file: it uses one CPU, so each CPU gets a share of the files."""
    jobs = min(os.cpu_count() or 1, MAX_JOBS, len(files))
    argvs = [["qmllint", "--json", "-", *options, *files[i::jobs]] for i in range(jobs)]
    with ThreadPoolExecutor(jobs) as pool:
        outs = list(pool.map(lambda argv: run_tool(repo, argv, cwd=cwd), argvs))
    return [entry for out in outs for entry in json.loads(out).get("files", [])]


def qmllint_filters(repo: Repo) -> list[re.Pattern]:
    """`[[qmllint_filter]]` patterns dropping tool noise, each with a reason."""
    out = []
    for entry in repo.config.get("qmllint_filter", []):
        if "pattern" not in entry or not str(entry.get("reason", "")).strip():
            raise LinterError(f"qmllint_filter needs `pattern` and a one-line `reason`: {entry}")
        out.append(re.compile(entry["pattern"]))
    return out
