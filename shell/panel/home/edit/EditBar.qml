pragma ComponentBehavior: Bound

// The footer in edit mode: the selected widget's sizes over Add widget, Reset and Done.
import QtQuick
import qs.glances.parts
import qs.panel.home
import qs.panel.hub
import qs.services.state
import "sizes.js" as Sizes

Item {
    id: bar

    required property var edit
    // The chip the keys are on, -1 while they are on the widgets.
    property int focusIndex: -1

    readonly property var sizes: edit.item ? Widgets.specs[edit.item.id].sizes : []
    readonly property int count: sizes.length + 3

    implicitHeight: 76

    // The chips change with the selection, and a later edit starts on the widgets.
    Connections {
        target: bar.edit

        function onSelectedChanged() {
            bar.focusIndex = -1;
        }
        function onEditingChanged() {
            bar.focusIndex = -1;
        }
    }

    function press(i) {
        if (i < sizes.length)
            edit.resize(edit.item.id, sizes[i]);
        else if (i === sizes.length)
            edit.gallery = true;
        else if (i === sizes.length + 1)
            edit.reset();
        else
            edit.exit();
    }

    Label {
        x: 4
        width: parent.width - chips.width - 12
        height: 32
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        size: 13
        bold: bar.edit.item !== null
        color: bar.edit.item ? Theme.ink : Theme.inkDim
        text: bar.edit.item ? Widgets.def(bar.edit.item.id).label : qsTrId("panel.editBar.dragToMoveSelectA")
        textFormat: Text.PlainText
    }

    Row {
        id: chips

        anchors.right: parent.right
        spacing: 6

        Repeater {
            model: bar.sizes

            delegate: PillButton {
                id: chip

                required property string modelData
                required property int index

                size: "sm"
                text: Sizes.name(modelData)
                label: qsTrId("panel.editBar.size").arg(text)
                tinted: bar.edit.item?.size === modelData
                onClicked: bar.press(index)

                HubRing {
                    shown: bar.focusIndex === chip.index
                    cornerRadius: chip.height / 2
                }
            }
        }
    }

    EditActions {
        anchors.bottom: parent.bottom
        width: parent.width
        bar: bar
    }
}
