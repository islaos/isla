// A card's foot row (mock .x-foot): 40 tall, r20 on the raised surface, a left part and a dim note at the right; clickable when it leads somewhere.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: foot

    property string glyph
    property color glyphColor: Theme.accent
    property string text
    property string note
    // Shows a chevron and takes clicks.
    property bool link: false
    // Extra items before the text (media: shuffle, repeat, heart).
    default property alias lead: leadRow.data

    signal clicked

    width: parent ? parent.width : 0
    implicitHeight: 40

    // A link hovers one fill step over the raised group (opaque, so the
    // group stays one color under it).
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: foot.link && mouse.containsMouse ? Qt.tint(Theme.raised, Theme.fill) : Theme.raised
    }

    Row {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Row {
            id: leadRow

            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            text: foot.glyph
            color: foot.glyphColor
            visible: foot.glyph !== ""
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            text: foot.text
            visible: foot.text !== ""
        }
    }

    Label {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.inkDim
        text: foot.note
        visible: !foot.link
    }

    Glyph {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.chevronRight
        visible: foot.link
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: foot.link
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: foot.clicked()
    }
}
