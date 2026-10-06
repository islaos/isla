pragma ComponentBehavior: Bound

// A row of 28 px chips with one springing pill under the current chip (the browser's tabs and type filters).
import QtQuick
import qs.services.state
import qs.ui

// The pill springs its x and width (0.32/0.84) to the current chip and snaps
// while the bar is hidden, so it never slides in from a stale place. A chip
// whose id is `badgeId` carries a count badge (accent tint) while `badge` > 0
// that bumps when the count grows.
Item {
    id: bar

    // [{ id, label }], in order.
    property var items: []
    property string current: ""
    property bool active: true
    property string badgeId: ""
    property int badge: 0

    signal picked(string id)

    function chip(id) {
        for (let i = 0; i < repeater.count; i++) {
            const c = repeater.itemAt(i) as Chip;
            if (c && c.modelData.id === id)
                return c;
        }
        return null;
    }

    function place() {
        const c = chip(current);
        pillX.target = c ? c.x : 0;
        pillW.target = c ? c.width : 0;
        if (!active || pill.width < 1) {
            pillX.snap();
            pillW.snap();
        }
    }

    implicitWidth: chips.implicitWidth
    implicitHeight: 28
    opacity: active ? 1 : 0
    visible: opacity > 0.01
    onCurrentChanged: place()
    onActiveChanged: place()

    Behavior on opacity {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Spring {
        id: pillX

        response: 0.32
        dampingFraction: 0.84
        epsilon: 0.1
    }
    Spring {
        id: pillW

        response: 0.32
        dampingFraction: 0.84
        epsilon: 0.1
    }

    Rectangle {
        id: pill

        x: pillX.value
        width: pillW.value
        height: 28
        radius: 14
        color: Theme.fillHover
    }

    Row {
        id: chips

        onWidthChanged: bar.place()

        Repeater {
            id: repeater

            model: bar.items

            delegate: Chip {
                bar: bar
            }
        }
    }

    component Chip: Item {
        id: chipItem

        required property var modelData
        required property ChipBar bar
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
}
