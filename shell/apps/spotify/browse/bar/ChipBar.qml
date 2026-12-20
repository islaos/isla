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
}
