pragma ComponentBehavior: Bound
// The device drawer under the player (Ctrl+D, the device chip): Spotify Connect devices, transfer, and the Always play on Isla switch.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// Contract: SpotifyView places it under the player at full width (580) and
// grows the island by `contentHeight` while `open`; keys go through
// handleKey() first while open; closeRequested() asks to fold it. The card
// is 560 wide at x 10, radius 20: head 32, rows 52 (or the empty note 76),
// separator 9, the switch 52, then 12 to the island's edge.
Item {
    id: drawer

    property bool open: false
    readonly property var devices: Spotify.devices
    readonly property real cardHeight: 32 + (devices.length > 0 ? devices.length * 52 : 76) + 9 + 52 + 6
    readonly property real contentHeight: open ? cardHeight + 6 : 0
    // The row under the pointer or picked with Up/Down; -1 for none.
    property int selected: -1
    property bool byKeyboard: false

    signal closeRequested

    function pick(index) {
        const d = devices[index];
        if (d && !d.isRestricted && !d.isActive)
            Spotify.transfer(d.id);
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            selected = Math.max(0, Math.min(devices.length - 1, selected + (event.key === Qt.Key_Down ? 1 : -1)));
            byKeyboard = true;
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && selected >= 0) {
            pick(selected);
            return true;
        }
        if (event.key === Qt.Key_Escape) {
            drawer.closeRequested();
            return true;
        }
        return false;
    }

    onOpenChanged: {
        if (open) {
            selected = -1;
            byKeyboard = false;
            Spotify.refreshDevices();
        }
    }

    // Devices come and go (spotifyd starting, a phone waking): poll while open.
    Timer {
        interval: 2000
        repeat: true
        running: drawer.open
        onTriggered: Spotify.refreshDevices()
    }

    Reveal {
        shown: drawer.open
        delay: 40
        fromScale: 0.97
        x: 10
        width: drawer.width - 20
        height: drawer.cardHeight
        transformOrigin: Item.Top

        Rectangle {
            anchors.fill: parent
            radius: 20
            color: Theme.fill
        }

        Column {
            x: 6
            width: parent.width - 12

            Item {
                width: parent.width
                height: 32

                Text {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Play on"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: Font.Bold
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Spotify Connect"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }

            Repeater {
                model: drawer.devices

                delegate: DeviceRow {
                    required property int index
                    required property var modelData

                    device: modelData
                    width: parent.width
                    here: device.name === Spotify.deviceName
                    selected: drawer.selected === index
                    byKeyboard: drawer.byKeyboard
                    busy: Spotify.transferringId === device.id
                    anyBusy: Spotify.transferringId !== ""
                    onHovered: {
                        drawer.selected = index;
                        drawer.byKeyboard = false;
                    }
                    onPicked: drawer.pick(index)
                }
            }

            NoDevices {
                width: parent.width
                visible: drawer.devices.length === 0
            }

            Item {
                x: 8
                width: parent.width - 16
                height: 9

                Rectangle {
                    y: 4
                    width: parent.width
                    height: 1
                    color: Qt.alpha(Theme.ink, 0.08)
                }
            }

            PlayHereSwitch {
                width: parent.width
            }
        }
    }
}
