# Shared helpers of the linter adapters: running a tool, reading its JSON and mapping its paths.
import json
import os
import subprocess
from pathlib import Path

from core.repo import Repo


class LinterError(Exception):
    """A linter could not run or produced output the checker cannot read."""


def run_tool(repo: Repo, argv: list[str], cwd: Path | None = None, stream: str = "stdout") -> str:
    try:
        done = subprocess.run(argv, cwd=cwd or repo.root, capture_output=True, text=True)
    except FileNotFoundError as err:
        raise LinterError(f"{argv[0]} is not on PATH") from err
    if done.returncode != 0 and not done.stdout.strip():
        raise LinterError(f"{' '.join(argv[:3])} failed:\n{done.stderr.strip()}")
    return getattr(done, stream)


def json_stream(text: str):
    """Parse concatenated or line-separated JSON documents."""
    decoder = json.JSONDecoder()
    i = 0
    while (i := skip_space(text, i)) < len(text):
        value, i = decoder.raw_decode(text, i)
        yield value


def skip_space(text: str, i: int) -> int:
    while i < len(text) and text[i].isspace():
        i += 1
    return i


def relative(repo: Repo, name: str, base: Path | None = None) -> str:
    path = Path(name) if Path(name).is_absolute() else (base or repo.root) / name
    return os.path.relpath(path.resolve(), repo.root.resolve())


def args(repo: Repo, linter: str) -> list[str]:
    return list(repo.config.get("linter_args", {}).get(linter, []))


def files_for(repo: Repo, linter: str, lang: str) -> list[str]:
    return sorted(p for p, kind in repo.checked(linter).items() if kind == lang)


def crates(repo: Repo) -> list[str]:
    return list(repo.config.get("rust_crates", []))
