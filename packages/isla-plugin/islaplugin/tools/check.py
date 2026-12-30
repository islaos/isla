# check: the manifest, the files, and that the QML imports only the facade.
import re
from pathlib import Path

from ..i18n import used
from ..model import manifest, paths

# Comments are dropped first, so a commented import is not one.
COMMENT = re.compile(r"//[^\n]*|/\*.*?\*/", re.DOTALL)
IMPORT = re.compile(r"(?:^|;)\s*(?:\.?import)\s+([^\s;]+)", re.MULTILINE)
FACADE = "qs.plugin"


def bad_imports(text):
    """Imports a plugin file must not have."""
    found = []
    for target in IMPORT.findall(COMMENT.sub("", text)):
        name = target.strip("\"'")
        internal = name == "qs" or name.startswith(("qs.", "root:"))
        quoted = target[0] in "\"'"
        escapes = quoted and (name.startswith(("/", "file:")) or ".." in name.split("/"))
        if (internal and name != FACADE) or escapes:
            found.append(name)
    return found


def check(folder):
    """Every problem of the plugin in `folder`, one line each."""
    root = Path(folder)
    data, found = manifest.load(root)
    broken, asked = bool(found), []
    found += [f"{p}: leaves the folder or is a special file" for p in paths.bad_entries(root)]
    for file in sorted([*root.rglob("*.qml"), *root.rglob("*.js")]):
        if file.is_file() and paths.inside(root, file):
            text = file.read_text(encoding="utf-8", errors="replace")
            found += [f"{file.relative_to(root)}: import {n} is not plugin API" for n in bad_imports(text)]
            asked += [(file.relative_to(root), key) for key in used.keys(COMMENT.sub("", text))]
    return found if broken else found + used.problems(root, data, asked)
