# Isla's text files against each other and against the keys the shell uses: keys_check.py <repo root>, with islaplugin importable.
import re
import sys
from pathlib import Path

from islaplugin.i18n import files, match

TEXT = "packages/isla-native/i18n/text"
CALL = re.compile(r"""\b(?:qsTrId|QT_TRID_NOOP)\(\s*["']([^"']+)["']""")
# `"en:" + KEY` or "en:key": the English text in every language.
OLD = re.compile(r"\b(?:qsTr|QT_TR_NOOP|qsTranslate|QT_TRANSLATE_NOOP)\(")


def sources(shell):
    """The shell's QML and JS, without the scripts injected in web pages: they hold no shell text."""
    found = (p for p in sorted(shell.rglob("*")) if p.suffix in (".qml", ".js") and p.is_file())
    return [p for p in found if "web" not in p.relative_to(shell).parts[2:-1]]


def used(root):
    """{key: a file that names it} and the calls that hold text instead of a key."""
    keys, old = {}, []
    for file in sources(root / "shell"):
        text, name = file.read_text(encoding="utf-8"), file.relative_to(root)
        for key in (key.removeprefix("en:") for key in CALL.findall(text)):
            # `"en:" + key` alone names no key.
            if key:
                keys.setdefault(key, name)
        if OLD.search(text):
            old.append(f"{name}: qsTr holds text; give it a key and call qsTrId")
    return keys, old


def main():
    root = Path(sys.argv[1])
    found = match.problems(root / TEXT)
    keys, old = used(root)
    english = files.listed(root / TEXT)[files.SOURCE] if not found else keys
    found += old
    found += [f'{file}: "{key}" is in no text file' for key, file in keys.items() if key not in english]
    found += [f'{files.SOURCE}: "{key}" is used nowhere' for key in sorted(set(english) - set(keys))]
    print("\n".join(found) or f"{len(english)} texts, the same keys in every language, all of them used.")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
