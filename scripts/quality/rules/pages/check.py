# Checks the module pages: listings up to date, pages short, links that resolve.
import posixpath
import re

from core.repo import Repo
from rules.layout import purpose
from rules.pages.render import filled, listing
from rules.pages.tree import Tree

LINK = re.compile(r"\]\(([^)\s]+)\)")
EXTERNAL = re.compile(r"[a-z]+:|#")


def broken_links(repo: Repo, page: str) -> list[str]:
    folder = posixpath.dirname(page)
    targets = [t.split("#")[0] for t in LINK.findall(repo.text(page)) if not EXTERNAL.match(t)]
    return [t for t in targets if not (repo.root / folder / t).exists()]


def listing_failures(tree: Tree, directory: str, page: str, write: bool) -> list[str]:
    """Whether the listing of `page` is missing or out of date; with `write`, updates it."""
    text = tree.repo.text(page)
    wanted = filled(text, listing(tree, directory, text))
    if wanted is None:
        return ["needs the lines `<!-- pages:start -->` and `<!-- pages:end -->`, in this order"]
    if wanted == text:
        return []
    if not write:
        return ["is stale; run `nix run .#quality -- --write-index`"]
    (tree.repo.root / page).write_text(wanted, encoding="utf-8")
    print(f"wrote {page}")
    return []


def text_failures(tree: Tree, page: str) -> list[str]:
    """What is wrong with the words of `page`, read after any update."""
    repo, limit = tree.repo, tree.config["max_lines"]
    text = repo.text(page)
    length = len(text.splitlines())
    failures = []
    if "TODO: " in text:
        failures.append("has a sentence still to write (TODO)")
    if length > limit:
        failures.append(f"has {length} lines, limit {limit}; move detail to a document it links to")
    return failures + [f"links to {t}, which does not exist" for t in broken_links(repo, page)]


def page_failures(tree: Tree, directory: str, page: str, write: bool) -> list[str]:
    if not purpose(tree.repo.text(page)):
        return ["needs a `# Title` and then a sentence saying what it holds"]
    if tree.repo.exempt("pages", directory):
        return [f"links to {t}, which does not exist" for t in broken_links(tree.repo, page)]
    return listing_failures(tree, directory, page, write) + text_failures(tree, page)


def check(repo: Repo, write: bool) -> list[str]:
    """The failures of every page; an exempt folder's README carries no listing."""
    tree = Tree(repo)
    failures = [f"pages: {d} is big enough to need a README.md" for d in tree.unpaged()]
    for directory, page in tree.pages().items():
        failures += [f"pages: {page} {why}" for why in page_failures(tree, directory, page, write)]
    return failures
