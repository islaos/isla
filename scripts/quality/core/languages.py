# Languages by file extension or shebang: which files the checker treats as which source language.
import posixpath
from pathlib import Path

EXTENSIONS = {
    ".nix": "nix",
    ".sh": "shell",
    ".bash": "shell",
    ".py": "python",
    ".lua": "lua",
    ".js": "js",
    ".jsx": "jsx",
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
    ".cpp": "cpp",
    ".h": "cpp",
    ".c": "cpp",
    ".frag": "glsl",
}

SHEBANGS = {"sh": "shell", "bash": "shell", "python": "python", "python3": "python"}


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
