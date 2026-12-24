# The module tree: which folders have a page, and what each page lists.
import posixpath
from collections import Counter
from dataclasses import dataclass, field

from core.languages import language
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


def spoken(repo: Repo) -> dict[str, str]:
    """Path -> language of every code file, also those no gate checks."""
    found = {p: language(repo.root, p) for p in repo.files if not repo.exempt("pages", p)}
    return {path: lang for path, lang in found.items() if lang}


class Tree:
    def __init__(self, repo: Repo):
        self.repo = repo
        self.config = repo.config["pages"]
        self.listed = set(repo.files)
        self.languages = spoken(repo)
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

    def unpaged(self) -> list[str]:
        """Folders that need a page and have none; containers are shown through."""
        return [
            d
            for d in sorted(self.sizes)
            if self.needs_page(d) and not hidden(d) and not self.page(d) and not self.is_container(d)
        ]

    def sources(self, directory: str) -> list[str]:
        return [p for p in sorted(self.languages) if (posixpath.dirname(p) or ROOT) == directory]

    def needs_page(self, directory: str) -> bool:
        big = self.sizes[directory] >= self.config["min_files"]
        return big and not self.repo.exempt("pages", directory)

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
            elif self.needs_page(child):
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
