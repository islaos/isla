// A Control center row: a 24 px glyph slot, a bold title over a dim line, and a trailing mark; hover and selection fill it.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Row": min height 52 (`compact` 48, a pick list's), padding 8 12,
// gap 12, radius 14 (10 compact); the 20 px glyph in a 24 px slot, so text
// starts at 48; title 14 bold, line 12 (`subColor`, dim), 4 apart, both
// elide. Trailing: an item of the row's own (`trailing`, a battery), a
// 12 px dim word (`trailText`, "Open VPN") and a 16 px mark (`trail`, in
// `trailColor`), 8 apart. Hover (real pointer motion
// only, unless `hoverable` is off: an open row's area is lit already) and
// `selected` fill it; pressed, fill press.
Item {
    id: row

    property string glyph
    property color glyphColor: Theme.ink
    property string title
    property string sub
    property color subColor: Theme.inkDim
    property string trail
    property string trailText
    property color trailColor: Theme.inkDim
    property Component trailing: null
    property bool compact: false
    property bool selected: false
    property bool hoverable: true
    property bool focused: false

    signal clicked

    width: parent ? parent.width : 0
    implicitHeight: Math.max(compact ? 48 : 52, text.height + 16)

    Accessible.role: Accessible.Button
    Accessible.name: row.title + (row.sub !== "" ? ", " + row.sub : "")
    Accessible.onPressAction: row.clicked()

    HoverFill {
        radius: row.compact ? 10 : 14
        color: Theme.fill
        on: (row.selected || row.hoverable && mouse.hot) && !mouse.pressed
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
        // Without a line, the title alone (a hidden Text still counts in
        // the Column's height, as in InfoRow).
        height: row.sub !== "" ? implicitHeight : Theme.fs(18)
        width: (trailRow.width > 0 ? trailRow.x - 8 : row.width - 12) - x
        spacing: 4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.title
            textFormat: Text.PlainText
            maximumLineCount: 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            height: Theme.fs(18)
            verticalAlignment: Text.AlignVCenter
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: row.sub
            textFormat: Text.PlainText
            maximumLineCount: 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.subColor
            height: Theme.fs(16)
            verticalAlignment: Text.AlignVCenter
            renderType: Theme.textRendering
        }
    }

    Row {
        id: trailRow

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            visible: active
            active: row.trailing !== null
            sourceComponent: row.trailing
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.trailText !== ""
            text: row.trailText
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.trail !== ""
            size: 16
            color: row.trailColor
            text: row.trail
        }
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
