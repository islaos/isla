// The pick's bar at the Desk's foot: what the app asked for, the name to save as, the filter, and the answer.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Item {
    id: bar

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    readonly property alias nameField: nameInput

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

    Rectangle {
        anchors.left: pickTitle.right
        anchors.leftMargin: 14
        anchors.right: pickButtons.left
        anchors.rightMargin: 12
        anchors.verticalCenter: pickTitle.verticalCenter
        height: 34
        radius: 17
        visible: bar.desk.pick.save
        color: Theme.fill
        border.width: bar.desk.pick.error !== "" || nameInput.activeFocus ? 1 : 0
        border.color: bar.desk.pick.error !== "" ? Theme.danger : Theme.accent

        TextInput {
            id: nameInput

            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.right: pickErrorText.visible ? pickErrorText.left : parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            selectByMouse: true
            renderType: Theme.textRendering
            // Demo mode: the app's proposed name, saved into this folder.
            layer.enabled: bar.desk.pick.save && !Demo.reveals(bar.desk.folder.path)
            layer.effect: DemoBlur {}
            onTextChanged: bar.desk.pick.error = ""
            Keys.onPressed: event => {
                if (bar.desk.shortcuts.nameKey(event))
                    event.accepted = true;
            }
        }

        Text {
            id: pickErrorText

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.desk.pick.error !== ""
            text: bar.desk.pick.error
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.danger
            renderType: Theme.textRendering
        }
    }

    Row {
        id: pickButtons

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: pickTitle.verticalCenter
        spacing: 8

        // The filter, a chip that opens the app's list.
        Rectangle {
            id: filterChip

            anchors.verticalCenter: parent.verticalCenter
            visible: bar.desk.pick.picking && bar.desk.pick.spec.filters.length > 0 && !bar.desk.pick.folders
            width: filterRow.implicitWidth + 28
            height: 34
            radius: 17
            color: filterMouse.containsMouse ? Theme.fillHover : Theme.fill

            Row {
                id: filterRow

                anchors.centerIn: parent
                spacing: 6

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    text: FileIcons.filter
                    size: 15
                    color: Theme.inkDim
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 130)
                    text: bar.desk.pick.filterName
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    font.weight: Font.Medium
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    text: FileIcons.chevronDown
                    size: 12
                    color: Theme.inkDim
                }
            }

            MouseArea {
                id: filterMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const pos = filterChip.mapToItem(bar.desk, filterChip.width, 0);
                    bar.desk.menus.openPickFilterMenu(pos.x, pos.y);
                }
            }
        }
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: bar.desk.pick.save || bar.desk.pick.folders
            available: bar.desk.ops.canWrite()
            glyph: FileIcons.newFolder
            label: "New folder"
            onClicked: bar.desk.ops.newFolder()
        }
        DeskButton {
            anchors.verticalCenter: parent.verticalCenter
            text: "Cancel"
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
