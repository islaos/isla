pragma ComponentBehavior: Bound

// A small drawn screen that answers the picked monitor's picture and gaming controls; it says it is not the real one.
import QtQuick
import Quickshell.Widgets
import qs.services.monitors
import qs.services.state
import "look.js" as Look

// SPEC "MonitorStage": 264 x 148. Opacities travel on the value spring and
// follow the finger while `dragged`.
Column {
    id: stage

    property var monitor: null
    property bool dragged: false
    required property var gate

    readonly property var controls: monitor?.controls ?? ({})
    readonly property var look: Look.layers(controls, monitor?.known ? monitor.value : 100)
    readonly property var mode: monitor ? MonitorConfig.find(monitor.name) : null

    width: parent ? parent.width : 0
    topPadding: 4
    bottomPadding: 8
    spacing: 4

    ClippingRectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 264
        height: 148
        radius: 8
        color: "transparent"
        border.width: 1
        border.color: Theme.border

        Accessible.role: Accessible.Graphic
        Accessible.name: qsTrId("display.monitorStage.illustration")

        StageScene {
            look: stage.look
            follow: stage.dragged
        }

        StageRunner {
            overdrive: Look.level(stage.controls, "overdrive")
            follow: stage.dragged
            gate: stage.gate
        }

        Repeater {
            model: [["warm", Theme.warning], ["cool", Theme.accent], ["red", Theme.danger], ["green", Theme.success], ["dim", Qt.alpha(Theme.shadow, 1)], ["flat", Theme.inkFaint], ["crushed", Qt.alpha(Theme.shadow, 1)]]

            delegate: StageLayer {
                required property var modelData

                tint: modelData[1]
                amount: stage.look[modelData[0]]
                follow: stage.dragged
            }
        }

        StageOverlay {
            crosshair: stage.controls.crosshair?.value === true
            counter: stage.controls.frameCounter?.value ?? "off"
            rate: stage.mode ? Math.round(stage.mode.refreshRate) : 0
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTrId("display.monitorStage.notYourScreen")
        font.family: Theme.font
        font.pixelSize: Theme.fs(10)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
