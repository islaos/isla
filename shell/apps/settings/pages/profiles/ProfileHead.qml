pragma ComponentBehavior: Bound

// A profile's row: the name with its chevron over the summary (a click opens it), and the Apply end.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.ui
import qs.ui.motion

Item {
    id: head

    property string name
    property string line
    property bool on: false
    property bool open: false
    property bool applying: false
    property string stop

    signal toggled
    signal apply

    width: parent ? parent.width : 0
    height: 52

    Accessible.role: Accessible.Button
    Accessible.name: name + ", " + line
    Accessible.onPressAction: head.toggled()

    Glyph {
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        size: 20
        color: head.on ? Theme.accent : Theme.ink
        text: Theme.glyph.tune
    }

    Column {
        x: 48
        width: end.x - x - 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Row {
            spacing: 4

            Text {
                width: Math.min(implicitWidth, head.width - end.width - 92)
                elide: Text.ElideRight
                text: head.name
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 14
                color: Theme.inkDim
                text: head.open ? Theme.glyph.chevronDown : Theme.glyph.chevronRight
            }
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: head.line
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Ring {
        shown: head.stop === "open"
        cornerRadius: 14
    }

    MotionArea {
        width: end.x - 8
        height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: head.toggled()
    }

    ProfileEnd {
        id: end

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        on: head.on
        applying: head.applying
        focused: head.stop === "apply"
        onApply: head.apply()
    }
}
