pragma ComponentBehavior: Bound

// A settings segmented control: a few labelled values on a fill track, the chosen one on the accent tint and bold.
import QtQuick
import qs.services.state

// Gestures mock `.f-seg`: padding 3, segments 24 tall, 2 apart, radius 12,
// 12 px ink dim on the fill; the current one on accent tint 2, ink, bold
// (light-final mock). `options`
// is [[value, label], ...]; `picked(value)` asks the owner to store it.
// With keyboard focus Left and Right move the choice.
Rectangle {
    id: seg

    property var options: []
    property var current
    property string label

    signal picked(var value)

    readonly property int at: options.findIndex(o => o[0] === current)

    function move(dir) {
        const i = Math.max(0, Math.min(options.length - 1, at + dir));
        if (i !== at)
            picked(options[i][0]);
    }

    implicitWidth: row.implicitWidth + 6
    implicitHeight: 30
    radius: 15
    color: Theme.fill
    activeFocusOnTab: true

    Accessible.role: Accessible.PageTabList
    Accessible.name: label + ": " + (at >= 0 ? options[at][1] : "")
    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 18
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: seg.activeFocus
    }

    Row {
        id: row

        x: 3
        y: 3
        spacing: 2

        Repeater {
            model: seg.options

            delegate: Rectangle {
                id: option

                required property var modelData
                required property int index
                readonly property bool on: index === seg.at

                width: text.implicitWidth + 18
                height: 24
                radius: 12
                color: on ? Theme.accentTint2 : mouse.containsMouse ? Theme.fill : "transparent"

                Text {
                    id: text

                    anchors.centerIn: parent
                    text: option.modelData[1]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: option.on ? Font.Bold : Font.Normal
                    color: option.on ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }

                MouseArea {
                    id: mouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(option.modelData[0])
                }
            }
        }
    }
}
