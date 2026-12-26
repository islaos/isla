pragma ComponentBehavior: Bound

// What a cell shows: the card, the content, the click that opens the glance where no control takes it, and edit controls.
import QtQuick
import qs.panel.home.edit
import qs.services.state

Item {
    id: face

    required property var cell
    readonly property alias content: content.item

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: face.cell.dragged || (hover.hovered && !face.cell.editing) ? Theme.over(Theme.fillHover, Theme.sheet) : Theme.raised

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        acceptedButtons: face.cell.editing ? Qt.RightButton : Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton)
                face.cell.grid.links.openMenu(face.cell, event.x, event.y);
            else if (!hold.taken)
                face.cell.grid.links.open(face.cell.wid);
        }
    }

    WidgetContent {
        id: content

        anchors.fill: parent
        enabled: !face.cell.editing
        def: face.cell.def
        size: face.cell.item ? face.cell.item.size : "S" // i18n: not text
        deck: face.cell.grid.deck
        screenName: face.cell.grid.screenName
        live: face.cell.grid.live
        menu: face.cell.grid.menu
    }

    Loader {
        anchors.fill: parent
        active: face.cell.editing

        sourceComponent: CellEdit {
            cell: face.cell
        }
    }

    HoldArea {
        id: hold

        anchors.fill: parent
        cell: face.cell
    }
}
