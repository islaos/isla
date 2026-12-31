# The text keys a plugin asks for, in its code and through plugin.json, against its text files.
import re

from . import files, match

TEXT = re.compile(r"""\bplugin\??\.tr\(\s*["']([^"']+)["']""")


def keys(code):
    """The literal keys of the `plugin.tr` calls in `code`."""
    return TEXT.findall(code)


def _of_setting(spec):
    base = f"manifest.settings.{spec['key']}"
    choices = {f"{base}.choices.{choice['value']}" for choice in spec.get("choices", [])}
    return {f"{base}.label", f"{base}.description"} | choices


def _of_manifest(data):
    """The keys that translate the manifest's own text."""
    settings = data.get("contributes", {}).get("settings", [])
    permissions = {f"manifest.permissions.{i}" for i in range(len(data.get("permissions", [])))}
    return {"manifest.name", "manifest.description"}.union(permissions, *map(_of_setting, settings))


def _missing(asked, english):
    return [f'{file}: "{key}" is not in i18n' for file, key in asked if key not in english]


def _unknown(data, english):
    unknown = {key for key in english if key.startswith("manifest.")} - _of_manifest(data)
    return [f'i18n: "{key}" names nothing in plugin.json' for key in sorted(unknown)]


def problems(root, data, asked):
    """The languages against each other, and against the (file, key) pairs `asked`."""
    folder = root / "i18n"
    if not folder.is_dir():
        return [f'{file}: there is no i18n/ with "{key}"' for file, key in asked]
    if found := match.problems(folder):
        return [f"i18n: {line}" for line in found]
    english = files.listed(folder)[files.SOURCE]
    return _missing(asked, english) + _unknown(data, english)
