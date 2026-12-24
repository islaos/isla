# The generated part of a module page: its modules, small folders and files, one line each.
import posixpath

from rules.pages import summary
from rules.pages.tree import ROOT, Tree

# Each mark is alone on its line, so prose may name it.
START = "\n<!-- pages:start -->\n"
END = "\n<!-- pages:end -->\n"

SAMPLE = 3


def relative(path: str, directory: str) -> str:
    return posixpath.relpath(path, directory) if directory != ROOT else path


def module_line(tree: Tree, module: str, directory: str) -> str:
    page = tree.page(module) or ""
    name, link = relative(module, directory), relative(page, directory)
    return f"- [`{name}/`]({link}): {summary.of_page(tree.repo, page)}"


def sample(tree: Tree, folder: str) -> str:
    """The first file names of a folder that says nothing about itself."""
    names = [f"`{relative(p, folder)}`" for p in tree.files_below(folder)]
    more = f" and {len(names) - SAMPLE} more" if len(names) > SAMPLE else ""
    return ", ".join(names[:SAMPLE]) + more


def folder_line(tree: Tree, folder: str, directory: str) -> str:
    told = summary.of_folder(tree.repo, folder)
    return f"- `{relative(folder, directory)}/`: {told or sample(tree, folder)}"


def file_line(tree: Tree, path: str, directory: str) -> str:
    return f"- `{relative(path, directory)}`: {summary.of_file(tree.repo, path)}"


def section(title: str, lines: list[str]) -> list[str]:
    return [f"## {title}", "", *lines, ""] if lines else []


def listing(tree: Tree, directory: str) -> str:
    """Everything between the marks of the page of `directory`."""
    found = tree.children(directory)
    modules = [module_line(tree, m, directory) for m in found.modules]
    modules += [f"- `{relative(d, directory)}/`: no page yet." for d in found.unpaged]
    lines = section("Modules", sorted(modules, key=lambda line: line.split("`")[1]))
    lines += section("Small folders", [folder_line(tree, d, directory) for d in found.folders])
    lines += section("Files", [file_line(tree, p, directory) for p in found.files])
    return "\n".join(["", *lines]).rstrip() + "\n"


def filled(text: str, generated: str) -> str:
    """`text` with what sits between its marks replaced by `generated`."""
    before, _, rest = text.partition(START)
    _, _, after = rest.partition(END)
    return f"{before}{START}{generated}{END}{after}"
