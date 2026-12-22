// One system result in the launcher: the page's or action's glyph, title and line, and a quick toggle's switch or the "Isla" tag at the end.
import QtQuick
import qs.services.state
import qs.settings
import qs.ui
import qs.ui.motion

// HANDOFF slice 12 "Results": 52 high, the 20 px glyph in a 24 px slot at
// 12, title 14 bold over a 12 dim line, 4 apart. The list draws the
// selected fill. A quick toggle's switch flips in place (the launcher
// stays open); everything else is tagged "Isla" and opens or asks on
// Enter or a click.
Item {
    id: row

    required property var modelData
    readonly property var def: modelData.system
    readonly property var tile: def.tile || null

    signal hovered
    signal clicked
    // A right click, at (`x`, `y`) in the row.
    signal menuRequested(real x, real y)

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: row.tile && row.tile.on ? Theme.accent : Theme.ink
        text: row.tile ? row.tile.glyph : row.def.glyph
    }

    Column {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: trail.x - 12 - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.def.title
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.tile ? row.tile.state : row.def.sub
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MotionArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onMoved: row.hovered()
        onClicked: mouse => mouse.button === Qt.RightButton ? row.menuRequested(mouse.x, mouse.y) : row.clicked()
    }

    Item {
        id: trail

        x: parent.width - width - 12
        width: row.tile ? toggle.width : tag.implicitWidth
        height: parent.height

        Toggle {
            id: toggle

            anchors.verticalCenter: parent.verticalCenter
            visible: row.tile !== null
            checked: row.tile ? row.tile.on : false
            label: row.def.title
            activeFocusOnTab: false
            onToggled: row.tile.toggle()
        }

        Text {
            id: tag

            anchors.verticalCenter: parent.verticalCenter
            visible: row.tile === null
            text: "Isla" // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
