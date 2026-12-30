# Every language holds the same keys, placeholders and plurals as the English one.
import re

from .files import SOURCE, TextError, forms, is_note, load, shape

LANGUAGE = re.compile(r"[a-z]{2,3}(-[A-Z]{2})?")
KEY = re.compile(r"[a-z][A-Za-z0-9]*(\.[A-Za-z0-9]+)*")
PLACEHOLDER = re.compile(r"%(\d{1,2}|n)")


def _placeholders(form, plural):
    # A plural form may spell the number out ("One lamp").
    return {name for name in PLACEHOLDER.findall(form) if not (plural and name == "n")}


def _translation(key, text, source):
    if reason := shape(text):
        return [f'"{key}": {reason}']
    if isinstance(text, dict) != isinstance(source, dict):
        return [f'"{key}": plural in only one of the languages']
    plural = isinstance(source, dict)
    wanted = _placeholders(forms(source)[-1], plural)
    wrong = [form for form in forms(text) if _placeholders(form, plural) != wanted]
    return [f'"{key}": the placeholders differ in "{form}"' for form in wrong]


def _source_key(key, texts):
    if is_note(key):
        return [] if key[1:] in texts else [f'"{key}" is a note on a text that does not exist']
    if not KEY.fullmatch(key):
        return [f'"{key}": keys are words joined by dots']
    return _translation(key, texts[key], texts[key])


def _language(name, texts, source):
    """What is wrong with one language, held to the English."""
    keys = {key for key in source if not is_note(key)}
    found = [] if LANGUAGE.fullmatch(name) else ['not a language code like "pt-BR"']
    found += [f'"{key}" is missing' for key in sorted(keys - texts.keys())]
    found += [f'"{key}" is not in {SOURCE}' for key in sorted(texts.keys() - keys)]
    for key in sorted(keys & texts.keys()):
        found += _translation(key, texts[key], source[key]) if not shape(source[key]) else []
    return found


def problems(folder):
    """Every reason the languages of `folder` do not match, one line each."""
    try:
        languages = load(folder)
    except TextError as error:
        return [str(error)]
    if SOURCE not in languages:
        return [f"there is no {SOURCE}: every plugin with texts has them in English"]
    source = languages.pop(SOURCE)
    found = [f"{SOURCE}: {line}" for key in source for line in _source_key(key, source)]
    for name, texts in languages.items():
        found += [f"{name}: {line}" for line in _language(name, texts, source)]
    return found
