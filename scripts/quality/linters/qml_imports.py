# qmllint's import environment: Nix-provided QML dirs plus generated module dirs.
import os
import re
import shutil
from pathlib import Path

from core.repo import Repo

SINGLETON = re.compile(r"^\s*pragma\s+Singleton\b", re.M)


def import_paths() -> list[str]:
    """QML import dirs the Nix package passes in QUALITY_QML_IMPORT_PATHS."""
    return [p for p in os.environ.get("QUALITY_QML_IMPORT_PATHS", "").split(":") if p]


def mirror(repo: Repo, files: list[str], tmp: Path) -> dict[str, str]:
    """Copies each `qml_modules` dir to <tmp>/<prefix> with a qmldir per directory,
    so `import <prefix>.<dir>` and singletons resolve as the runtime resolves them
    (Quickshell's `qs`, say). Returns the path qmllint lints for each repo file."""
    where = {p: str(repo.root / p) for p in files}
    for prefix, src in repo.config.get("qml_modules", {}).items():
        dest = tmp.joinpath(*prefix.split("."))
        shutil.copytree(repo.root / src, dest, symlinks=True)
        for folder, _, names in os.walk(dest):
            types = sorted(n for n in names if n.endswith(".qml") and n[0].isupper())
            write_qmldir(Path(folder), dest, prefix, types)
        base = src.rstrip("/") + "/"
        for path in files:
            if path.startswith(base):
                where[path] = str(dest / path[len(base) :])
    return where


def write_qmldir(folder: Path, dest: Path, prefix: str, types: list[str]) -> None:
    qmldir = folder / "qmldir"
    if qmldir.exists():
        return
    rel = folder.relative_to(dest).parts
    lines = ["module " + ".".join([prefix, *rel])]
    for name in types:
        text = (folder / name).read_text(encoding="utf-8", errors="replace")
        kind = "singleton " if SINGLETON.search(text) else ""
        lines.append(f"{kind}{name.removesuffix('.qml')} 1.0 {name}")
    qmldir.write_text("\n".join(lines) + "\n", encoding="utf-8")
