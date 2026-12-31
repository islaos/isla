// What the monitor draws over the picture: its crosshair and its frame counter.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: overlay

    property bool crosshair: false
    // "off" or a corner: "topRight", "bottomRight", "bottomLeft", "topLeft".
    property string counter: "off"
    property int rate: 0

    anchors.fill: parent

    Faded {
        x: overlay.width / 2
        y: overlay.height / 2
        amount: overlay.crosshair ? 1 : 0

        Item {
            scale: grow.value

            Spring {
                id: grow

                target: overlay.crosshair ? 1 : 1.6
                response: 0.36
                dampingFraction: 0.8
                epsilon: 0.005
                window: overlay.Window.window
            }

            Repeater {
                model: [[16, 2], [2, 16]]

                delegate: Rectangle {
                    required property var modelData

                    x: -modelData[0] / 2
                    y: -modelData[1] / 2
                    width: modelData[0]
                    height: modelData[1]
                    color: Theme.success
                }
            }
        }
    }

    Faded {
        anchors.fill: parent
        amount: overlay.counter !== "off" ? 1 : 0

        Text {
            // i18n: not text
            x: overlay.counter.endsWith("Left") ? 6 : parent.width - width - 6
            y: overlay.counter.startsWith("top") ? 5 : parent.height - height - 5
            text: overlay.rate
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.success
            renderType: Theme.textRendering
        }
    }
}
