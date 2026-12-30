# Reads the text files of a plugin, or of Isla itself: one JSON per language, or one folder of them.
import json
from pathlib import Path

SOURCE = "en"
LIMIT = 262144
FORMS = {"zero", "one", "two", "few", "many", "other"}


class TextError(ValueError):
    """A text file that cannot be read; the message says which and why."""


def _unique(pairs):
    names = [name for name, _ in pairs]
    for name in names:
        if names.count(name) > 1:
            raise TextError(f'"{name}" is written twice')
    return dict(pairs)


def read(file):
    """One file's {key: text}."""
    try:
        if Path(file).stat().st_size > LIMIT:
            raise TextError(f"over {LIMIT} bytes")
        content = json.loads(Path(file).read_text(encoding="utf-8"), object_pairs_hook=_unique)
    except (OSError, ValueError) as error:
        raise TextError(f"{Path(file).name}: {error}") from error
    if not isinstance(content, dict):
        raise TextError(f"{Path(file).name}: not an object of texts")
    return content


def load(folder):
    """Every language's {key: text}, its files put together."""
    languages = {}
    for entry in sorted(Path(folder).iterdir()):
        files = sorted(entry.glob("*.json")) if entry.is_dir() else [entry]
        texts = {}
        for file in files:
            for key, text in read(file).items():
                if key in texts:
                    raise TextError(f'{entry.name}/{file.name}: "{key}" is in another file too')
                texts[key] = text
        languages[entry.name if entry.is_dir() else entry.stem] = texts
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
