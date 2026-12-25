# Pattern rules: each `[[pattern]]` in the config is a regex counted per file and ratcheted under its own name.
import fnmatch
import re
from dataclasses import dataclass

from core.repo import ConfigError, Repo
from rules.comments import split_comments

SCOPES = ("all", "code", "comments")


@dataclass
class Pattern:
    name: str
    regex: re.Pattern
    paths: list[str]
    scope: str
    reason: str


def parse(repo: Repo, reserved: set[str] = frozenset()) -> list[Pattern]:
    out = []
    for entry in repo.config.get("pattern", []):
        name = entry.get("name")
        scope = entry.get("scope", "all")
        reason = str(entry.get("reason", "")).strip()
        paths = entry.get("paths", ["*"])
        if not name or not entry.get("regex") or not reason or scope not in SCOPES:
            raise ConfigError(
                f"pattern needs `name`, `regex`, a one-line `reason` and a scope in {SCOPES}: {entry}"
            )
        if not isinstance(paths, list) or not all(isinstance(p, str) for p in paths):
            raise ConfigError(f"pattern `{name}`: `paths` must be a list of globs, got {paths!r}")
        if name in reserved or any(p.name == name for p in out):
            raise ConfigError(f"pattern `{name}`: the name is already taken by another rule")
        flags = re.IGNORECASE if entry.get("ignore_case") else 0
        try:
            regex = re.compile(entry["regex"], flags)
        except re.error as err:
            raise ConfigError(f"pattern `{name}`: invalid regex: {err}") from None
        out.append(Pattern(name, regex, paths, scope, reason))
    return out


def hits(repo: Repo, pattern: Pattern, path: str) -> int:
    if not repo.is_text(path):
        return 0
    text = repo.text(path)
    if pattern.scope == "all":
        return sum(1 for line in text.splitlines() if pattern.regex.search(line))
    part = 0 if pattern.scope == "code" else 1
    return sum(1 for pair in split_comments(text, repo.sources.get(path)) if pattern.regex.search(pair[part]))


def run(repo: Repo, reserved: set[str] = frozenset()) -> dict[str, dict[str, int]]:
    results = {}
    for pattern in parse(repo, reserved):
        counts = {}
        for path in repo.files:
            if not any(fnmatch.fnmatchcase(path, g) for g in pattern.paths):
                continue
            if repo.exempt(pattern.name, path):
                continue
            if n := hits(repo, pattern, path):
                counts[path] = n
        results[pattern.name] = counts
    return results


def help_lines(repo: Repo) -> dict[str, str]:
    return {p.name: p.reason for p in parse(repo)}
