# Repository model for the quality checker: config, file list, languages, exemptions.
import fnmatch
import posixpath
import subprocess
import tomllib
from dataclasses import dataclass
from pathlib import Path

CONFIG_NAME = ".quality.toml"

EXTENSIONS = {
    ".nix": "nix",
    ".sh": "shell",
    ".bash": "shell",
    ".py": "python",
    ".lua": "lua",
    ".js": "js",
    ".mjs": "js",
    ".cjs": "js",
    ".css": "css",
    ".qml": "qml",
    ".rs": "rust",
    ".ts": "ts",
    ".tsx": "ts",
    ".mts": "ts",
    ".cts": "ts",
    ".go": "go",
}

# Vendored or generated trees: never checked, even when tracked.
VENDORED_DIRS = {"node_modules", "dist", "vendor", "target"}

SHEBANGS = {"sh": "shell", "bash": "shell", "python": "python", "python3": "python"}

DEFAULT_LIMITS = {
    "code_lines": 250,
    "function_lines": 60,
    "complexity": 15,
    "loose_files": 10,
}


class ConfigError(Exception):
    """The repo config is missing or malformed."""


@dataclass
class Exemption:
    pattern: str
    rules: list[str]
    reason: str

    def covers(self, rule: str, path: str) -> bool:
        if "*" not in self.rules and rule not in self.rules:
            return False
        return any(fnmatch.fnmatchcase(p, self.pattern) for p in ancestors(path))


@dataclass
class Repo:
    root: Path
    config: dict
    files: list[str]
    sources: dict[str, str]
    limits: dict[str, int]
    exemptions: list[Exemption]

    def exempt(self, rule: str, path: str) -> bool:
        return any(e.covers(rule, path) for e in self.exemptions)

    def text(self, path: str) -> str:
        return (self.root / path).read_text(encoding="utf-8", errors="replace")

    def path_of(self, name: str) -> Path:
        return self.root / self.config.get(name, DEFAULT_PATHS[name])

    def checked(self, rule: str) -> dict[str, str]:
        """Source files (path -> language) that `rule` applies to."""
        return {p: lang for p, lang in self.sources.items() if not self.exempt(rule, p)}


DEFAULT_PATHS = {"baseline": "quality-baseline.json", "index": "INDEX.md"}


def ancestors(path: str) -> list[str]:
    """`a/b/c.nix` -> [`a/b/c.nix`, `a/b`, `a`]."""
    out = [path]
    while (path := posixpath.dirname(path)) != "":
        out.append(path)
    return out


def git(root: Path, *args: str) -> str:
    done = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, check=True)
    return done.stdout


def find_root() -> Path:
    return Path(git(Path.cwd(), "rev-parse", "--show-toplevel").strip())


def list_files(root: Path) -> list[str]:
    """Tracked plus untracked-but-not-ignored regular files on disk, vendored trees left out."""
    listed = git(root, "ls-files", "-z", "--cached", "--others", "--exclude-standard")
    paths = sorted({p for p in listed.split("\0") if p})
    return [
        p
        for p in paths
        if (root / p).is_file()
        and not (root / p).is_symlink()
        and VENDORED_DIRS.isdisjoint(p.split("/")[:-1])
    ]


def shebang_language(root: Path, path: str) -> str | None:
    with open(root / path, "rb") as handle:
        first = handle.readline(200).decode("utf-8", errors="replace")
    if not first.startswith("#!"):
        return None
    words = first[2:].split()
    if words and posixpath.basename(words[0]) == "env":
        words = [w for w in words[1:] if not w.startswith("-")]
    return SHEBANGS.get(posixpath.basename(words[0])) if words else None


def language(root: Path, path: str) -> str | None:
    suffix = posixpath.splitext(path)[1]
    if suffix:
        return EXTENSIONS.get(suffix)
    return shebang_language(root, path)


def parse_exemptions(entries: list[dict]) -> list[Exemption]:
    out = []
    for entry in entries:
        reason = str(entry.get("reason", "")).strip()
        if "path" not in entry or not reason:
            raise ConfigError(f"exemption needs `path` and a one-line `reason`: {entry}")
        out.append(Exemption(entry["path"], list(entry.get("rules", ["*"])), reason))
    return out


def load(root: Path | None = None) -> Repo:
    root = root or find_root()
    config_path = root / CONFIG_NAME
    if not config_path.is_file():
        raise ConfigError(f"missing {CONFIG_NAME} at {root}")
    config = tomllib.loads(config_path.read_text(encoding="utf-8"))
    files = list_files(root)
    wanted = set(config.get("languages", []))
    sources = {}
    for path in files:
        lang = language(root, path)
        if lang in wanted:
            sources[path] = lang
    limits = DEFAULT_LIMITS | config.get("limits", {})
    exemptions = parse_exemptions(config.get("exempt", []))
    return Repo(root, config, files, sources, limits, exemptions)
