pragma ComponentBehavior: Bound

// The Displays section's arrangement preview: each monitor as an outlined box at its place and logical size, its name and mode inside, the main one in the accent.
import QtQuick
import qs.services.monitors
import qs.services.state
import qs.ui
import "../../../services/monitors/monitors.js" as Rules

// HANDOFF "Slice 15", Displays: padding 24, radius 22, `raised`; monitors
// as outlined boxes (1 px `line`, the main one 2 px `accent` with its
// name in the accent). The layout is scaled to fit 144 px of height and
// the width, centred; boxes sit 4 px inside their place so neighbours
// never touch. It shows Hyprland's layout; it is not dragged.
Reveal {
    id: arrange

    readonly property var boxes: MonitorConfig.monitors.map(m => Object.assign({
            name: m.name,
            x: m.x,
            y: m.y,
            mode: m.width + "x" + m.height
        }, Rules.logical(m)))
    readonly property real minX: boxes.length > 0 ? Math.min(...boxes.map(b => b.x)) : 0
    readonly property real minY: boxes.length > 0 ? Math.min(...boxes.map(b => b.y)) : 0
    readonly property real spanW: boxes.length > 0 ? Math.max(1, Math.max(...boxes.map(b => b.x + b.w)) - minX) : 1
    readonly property real spanH: boxes.length > 0 ? Math.max(1, Math.max(...boxes.map(b => b.y + b.h)) - minY) : 1
    readonly property real fit: Math.min((width - 48) / spanW, 144 / spanH)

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

        Repeater {
            model: arrange.boxes

            delegate: Rectangle {
                id: box

                required property var modelData
                readonly property bool main: modelData.name === IslaState.primaryScreen

                x: Math.round((modelData.x - arrange.minX) * arrange.fit) + 4
                y: Math.round((modelData.y - arrange.minY) * arrange.fit) + 4
                width: Math.round(modelData.w * arrange.fit) - 8
                height: Math.round(modelData.h * arrange.fit) - 8
                radius: 8
                color: "transparent"
                border.width: main ? 2 : 1
                border.color: main ? Theme.accent : Theme.line

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 16
                    spacing: 2

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: box.modelData.name
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(13)
                        font.weight: Font.Bold
                        color: box.main ? Theme.accent : Theme.ink
                        renderType: Theme.textRendering
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: box.modelData.mode
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        font.features: {
                            "tnum": 1
                        }
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }
}
