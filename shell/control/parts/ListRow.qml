// A Control center row: a 24 px glyph slot, a bold title over a dim line, and a trailing mark; hover and selection fill it.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Row": min height 52 (`compact` 48, a pick list's), padding 8 12,
// gap 12, radius 14 (10 compact); the 20 px glyph in a 24 px slot, so text
// starts at 48; title 14 bold, line 12 dim, 4 apart, both elide. Trailing:
// a 16 px mark (`trail`, in `trailColor`). Hover (real pointer motion
// only) and `selected` fill it; pressed, fill press.
Item {
    id: row

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string sub
    property string trail
    property color trailColor: Theme.inkDim
    property bool compact: false
    property bool selected: false
    property bool focused: false

    signal clicked

    width: parent ? parent.width : 0
    implicitHeight: Math.max(compact ? 48 : 52, text.implicitHeight + 16)

    Accessible.role: Accessible.Button
    Accessible.name: row.title + (row.sub !== "" ? ", " + row.sub : "")
    Accessible.onPressAction: row.clicked()

    HoverFill {
        radius: row.compact ? 10 : 14
        color: Theme.fill
        on: (row.selected || mouse.hot) && !mouse.pressed
    }
    HoverFill {
        radius: row.compact ? 10 : 14
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: row.glyphColor
        text: row.glyph
    }

    Column {
        id: text

        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: (trailGlyph.visible ? trailGlyph.x - 8 : row.width - 12) - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: row.sub
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Glyph {
        id: trailGlyph

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: row.trail !== ""
        size: 16
        color: row.trailColor
        text: row.trail
    }

    Ring {
        shown: row.focused
        cornerRadius: row.compact ? 10 : 14
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
