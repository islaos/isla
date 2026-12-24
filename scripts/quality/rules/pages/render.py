# The generated part of a module page: its modules, small folders and files, one line each.
import posixpath
import re

from rules.pages import summary
from rules.pages.tree import ROOT, Tree

# Each mark is alone on its line, so prose may name it.
MARKED = re.compile(
    r"\A(?P<before>.*?^<!-- pages:start -->\n)(?P<listing>.*?)(?P<after>^<!-- pages:end -->$.*)\Z",
    re.MULTILINE | re.DOTALL,
)

MISSING = "TODO: say what this folder holds."
# A sentence may be wrapped: its next lines are indented.
FOLDER_LINE = re.compile(r"^- `([^`]+/)`: (.+(?:\n +\S.*)*)$", re.MULTILINE)


def relative(path: str, directory: str) -> str:
    return posixpath.relpath(path, directory) if directory != ROOT else path


def module_line(tree: Tree, module: str, directory: str) -> str:
    page = tree.page(module) or ""
    name, link = relative(module, directory), relative(page, directory)
    return f"- [`{name}/`]({link}): {summary.of_page(tree.repo, page)}"


def folder_line(tree: Tree, folder: str, directory: str, kept: dict[str, str]) -> str:
    """A small folder has no page: its sentence is its entry file's or, failing that,
    the one written by hand in this line, which the generator keeps."""
    name = f"{relative(folder, directory)}/"
    return f"- `{name}`: {summary.of_folder(tree, folder) or kept.get(name, MISSING)}"


def file_line(tree: Tree, path: str, directory: str) -> str:
    return f"- `{relative(path, directory)}`: {summary.of_file(tree, path)}"


def section(title: str, lines: list[str]) -> list[str]:
    return [f"## {title}", "", *lines, ""] if lines else []


def listing(tree: Tree, directory: str, text: str) -> str:
    """Everything between the marks of the page of `directory`, now `text`."""
    kept = {name: " ".join(told.split()) for name, told in FOLDER_LINE.findall(text)}
    found = tree.children(directory)
    modules = [module_line(tree, m, directory) for m in found.modules]
    modules += [folder_line(tree, d, directory, kept) for d in found.unpaged]
    lines = section("Modules", sorted(modules, key=lambda line: line.split("`")[1]))
    lines += section("Small folders", [folder_line(tree, d, directory, kept) for d in found.folders])
    lines += section("Files", [file_line(tree, p, directory) for p in found.files])
    return "\n".join(["", *lines]).rstrip() + "\n\n"


def filled(text: str, generated: str) -> str | None:
    """`text` with what sits between its marks replaced by `generated`, or None
    when it has no pair of marks in order."""
    found = MARKED.match(text)
    return f"{found['before']}{generated}{found['after']}" if found else None
