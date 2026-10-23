// The panel's network, volume and Bluetooth buttons into Noctalia's control center.
import QtQuick
import qs.panel.hub
import qs.services.state
import qs.services.system
import qs.ui

// The compact pill's status trio, grown into buttons. `hovered` and
// `caption` name the button under the pointer for the header's caption;
// `focusIndex` is the one the hub's keyboard focus is on (-1 none) and
// activate(i) presses button `i`.
Row {
    id: trio

    property int focusIndex: -1
    readonly property bool hovered: network.hovered || volume.hovered || bluetooth.hovered
    readonly property string caption: network.hovered ? SystemStatus.networkLabel
        : volume.hovered ? "Volume " + SystemStatus.volumeLabel
        : bluetooth.hovered ? SystemStatus.bluetoothLabel
        : ""

    function activate(i) {
        IslaState.noctalia(["panel-toggle", "control-center", ["network", "audio", "bluetooth"][i]]);
    }

    spacing: 8

    CircleButton {
        id: network

        label: "Network: " + SystemStatus.networkLabel
        glyph: SystemStatus.networkGlyph
        on: SystemStatus.online
        onClicked: trio.activate(0)

        HubRing {
            shown: trio.focusIndex === 0
            cornerRadius: network.width / 2
        }
    }
    CircleButton {
        id: volume

        label: "Volume " + SystemStatus.volumeLabel
        glyph: SystemStatus.volumeGlyph
        level: SystemStatus.audioReady && !SystemStatus.muted ? SystemStatus.volume : -1
        onClicked: trio.activate(1)

        VolumeWheel {}
        HubRing {
            shown: trio.focusIndex === 1
            cornerRadius: volume.width / 2
        }
    }
    CircleButton {
        id: bluetooth

        label: SystemStatus.bluetoothLabel
        glyph: SystemStatus.bluetoothGlyph
        on: SystemStatus.bluetoothDevice !== null
        onClicked: trio.activate(2)

        HubRing {
            shown: trio.focusIndex === 2
            cornerRadius: bluetooth.width / 2
        }
    }
}
