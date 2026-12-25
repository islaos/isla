# new: a plugin folder that passes `check` and shows a glance.
import json
from pathlib import Path

from ..model import manifest

SCHEMA = "https://raw.githubusercontent.com/islaos/isla/main/docs/plugins/plugin.schema.json"
GLANCE = """// The {name} glance: its text in the pill and a card.
import QtQuick
import qs.plugin

PluginGlance {{
    id: glance

    label: "{name}"
    glyph: "*"

    row: Component {{
        PluginRow {{
            implicitWidth: text.implicitWidth + 28

            PluginLabel {{
                id: text

                anchors.centerIn: parent
                text: "{name}"
            }}
        }}
    }}
}}
"""


def new(name, parent="."):
    """Writes `parent`/`name` and returns its path."""
    if not manifest.is_id(name):
        raise ValueError(f"bad id {name!r}: kebab-case or reverse-domain")
    folder = Path(parent, name)
    folder.mkdir(parents=True)
    label = name.split(".")[-1].replace("-", " ").capitalize()
    data = {
        "$schema": SCHEMA,
        "id": name,
        "name": label,
        "version": "0.1.0",
        "apiVersion": manifest.API_VERSION,
        "description": "What it does, in one line.",
        "author": "",
        "license": "MIT",
        "permissions": [],
        "contributes": {"glances": [{"id": "main", "file": "Glance.qml"}]},
    }
    (folder / "plugin.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    (folder / "Glance.qml").write_text(GLANCE.format(name=label), encoding="utf-8")
    return folder
