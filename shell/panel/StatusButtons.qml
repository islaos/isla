// The hover panel's network, volume and Bluetooth buttons into Noctalia's control center.
import QtQuick
import qs.services.state
import qs.services.system
import qs.ui

// The compact pill's status trio, grown into buttons. `hovered` and
// `caption` name the button under the pointer for the header's caption.
Row {
    readonly property bool hovered: network.hovered || volume.hovered || bluetooth.hovered
    readonly property string caption: network.hovered ? SystemStatus.networkLabel
        : volume.hovered ? "Volume " + SystemStatus.volumeLabel
        : bluetooth.hovered ? SystemStatus.bluetoothLabel
        : ""

    spacing: 8

    CircleButton {
        id: network

        label: "Network: " + SystemStatus.networkLabel
        glyph: SystemStatus.networkGlyph
        on: SystemStatus.online
        onClicked: IslaState.noctalia(["panel-toggle", "control-center", "network"])
    }
    CircleButton {
        id: volume

        label: "Volume " + SystemStatus.volumeLabel
        glyph: SystemStatus.volumeGlyph
        level: SystemStatus.audioReady && !SystemStatus.muted ? SystemStatus.volume : -1
        onClicked: IslaState.noctalia(["panel-toggle", "control-center", "audio"])

        VolumeWheel {}
    }
    CircleButton {
        id: bluetooth

        label: SystemStatus.bluetoothLabel
        glyph: SystemStatus.bluetoothGlyph
        on: SystemStatus.bluetoothDevice !== null
        onClicked: IslaState.noctalia(["panel-toggle", "control-center", "bluetooth"])
    }
}
