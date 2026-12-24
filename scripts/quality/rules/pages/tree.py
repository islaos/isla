# The module tree: which folders have a page, and what each page lists.
import posixpath
from collections import Counter
from dataclasses import dataclass, field

from core.repo import Repo, ancestors
from rules.layout import README, hidden

ROOT = "."


@dataclass
class Children:
    """What sits directly under a module, as paths from the root."""

    modules: list[str] = field(default_factory=list)
    unpaged: list[str] = field(default_factory=list)
    folders: list[str] = field(default_factory=list)
    files: list[str] = field(default_factory=list)


class Tree:
    def __init__(self, repo: Repo):
        self.repo = repo
        self.config = repo.config["pages"]
        self.listed = set(repo.files)
        self.sizes = Counter(d for path in repo.files for d in ancestors(path)[1:])
        self.subfolders: dict[str, list[str]] = {}
        for directory in sorted(self.sizes):
            self.subfolders.setdefault(posixpath.dirname(directory) or ROOT, []).append(directory)

    def page(self, directory: str) -> str | None:
        """The page of `directory`: the index at the root, a README.md elsewhere."""
        path = self.repo.config["index"] if directory == ROOT else f"{directory}/{README}"
        return path if path in self.listed else None

    def pages(self) -> dict[str, str]:
        """Folder -> page, for every module."""
        found = {d: self.page(d) for d in [ROOT, *sorted(self.sizes)]}
        return {d: path for d, path in found.items() if path}

    def sources(self, directory: str) -> list[str]:
        return [p for p in sorted(self.repo.sources) if (posixpath.dirname(p) or ROOT) == directory]

    def files_below(self, directory: str) -> list[str]:
        return [p for p in self.repo.files if p.startswith(f"{directory}/")]

    def is_container(self, directory: str) -> bool:
        return posixpath.basename(directory) in self.config.get("containers", []) and not self.page(directory)

    def children(self, directory: str) -> Children:
        found = Children(files=self.sources(directory))
        for child in self.subfolders.get(directory, []):
            if hidden(child):
                continue
            if self.is_container(child):
                self.show_through(child, found)
            elif self.page(child):
                found.modules.append(child)
            elif self.sizes[child] >= self.config["min_files"]:
                found.unpaged.append(child)
            else:
                found.folders.append(child)
        return found

    def show_through(self, container: str, found: Children) -> None:
        """Lists a container's children as if they were its parent's."""
        inside = self.children(container)
        found.modules += inside.modules
        found.unpaged += inside.unpaged
        found.folders += inside.folders
        found.files += inside.files
