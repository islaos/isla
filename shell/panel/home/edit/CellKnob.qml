// A 24 px round handle on a widget in edit mode (remove, resize), hit 6 px past its face.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: knob

    property color fill
    property color ink: Theme.ink
    property string glyph
    property string label
    property int cursor: Qt.PointingHandCursor

    signal clicked
    // The pointer in window space, while pressed.
    signal dragged(point at)
    signal released

    width: 24
    height: 24
    radius: 12
    color: fill
    border.width: 1
    border.color: Theme.line
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.ignored: label === ""
    Accessible.onPressAction: knob.clicked()

    Glyph {
        anchors.centerIn: parent
        size: 14
        text: knob.glyph
        color: knob.ink
    }

    MouseArea {
        id: area

        anchors.fill: parent
        anchors.margins: -6
        preventStealing: true
        cursorShape: knob.cursor
        onPositionChanged: mouse => knob.dragged(area.mapToItem(null, mouse.x, mouse.y))
        onReleased: knob.released()
        onClicked: knob.clicked()
    }
}
