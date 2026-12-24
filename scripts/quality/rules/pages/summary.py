# One sentence about a file or a folder, read from the comment or the page it opens with.
import re

from core.repo import Repo
from rules.layout import purpose
from rules.naming import PREAMBLE, comment_body

SENTENCE_END = re.compile(r"(?<=[.!?])\s+(?=[A-Z`])")
# The file that speaks for a folder too small to have a page.
ENTRY_FILES = ("mod.rs", "default.nix")


def first_sentence(text: str) -> str:
    return SENTENCE_END.split(text.strip(), maxsplit=1)[0]


def opening_comment(text: str, lang: str) -> str:
    """The first paragraph of the comment a file opens with, its lines joined."""
    paragraph = []
    for line in map(str.strip, text.splitlines()):
        if not paragraph and (not line or PREAMBLE.match(line)):
            continue
        body = comment_body(line, lang)
        if not body:
            break
        paragraph.append(body)
    return " ".join(paragraph)


def of_file(repo: Repo, path: str) -> str:
    return first_sentence(opening_comment(repo.text(path), repo.sources[path]))


def of_page(repo: Repo, page: str) -> str:
    return first_sentence(purpose(repo.text(page)) or "")


def of_folder(repo: Repo, folder: str) -> str:
    """What the folder's entry file says it is, or "" when it has none."""
    entry = next((f"{folder}/{n}" for n in ENTRY_FILES if f"{folder}/{n}" in repo.sources), None)
    return of_file(repo, entry) if entry else ""
