# Checks the module pages: listings up to date, pages short, links that resolve.
import posixpath
import re

from core.repo import Repo
from rules.layout import purpose
from rules.pages.render import END, START, filled, listing
from rules.pages.tree import Tree

LINK = re.compile(r"\]\(([^)\s]+)\)")
EXTERNAL = re.compile(r"[a-z]+:|#")


def marked(repo: Repo, page: str) -> bool:
    text = repo.text(page)
    return START in text and END in text


def broken_links(repo: Repo, page: str) -> list[str]:
    folder = posixpath.dirname(page)
    targets = [t.split("#")[0] for t in LINK.findall(repo.text(page)) if not EXTERNAL.match(t)]
    return [t for t in targets if not (repo.root / folder / t).exists()]


def stale(tree: Tree, directory: str, page: str, write: bool) -> bool:
    """Whether the listing of `page` is out of date; with `write`, updates it instead."""
    text = tree.repo.text(page)
    wanted = filled(text, listing(tree, directory))
    if wanted == text:
        return False
    if write:
        (tree.repo.root / page).write_text(wanted, encoding="utf-8")
        print(f"wrote {page}")
    return not write


def check(repo: Repo, write: bool) -> list[str]:
    """The failures of every page; only those with marks carry a listing."""
    tree = Tree(repo)
    limit = tree.config["max_lines"]
    failures = []
    for directory, page in tree.pages().items():
        if not purpose(repo.text(page)):
            failures.append(f"pages: {page} needs a `# Title` and then a sentence saying what it holds")
        if not marked(repo, page):
            continue
        if stale(tree, directory, page, write):
            failures.append(f"pages: {page} is stale; run `nix run .#quality -- --write-index`")
        length = len(repo.text(page).splitlines())
        if length > limit:
            failures.append(f"pages: {page} has {length} lines, limit {limit}; split the module")
        failures += [f"pages: {page} links to {t}, which does not exist" for t in broken_links(repo, page)]
    return failures
