// The toolbar's search field look-alike (a button when narrow); both open the search panel.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: pill

    // The Desk (FilesView).
    required property var desk
    // Full field when true, an icon button when false.
    property bool wide: true
    signal activated

    implicitWidth: pill.wide ? 196 : 36
    implicitHeight: 36

    Rectangle {
        anchors.fill: parent
        visible: pill.wide
        radius: 18
        color: searchMouse.containsMouse ? Theme.fillHover : Theme.fill

        Glyph {
            id: searchGlyph

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.search
            size: 16
            color: Theme.inkDim
        }
        Text {
            anchors.left: searchGlyph.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("files.searchPill.search")
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        MouseArea {
            id: searchMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.activated()
        }
    }
    IconButton {
        visible: !pill.wide
        diameter: 36
        glyph: FileIcons.search
        label: qsTrId("files.searchPill.search")
        on: pill.desk.searching
        onClicked: pill.activated()
    }
}
