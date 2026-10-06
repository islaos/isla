// Início's upper layer: the expanded composition (the user's modules) or the workspace flash (strip and clock).
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// `form` "flash": WorkspaceStrip and the clock, padding 0 16 0 8, gap 14.
// `form` "expanded": the user's modules (IslaState.expandWith) in order,
// 10 px apart with 3 px dot separators, padding 0 16. Switching between the
// two crossfades in place.
Item {
    id: upper

    property string form: "expanded"
    property var monitor: null

    readonly property Item shown: form === "flash" ? flash : expanded

    implicitWidth: shown.implicitWidth
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    Row {
        id: flash

        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 8
        rightPadding: 16
        spacing: 14
        opacity: upper.form === "flash" ? 1 : 0
        visible: opacity > 0.001

        WorkspaceStrip {
            anchors.verticalCenter: parent.verticalCenter
            monitor: upper.monitor
        }

        Clock12 {}

        Behavior on opacity {
            NumberAnimation {
                duration: 220
            }
        }
    }

    Row {
        id: expanded

        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 16
        rightPadding: 16
        spacing: 10
        opacity: upper.form === "expanded" ? 1 : 0
        visible: opacity > 0.001

        Clock12 {}

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            visible: Weather.ready

            Glyph {
                size: 15
                color: Theme.inkDim
                text: Weather.glyph
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.temperatureLabel
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 220
            }
        }
    }

    component Clock12: Text {
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        text: Clock.time
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
        color: Theme.ink
        renderType: Text.NativeRendering
    }
}
