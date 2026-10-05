pragma ComponentBehavior: Bound
// Browser section tabs with a springing pill under the current one, and the queue hint.
import QtQuick
import qs.services.state
import qs.ui

// Fades out while a drilled-in page shows its own header in the same place.
Item {
    id: bar

    // [{ id, label }], in tab order.
    property var sections: []
    property string current: ""
    property bool active: true
    // Show "Shift Enter to queue" (the selected row can be queued).
    property bool queueHint: false

    signal picked(string id)

    opacity: active ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Spring {
        id: tabX

        target: tabs.currentItem ? tabs.x + tabs.currentItem.x : 0
        response: 0.32
        dampingFraction: 0.84
    }
    Spring {
        id: tabW

        target: tabs.currentItem ? tabs.currentItem.width : 0
        response: 0.32
        dampingFraction: 0.84
    }

    Rectangle {
        x: tabX.value
        width: tabW.value
        height: 28
        anchors.verticalCenter: parent.verticalCenter
        radius: 14
        color: Theme.fill
    }

    Row {
        id: tabs

        property Item currentItem: null

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: bar.sections

            delegate: Item {
                id: tab

                required property var modelData
                readonly property bool current: bar.current === modelData.id

                width: label.implicitWidth + 24
                height: 28
                onCurrentChanged: if (tab.current) tabs.currentItem = tab
                Component.onCompleted: if (tab.current) tabs.currentItem = tab
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.label

                Text {
                    id: label

                    anchors.centerIn: parent
                    text: tab.modelData.label
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: tab.current ? Theme.ink : (tabMouse.containsMouse ? Theme.ink : Theme.inkDim)
                    renderType: Text.NativeRendering
                }
                MouseArea {
                    id: tabMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.picked(tab.modelData.id)
                }
            }
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        visible: bar.queueHint
        text: "Shift Enter to queue"
        font.family: Theme.font
        font.pixelSize: 11
        color: Theme.inkFaint
        renderType: Text.NativeRendering
    }
}
