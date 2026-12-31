# Turns the text files into Qt's catalogs: build_catalogs.py <text dir> <output dir>, isla_<language>.ts for lrelease.
#
# A key also exists as "en:<key>", the English text in every language, for
# searches that find a thing by its English name too.
import json
import sys
from pathlib import Path
from xml.sax.saxutils import escape, quoteattr


def load(folder):
    texts = {}
    for file in sorted(folder.glob("*.json")):
        texts.update(json.loads(file.read_text(encoding="utf-8")))
    return {key: text for key, text in texts.items() if not key.startswith("@")}


def message(key, text):
    if isinstance(text, dict):
        forms = "".join(f"<numerusform>{escape(form)}</numerusform>" for form in text.values())
        return (
            f'<message id={quoteattr(key)} numerus="yes"><source></source><translation>{forms}</translation></message>'
        )
    return f"<message id={quoteattr(key)}><source></source><translation>{escape(text)}</translation></message>"


def catalog(language, texts, english):
    code = language.replace("-", "_")
    lines = [message(key, texts.get(key, text)) for key, text in english.items()]
    lines += [message(f"en:{key}", text) for key, text in english.items() if isinstance(text, str)]
    body = "\n".join(lines)
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n<!DOCTYPE TS>\n'
        f'<TS version="2.1" language="{code}">\n<context>\n<name></name>\n{body}\n</context>\n</TS>\n'
    )


def main():
    source, output = Path(sys.argv[1]), Path(sys.argv[2])
    output.mkdir(parents=True, exist_ok=True)
    english = load(source / "en")
    for folder in sorted(source.iterdir()):
        name = f"isla_{folder.name.replace('-', '_')}.ts"
        (output / name).write_text(catalog(folder.name, load(folder), english), encoding="utf-8")


main()
