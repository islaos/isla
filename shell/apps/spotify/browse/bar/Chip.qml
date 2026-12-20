pragma ComponentBehavior: Bound

// One chip of a ChipBar: a label with an optional count badge that bumps when the count grows.
import QtQuick
import qs.ui
import qs.services.state

Item {
    id: chipItem

    required property var modelData
    required property var bar
    readonly property bool on: bar.current === modelData.id
    readonly property int count: modelData.id === bar.badgeId ? bar.badge : 0
    property int lastCount: 0

    width: 24 + label.implicitWidth + (count > 0 ? badgeChip.width + 2 : 0)
    height: 28
    Accessible.role: Accessible.PageTab
    Accessible.name: modelData.label

    onCountChanged: {
        if (count > lastCount && lastCount > 0)
            bump.restart();
        lastCount = count;
    }

    Text {
        id: label

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: chipItem.modelData.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: chipItem.on || mouse.containsMouse ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Rectangle {
        id: badgeChip

        x: label.x + label.implicitWidth + 6
        anchors.verticalCenter: parent.verticalCenter
        visible: chipItem.count > 0
        width: Math.max(16, countText.implicitWidth + 10)
        height: 16
        radius: 8
        color: Theme.accentTint

        Text {
            id: countText

            anchors.centerIn: parent
            text: String(chipItem.count)
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.accent
            renderType: Theme.textRendering
        }

        NumberAnimation on scale {
            id: bump

            running: false
            from: 1.35
            to: 1
            duration: 360
            easing.type: Easing.OutBack
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chipItem.bar.picked(chipItem.modelData.id)
    }
}
