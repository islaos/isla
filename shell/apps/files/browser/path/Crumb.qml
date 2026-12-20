// One breadcrumb: its chevron and its pill, which navigates on click, edits on double-click and takes a drop of the dragged files.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../../cloud/drive-paths.js" as DrivePaths

Row {
    id: crumb

    required property var modelData
    required property int index
    required property bool last
    required property var desk
    signal editRequested

    spacing: 2

    Glyph {
        visible: crumb.index > 0
        anchors.verticalCenter: parent.verticalCenter
        text: FileIcons.chevron
        size: 14
        color: Theme.inkFaint
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: crumbContent.implicitWidth + 24
        height: 30
        radius: 15
        color: drop.containsDrag ? Theme.accent : (crumb.last ? Theme.fillHover : (crumbMouse.containsMouse ? Theme.fill : "transparent"))

        Row {
            id: crumbContent

            anchors.centerIn: parent
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: !!crumb.modelData.glyph
                text: crumb.modelData.glyph || ""
                size: 14
                color: label.color
            }
            Text {
                id: label

                anchors.verticalCenter: parent.verticalCenter
                text: crumb.modelData.name
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: crumb.last ? Font.Bold : Font.Normal
                color: drop.containsDrag ? Theme.inkOnAccent : (crumb.last ? Theme.ink : Theme.inkDim)
                renderType: Theme.textRendering
                layer.enabled: crumb.index > 0 && !Demo.reveals(crumb.modelData.path)
                layer.effect: DemoBlur {}
            }
        }

        MouseArea {
            id: crumbMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: crumb.desk.navigate(crumb.modelData.path)
            onDoubleClicked: crumb.editRequested()
        }

        DropArea {
            id: drop

            anchors.fill: parent
            keys: ["isla-files"]
            enabled: (!crumb.desk.folder.isVirtual || crumb.modelData.path.startsWith("/") || DrivePaths.isDrive(crumb.modelData.path)) && !Files.drive.packed.isPacked(crumb.modelData.path)
            onDropped: drag => {
                crumb.desk.dnd.dropOn(crumb.modelData.path);
                drag.accept();
            }
        }
    }
}
