# Reads the text files of a plugin, or of Isla itself: one JSON per language, or one folder of them.
from pathlib import Path

from ..model import paths, strict

SOURCE = "en"
LIMIT = 262144
# A whole i18n folder; Isla's own has a file per area and language.
MOST, TOTAL = 1000, 16 * 1024 * 1024
FORMS = {"zero", "one", "two", "few", "many", "other"}


class TextError(ValueError):
    """A text file that cannot be read; the message says which and why."""


def _unique(pairs):
    found = {}
    for name, value in pairs:
        if name in found:
            raise TextError(f'"{name}" is written twice')
        found[name] = value
    return found


def _bytes(file, root):
    """The file's content: a regular file inside `root`, at most LIMIT bytes."""
    if not paths.inside(root, file) or not file.is_file():
        raise TextError("leaves the folder or is a special file")
    with file.open("rb") as opened:
        content = opened.read(LIMIT + 1)
    if len(content) > LIMIT:
        raise TextError(f"over {LIMIT} bytes")
    return content


def read(file, root):
    """One file's {key: text}."""
    try:
        content = strict.loads(_bytes(file, root).decode("utf-8"), object_pairs_hook=_unique)
    except (OSError, ValueError) as error:
        raise TextError(f"{file.name}: {error}") from error
    if not isinstance(content, dict):
        raise TextError(f"{file.name}: not an object of texts")
    return content


def _language(entry):
    """(language, its files) of one entry: `en.json`, or a folder `en`."""
    if entry.is_dir():
        return entry.name, sorted(entry.glob("*.json"))
    return entry.stem, [entry]


def _bound(names):
    if len(names) > MOST:
        raise TextError(f"over {MOST} files")
    if sum(file.stat().st_size for file in names if file.is_file()) > TOTAL:
        raise TextError(f"over {TOTAL} bytes")


def _found(root):
    """[(language, its files)] of the folder `root`, bounded."""
    if not paths.inside(root.parent, root):
        raise TextError("the folder leaves the plugin")
    found = [_language(entry) for entry in sorted(root.iterdir())]
    _bound([file for _, names in found for file in names])
    return found


def _add(texts, file, root):
    for key, text in read(file, root).items():
        if key in texts:
            raise TextError(f'{file.relative_to(root)}: "{key}" is in another file too')
        texts[key] = text


def load(folder):
    """Every language's {key: text}, its files put together."""
    languages = {}
    for name, names in _found(Path(folder)):
        texts = languages.setdefault(name, {})
        for file in names:
            _add(texts, file, Path(folder))
    return languages


def forms(text):
    return list(text.values()) if isinstance(text, dict) else [text]


def shape(text):
    """Why `text` is not a text or a set of plural forms; "" when it is."""
    if isinstance(text, dict) and (not set(text) <= FORMS or "other" not in text):
        return 'its plural forms need "other", and only ' + ", ".join(sorted(FORMS))
    if not all(isinstance(form, str) and form.strip() for form in forms(text)):
        return "it is empty or not text"
    return ""


def is_note(key):
    return key.startswith("@")


def _texts(name, language):
    texts = {key: text for key, text in language.items() if not is_note(key)}
    for key, text in texts.items():
        if reason := shape(text):
            raise TextError(f'{name}: "{key}": {reason}')
    return texts


def listed(folder):
    """What the shell gets of a plugin's `i18n` folder: its texts, without the notes; {} when it has none."""
    if not Path(folder).is_dir():
        return {}
    return {name: _texts(name, language) for name, language in load(folder).items()}
