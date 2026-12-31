// The panel's network, volume and Bluetooth buttons into the Control center, each at its page.
import QtQuick
import qs.panel.hub
import qs.services.system
import qs.ui

// The compact pill's status trio, grown into buttons. `hovered` and
// `caption` name the button under the pointer, else the one with the
// hub's keyboard focus, for the header's caption; `focusIndex` is that
// focus (-1 none) and activate(i) presses button `i`, asking for its
// Control center page (`pageRequested`: "network", "sound",
// "bluetooth"); the panel opens it.
Row {
    id: trio

    property int focusIndex: -1
    readonly property int shownIndex: network.hovered ? 0 : volume.hovered ? 1 : bluetooth.hovered ? 2 : focusIndex
    readonly property bool hovered: shownIndex >= 0
    readonly property string caption: [qsTrId("panel.statusButtons.network").arg(SystemStatus.networkCaption), qsTrId("panel.statusButtons.volume").arg(SystemStatus.volumeLabel), SystemStatus.bluetoothLabel][shownIndex] ?? ""

    signal pageRequested(string page)

    function activate(i) {
        pageRequested(["network", "sound", "bluetooth"][i]);
    }

    spacing: 8

    CircleButton {
        id: network

        label: qsTrId("panel.statusButtons.network").arg(SystemStatus.networkLabel)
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

        label: qsTrId("panel.statusButtons.volume").arg(SystemStatus.volumeLabel)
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
        on: SystemStatus.bluetoothOn
        onClicked: trio.activate(2)

        HubRing {
            shown: trio.focusIndex === 2
            cornerRadius: bluetooth.width / 2
        }
    }
}
