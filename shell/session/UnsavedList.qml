pragma ComponentBehavior: Bound

// The countdown's list of apps with unsaved work, one row each, read from the windows' titles while it shows.
import QtQuick
import Quickshell.Hyprland
import qs.ui
import "../services/power/unsaved.js" as Unsaved

Reveal {
    id: list

    // The card shows: the windows are read only then.
    property bool active: false
    // Each {cls, file} (Unsaved.scan).
    readonly property var apps: active ? Unsaved.scan(Hyprland.toplevels.values.map(t => ({
                    title: t.title,
                    cls: t.wayland && t.wayland.appId ? t.wayland.appId : t.lastIpcObject?.class ?? ""
                }))) : []
    // The room the list takes under the line: its height and a 16 px gap, or none.
    readonly property real room: apps.length > 0 ? rows.implicitHeight + 16 : 0

    shown: active && apps.length > 0
    height: rows.implicitHeight
    fromScale: 0.96

    Column {
        id: rows

        width: parent.width
        spacing: 8

        Repeater {
            model: list.apps

            delegate: UnsavedRow {
                required property var modelData

                width: rows.width
                cls: modelData.cls
                file: modelData.file
            }
        }
    }
}
