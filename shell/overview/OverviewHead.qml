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
            text: qsTrId("overview.overviewHead.workspaces")
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Text {
            width: parent.width
            text: qsTrId("overview.overviewHead.dragAWindowOntoA")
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
            //: The arrow keys, on a keycap.
            key: qsTrId("overview.overviewHead.arrows")
        }
        Hint {
            //: After the arrow keys: what they do.
            text: qsTrId("overview.overviewHead.move")
        }
        Keycap {
            key: "Enter" // i18n: not text
        }
        Hint {
            //: After the Enter key: it goes to the selected workspace.
            text: qsTrId("overview.overviewHead.go")
        }
        Keycap {
            key: "Esc" // i18n: not text
        }
        Hint {
            //: After the Esc key: what it does.
            text: qsTrId("overview.overviewHead.close")
        }
    }
}
