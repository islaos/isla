pragma ComponentBehavior: Bound

// "Recolor apps with the palette": a switch per app the palette writer renders a file for, in two columns, and why Firefox is missing.
import QtQuick
import qs.control.parts
import qs.services.palette
import qs.services.state

// HANDOFF slice 8. Each switch is a ThemePalette target (templates.js). While
// the palette writer is off they show the defaults, unavailable. Keys:
// one stop per switch, two per row (`focusIndex`, -1 none); activate(i)
// flips one.
Group {
    id: group

    property int focusIndex: -1
    readonly property int stops: ThemePalette.writer ? apps.length : 0

    function activate(i) {
        const id = apps[i]?.id;
        if (id)
            ThemePalette.setTarget(id, !ThemePalette.targets[id]);
    }

    readonly property var apps: [
        {
            id: "hyprland",
            title: "Hyprland borders",
            sub: "isla-colors.lua, applied live"
        },
        {
            id: "isla",
            title: "Isla",
            sub: "colors.json, the island itself"
        },
        {
            id: "gtk",
            title: "GTK and libadwaita",
            sub: "adw-gtk3 and the GNOME color scheme"
        },
        {
            id: "ghostty",
            title: "Ghostty",
            sub: "terminal colors"
        },
        {
            id: "qt",
            title: "Qt",
            sub: "qt6ct palette"
        },
        {
            id: "btop",
            title: "btop",
            sub: "system monitor in the terminal"
        },
        {
            id: "kitty",
            title: "kitty",
            sub: "terminal colors"
        },
        {
            id: "helix",
            title: "Helix",
            sub: "editor theme"
        }
    ]

    Caption {
        text: "Recolor apps with the palette"
    }

    Grid {
        width: parent.width
        columns: 2

        Repeater {
            model: group.apps

            delegate: Item {
                id: cell

                required property var modelData
                required property int index

                width: (group.width - 16) / 2
                height: row.implicitHeight

                SwitchRow {
                    id: row

                    title: cell.modelData.title
                    sub: cell.modelData.sub
                    checked: ThemePalette.targets[cell.modelData.id]
                    available: ThemePalette.writer
                    nixKey: "paletteTargets" // i18n: not text
                    focused: group.focusIndex === cell.index
                    onToggled: value => ThemePalette.setTarget(cell.modelData.id, value)
                }
            }
        }
    }

    Text {
        x: 12
        width: parent.width - 24
        height: implicitHeight + 12
        wrapMode: Text.WordWrap
        text: "Chrome is the browser here, so the Firefox theme is not offered."
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
