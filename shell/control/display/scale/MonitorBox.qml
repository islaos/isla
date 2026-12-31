pragma ComponentBehavior: Bound

// One monitor in the arrangement: its name, mode and port in a box at its place; a radio button when the monitors can be picked.
import QtQuick
import qs.services.state
import qs.ui.motion

Rectangle {
    id: box

    required property var modelData
    property bool pickable: false
    property bool picked: false
    readonly property bool main: modelData.name === IslaState.primaryScreen
    readonly property string port: main ? qsTrId("control.monitorBox.main").arg(modelData.name) : modelData.name

    signal pick

    radius: 8
    color: "transparent"
    border.width: picked ? 0 : 1
    border.color: Theme.line

    Accessible.role: pickable ? Accessible.RadioButton : Accessible.StaticText
    Accessible.name: modelData.title + ", " + modelData.mode + ", " + port
    Accessible.checked: picked
    Accessible.onPressAction: box.pick()

    HoverFill {
        radius: 8
        color: Theme.fill
        on: box.pickable && !box.picked && mouse.hot
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 16
        spacing: 2

        Repeater {
            model: [box.modelData.title, box.modelData.mode, box.port]

            delegate: Text {
                required property string modelData
                required property int index

                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: modelData
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(index === 0 ? 13 : 11)
                font.weight: index === 0 ? Font.Bold : Font.Normal
                font.features: {
                    "tnum": 1
                }
                color: index === 0 ? box.picked ? Theme.accent : Theme.ink : box.picked ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: box.pickable
        cursorShape: Qt.PointingHandCursor
        onClicked: box.pick()
    }
}
