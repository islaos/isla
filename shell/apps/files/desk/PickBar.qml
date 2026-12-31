// The pick's bar at the Desk's foot: what the app asked for, the name to save as, the filter, and the answer.
import QtQuick
import qs.apps.files
import qs.apps.files.desk.pick
import qs.apps.files.widgets
import qs.services.state
import qs.ui

Item {
    id: bar

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias nameField: nameField.input

    height: desk.pick.picking ? 52 : 0
    visible: desk.pick.picking

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.fill
    }

    Text {
        id: pickTitle

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 3
        width: Math.min(implicitWidth, bar.desk.pick.save ? 160 : pickButtons.x - 24)
        text: bar.desk.pick.title
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    NameField {
        id: nameField

        desk: bar.desk
        anchors.left: pickTitle.right
        anchors.leftMargin: 14
        anchors.right: pickButtons.left
        anchors.rightMargin: 12
        anchors.verticalCenter: pickTitle.verticalCenter
    }

    Row {
        id: pickButtons

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: pickTitle.verticalCenter
        spacing: 8

        FilterChip {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.desk.pick.picking && bar.desk.pick.spec.filters.length > 0 && !bar.desk.pick.folders
            name: bar.desk.pick.filterName
            onOpened: (x, y) => {
                const pos = mapToItem(bar.desk, x, y);
                bar.desk.menus.view.openPickFilterMenu(pos.x, pos.y);
            }
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.desk.pick.save || bar.desk.pick.folders
            available: bar.desk.ops.canWrite()
            glyph: FileIcons.newFolder
            label: qsTrId("files.pickBar.newFolder")
            onClicked: bar.desk.ops.newFolder()
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("files.pickBar.cancel")
            onClicked: bar.desk.pick.cancel()
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            text: bar.desk.pick.acceptLabel
            primary: true
            available: bar.desk.pick.ready
            onClicked: bar.desk.pick.accept()
        }
    }
}
