// The overview's head: the grid glyph in its accent tile, "Workspaces" and how to move a window, and the keys that drive it on the right.
import QtQuick
import qs.services.state
import qs.switcher
import qs.ui

Item {
    id: head

    component Hint: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    implicitHeight: 40

    Rectangle {
        id: tile

        x: 4
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 20
            text: Theme.glyph.grid
            color: Theme.accent
        }
    }

    Column {
        x: tile.x + tile.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: hints.x - 16 - x
        spacing: 4

        Text {
            width: parent.width
            text: "Workspaces"
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            text: "Drag a window onto a workspace to move it."
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: hints

        x: head.width - width - 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Keycap {
            key: "Arrows"
        }
        Hint {
            text: "move"
        }
        Keycap {
            key: "Enter"
        }
        Hint {
            text: "go"
        }
        Keycap {
            key: "Esc"
        }
        Hint {
            text: "close"
        }
    }
}
