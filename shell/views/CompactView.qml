import QtQuick
import qs.components
import qs.services

// Resting presentation. On the primary monitor it is Apple's compact layout:
// workspaces lead, status and time trail, and the two halves hug the ends of
// the pill with an empty middle. Elsewhere it is the minimal one: the time.
Item {
    id: compact

    required property var monitor
    property bool primary: true

    readonly property int pad: 12
    readonly property int middle: 56
    readonly property real contentWidth: primary
        ? leading.implicitWidth + trailing.implicitWidth + middle + 2 * pad
        : clockText.implicitWidth + 2 * pad + 8

    Loader {
        id: leading

        anchors.left: parent.left
        anchors.leftMargin: compact.pad - 2
        anchors.verticalCenter: parent.verticalCenter
        active: compact.primary
        sourceComponent: WorkspaceStrip {
            monitor: compact.monitor
        }
    }

    Row {
        id: trailing

        x: compact.primary ? parent.width - width - compact.pad - 2 : Math.round((parent.width - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            visible: compact.primary

            Glyph {
                size: 14
                color: SystemStatus.online ? Theme.inkDim : Theme.danger
                text: SystemStatus.networkGlyph
            }
            Glyph {
                size: 14
                color: Theme.inkDim
                text: SystemStatus.volumeGlyph
            }
            Glyph {
                size: 14
                visible: SystemStatus.bluetoothOn
                color: SystemStatus.bluetoothDevice ? Theme.accent : Theme.inkDim
                text: SystemStatus.bluetoothGlyph
            }
            Glyph {
                size: 13
                visible: SystemStatus.trayItems.length > 0
                color: SystemStatus.trayNeedsAttention ? Theme.accent : Theme.inkFaint
                text: Theme.glyph.tray
            }
        }

        Text {
            id: clockText

            anchors.verticalCenter: parent.verticalCenter
            text: Clock.time
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: Theme.ink
            renderType: Text.NativeRendering
        }
    }
}
