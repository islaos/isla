pragma ComponentBehavior: Bound

// The Displays section's arrangement, the monitor picker: each monitor as a box at its place and logical size, the picked one highlighted.
import QtQuick
import qs.control.parts
import qs.services.display
import qs.services.monitors
import qs.services.state
import qs.ui
import "../../../services/monitors/monitors.js" as Rules

// HANDOFF "Slice 15", Displays: padding 24, radius 22, `raised`; monitors
// as outlined boxes (1 px `line`; the picked one 2 px `accent` on
// `accentTint`, its name in the accent; the main one says so). The layout
// is scaled to fit 144 px of height and the width, centred; boxes sit 4 px
// inside their place so neighbours never touch. It shows Hyprland's
// layout; it is not dragged. With two or more monitors the boxes are radio
// buttons and one keys stop (Left and Right); with one it is a picture.
Reveal {
    id: arrange

    readonly property var boxes: MonitorConfig.monitors.map(m => Object.assign({
            name: m.name,
            title: m.model ? [m.make, m.model].filter(part => part).join(" ") : Screens.label(m.name),
            x: m.x,
            y: m.y,
            mode: m.width + "x" + m.height
        }, Rules.logical(m)))
    readonly property real minX: boxes.length > 0 ? Math.min(...boxes.map(b => b.x)) : 0
    readonly property real minY: boxes.length > 0 ? Math.min(...boxes.map(b => b.y)) : 0
    readonly property real spanW: boxes.length > 0 ? Math.max(1, Math.max(...boxes.map(b => b.x + b.w)) - minX) : 1
    readonly property real spanH: boxes.length > 0 ? Math.max(1, Math.max(...boxes.map(b => b.y + b.h)) - minY) : 1
    readonly property real fit: Math.min((width - 48) / spanW, 144 / spanH)

    property string picked
    property bool focused: false
    readonly property bool pickable: boxes.length > 1
    readonly property var order: boxes.slice().sort((a, b) => a.x - b.x || a.y - b.y).map(b => b.name)

    signal pick(string name)

    function move(dir) {
        const next = order[order.indexOf(picked) + dir];
        if (pickable && next)
            pick(next);
    }

    width: parent ? parent.width : 0
    height: 192
    fromScale: 0.96
    Accessible.role: Accessible.Graphic
    Accessible.name: qsTrId("control.arrangement.arrangement").arg(boxes.map(b => b.name + ", " + b.mode).join("; "))

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Item {
        x: Math.round((arrange.width - arrange.spanW * arrange.fit) / 2)
        y: Math.round((arrange.height - arrange.spanH * arrange.fit) / 2)

        PickRing {
            id: ring
        }

        Repeater {
            model: arrange.boxes

            delegate: MonitorBox {
                id: one

                x: Math.round((modelData.x - arrange.minX) * arrange.fit) + 4
                y: Math.round((modelData.y - arrange.minY) * arrange.fit) + 4
                width: Math.round(modelData.w * arrange.fit) - 8
                height: Math.round(modelData.h * arrange.fit) - 8
                pickable: arrange.pickable
                picked: arrange.pickable && modelData.name === arrange.picked
                onPick: arrange.pick(modelData.name)

                Binding {
                    target: ring
                    property: "box"
                    value: one
                    when: one.picked
                }
            }
        }
    }

    Ring {
        shown: arrange.focused
        cornerRadius: 22
    }
}
