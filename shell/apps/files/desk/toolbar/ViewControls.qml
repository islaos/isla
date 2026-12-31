// The toolbar's list or grid segmented control and the View options button.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state

Row {
    id: controls

    // The Desk (FilesView).
    required property var desk

    spacing: 8

    // The mock's SegmentedControl: Grid, then List, as words.
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: seg.width + 8
        height: 36
        radius: 18
        color: Theme.fill

        Row {
            id: seg

            x: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: [
                    {
                        value: "grid",
                        label: qsTrId("files.viewControls.grid")
                    },
                    {
                        value: "list",
                        label: qsTrId("files.viewControls.list")
                    }
                ]

                delegate: Rectangle {
                    id: option

                    required property var modelData
                    readonly property bool on: IslaState.filesView === modelData.value

                    width: word.implicitWidth + 24
                    height: 28
                    radius: 14
                    color: on ? Theme.raised : (area.containsMouse ? Theme.fillHover : "transparent")
                    scale: area.pressed ? 0.96 : 1
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.label
                    Accessible.checked: on

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    Text {
                        id: word

                        anchors.centerIn: parent
                        text: option.modelData.label
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        font.weight: option.on ? Font.Bold : Font.Medium
                        color: option.on ? Theme.ink : Theme.inkDim
                        renderType: Theme.textRendering
                    }
                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: IslaState.setFilesPref("filesView", option.modelData.value)
                    }
                }
            }
        }
    }
    IconButton {
        diameter: 36
        glyph: FileIcons.sortDown
        label: qsTrId("files.viewControls.viewOptions")
        onClicked: {
            const pos = mapToItem(controls.desk, 0, height + 4);
            controls.desk.menus.view.openViewMenu(pos.x - 160, pos.y);
        }
    }
}
