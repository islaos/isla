# One sentence about a file or a folder, read from the comment or the page it opens with.
import re

from core.repo import Repo
from rules.layout import purpose
from rules.naming import PREAMBLE, comment_body
from rules.pages.tree import Tree

SENTENCE_END = re.compile(r"(?<=[.!?])\s+(?=[A-Z`])")
# Lines that may come before the first words; a block comment can open on its own.
BLANK = {"", "/*", "/**"}
# The file that speaks for a folder too small to have a page.
ENTRY_FILES = ("mod.rs", "default.nix")


def first_sentence(text: str) -> str:
    return SENTENCE_END.split(text.strip(), maxsplit=1)[0]


def opening_comment(text: str, lang: str) -> str:
    """The first paragraph of the comment a file opens with, its lines joined."""
    paragraph = []
    for line in map(str.strip, text.splitlines()):
        if not paragraph and (line in BLANK or PREAMBLE.match(line)):
            continue
        body = comment_body(line, lang) or (line.startswith("*") and line.strip("*/ "))
        if not body or body.startswith("shellcheck "):
            break
        paragraph.append(body)
    return " ".join(paragraph)


def of_file(tree: Tree, path: str) -> str:
    return first_sentence(opening_comment(tree.repo.text(path), tree.languages[path]))


def of_page(repo: Repo, page: str) -> str:
    return first_sentence(purpose(repo.text(page)) or "")


def of_folder(tree: Tree, folder: str) -> str:
    """What the folder's entry file says it is, or "" when it has none."""
    entry = next((f"{folder}/{n}" for n in ENTRY_FILES if f"{folder}/{n}" in tree.languages), None)
    return of_file(tree, entry) if entry else ""
