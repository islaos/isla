pragma ComponentBehavior: Bound
// The picker tray's header: the title, the crumb back out of a folder, the place chips and the type filter.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.services.demo
import qs.services.state

Item {
    id: header

    required property TrayController controller
    required property real factor

    // The filter was clicked; the tray takes the keyboard back.
    signal focusRequested

    Text {
        id: title

        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("files.trayHeader.attach")
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(14.5 * header.factor))
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    // Inside a folder entered from a chip: its name, a click goes back.
    PickChip {
        id: crumb

        anchors.left: title.right
        anchors.leftMargin: Math.round(12 * header.factor)
        anchors.verticalCenter: parent.verticalCenter
        visible: header.controller.stack.length > 0
        size: Math.round(28 * header.factor)
        on: true
        glyph: FileIcons.back
        text: Files.baseName(header.controller.folder)
        veiled: !Demo.reveals(header.controller.folder)
        onClicked: header.controller.back()
    }

    ListView {
        id: chipRow

        // The chip of the place shown, kept in view (bookmarks can make
        // the row longer than the header).
        readonly property int selected: header.controller.chips.findIndex(c => c.key === header.controller.place)

        function reveal() {
            if (selected >= 0)
                chipRow.positionViewAtIndex(selected, ListView.Contain);
        }

        anchors.left: crumb.visible ? crumb.right : title.right
        anchors.leftMargin: Math.round((crumb.visible ? 6 : 10) * header.factor)
        anchors.right: filter.left
        anchors.rightMargin: Math.round(8 * header.factor)
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(28 * header.factor)
        orientation: ListView.Horizontal
        spacing: Math.round(2 * header.factor)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: header.controller.chips
        onSelectedChanged: reveal()
        // A new chips array (every places change) resets the scroll.
        onModelChanged: Qt.callLater(reveal)

        delegate: PickChip {
            required property var modelData

            size: Math.round(28 * header.factor)
            text: modelData.label
            veiled: modelData.bookmark === true && !Demo.reveals(modelData.key)
            on: header.controller.place === modelData.key && header.controller.stack.length === 0
            outline: header.controller.place === modelData.key && header.controller.stack.length > 0
            onClicked: header.controller.go(modelData.key)
        }
    }

    PickChip {
        id: filter

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        size: Math.round(30 * header.factor)
        glyph: FileIcons.filter
        text: header.controller.filtering ? header.controller.typesLabel : qsTrId("files.trayHeader.allFiles")
        tinted: header.controller.filtering
        outline: !header.controller.filtering
        enabled: header.controller.types.length > 0
        onClicked: {
            header.controller.showAll = !header.controller.showAll;
            header.focusRequested();
        }
    }
}
