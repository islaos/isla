pragma ComponentBehavior: Bound
// Find's query row: the search field, then the scope and "Inside files" chips.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Item {
    id: bar

    required property SearchModel finder
    property alias text: field.text
    property alias cursorPosition: field.cursorPosition
    // Demo mode: the scope folder's name, outside Home and ~/Demo.
    readonly property bool scopeVeiled: finder.root !== Files.home && !Demo.reveals(finder.root)

    // Every key pressed in the field; set event.accepted to consume it.
    signal keyPressed(KeyEvent event)

    function focusField() {
        field.forceActiveFocus();
    }

    height: 48

    Glyph {
        id: lens

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: FileIcons.search
        size: 20
        color: Theme.inkDim
    }

    TextInput {
        id: field

        anchors.left: lens.right
        anchors.leftMargin: 12
        anchors.right: chips.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        font.family: Theme.font
        font.pixelSize: Theme.fs(19)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        onTextEdited: bar.finder.typed()
        Keys.onPressed: event => bar.keyPressed(event)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.text === ""
            text: qsTrId("files.queryBar.findFilesAndFoldersIn").arg(bar.finder.scopeName)
            font: field.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
            layer.enabled: bar.scopeVeiled
            layer.effect: DemoBlur {}
        }
    }

    Row {
        id: chips

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        visible: !bar.finder.pathMode

        Repeater {
            model: [
                {
                    "id": "scope",
                    "text": bar.finder.scope === "home" || bar.finder.root === Files.home ? qsTrId("files.queryBar.home") : qsTrId("files.queryBar.in").arg(bar.finder.scopeName),
                    "glyph": bar.finder.scope === "home" || bar.finder.root === Files.home ? FileIcons.places.home : FileIcons.kinds.folder,
                    "on": false
                },
                {
                    "id": "content",
                    "text": qsTrId("files.queryBar.insideFiles"),
                    "glyph": FileIcons.kinds.text,
                    "on": bar.finder.content
                }
            ]

            Rectangle {
                id: chip

                required property var modelData

                width: chipRow.implicitWidth + 22
                height: 30
                radius: 15
                color: chip.modelData.on ? Theme.accent : (chipMouse.containsMouse ? Theme.fillHover : Theme.fill)

                Row {
                    id: chipRow

                    anchors.centerIn: parent
                    spacing: 6

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.glyph
                        size: 14
                        color: chip.modelData.on ? Theme.inkOnAccent : Theme.ink
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: chip.modelData.on ? Theme.inkOnAccent : Theme.ink
                        renderType: Theme.textRendering
                        layer.enabled: chip.modelData.id === "scope" && bar.scopeVeiled
                        layer.effect: DemoBlur {}
                    }
                }

                MouseArea {
                    id: chipMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        // Toggling rebuilds the chips, this delegate
                        // included, so nothing may run after it.
                        field.forceActiveFocus();
                        bar.finder.toggleChip(chip.modelData.id);
                    }
                }
            }
        }
    }
}
