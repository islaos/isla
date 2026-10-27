pragma ComponentBehavior: Bound

// Isla Viewer's small segmented pair or row (Fit and 100%, the speeds): rows 24 on a fill track, padding 4, the chosen ones on the knob in bold ink.
import QtQuick
import qs.services.state
import qs.ui.motion

// The mock's `.seg.mini`: track `fill`, radius 16, padding 4; rows 24
// tall, radius 12, padding 0 8, 12 px; a chosen row on `knob` with a
// 1 px `shadow` under it in light, bold `ink`; the others `inkDim`, with
// `fillHover` faded in on a real hover (HoverFill). Several rows may be
// on at once (a small picture is at Fit and at 100%). `options` is
// [[value, label, tipTitle, tipKey], ...], fixed, and `chosen` the values
// on; `picked(value)` asks the owner. Each row is sized for its bold label, so choosing never moves
// the others.
Rectangle {
    id: seg

    property var options: []
    property var chosen: []
    property var tips: null

    signal picked(var value)

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 32
    radius: 16
    color: Theme.fill

    Row {
        id: row

        x: 4
        y: 4

        Repeater {
            model: seg.options

            delegate: Item {
                id: option

                required property var modelData
                readonly property bool on: seg.chosen.includes(modelData[0])
                readonly property string tipTitle: modelData[2] ?? ""
                readonly property string tipKey: modelData[3] ?? ""

                width: Math.ceil(bold.advanceWidth) + 16
                height: 24

                Accessible.role: Accessible.Button
                Accessible.name: option.modelData[1]
                Accessible.checked: option.on
                Accessible.onPressAction: seg.picked(option.modelData[0])

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 1
                    anchors.bottomMargin: -1
                    radius: 12
                    visible: option.on && !Theme.dark
                    color: Theme.shadow
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    visible: option.on
                    color: Theme.overlay
                }
                HoverFill {
                    radius: 12
                    color: Theme.fillHover
                    under: Theme.fill
                    on: !option.on && mouse.hot
                }
                Text {
                    anchors.centerIn: parent
                    text: option.modelData[1]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: option.on ? Font.Bold : Font.Normal
                    font.features: {
                        "tnum": 1
                    }
                    color: option.on ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }
                TextMetrics {
                    id: bold

                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Bold
                    text: option.modelData[1]
                }
                MotionArea {
                    id: mouse

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.picked(option.modelData[0])
                    onContainsMouseChanged: seg.tips?.track(option, containsMouse)
                }
            }
        }
    }
}
