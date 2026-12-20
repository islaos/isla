// The shortcut chips on the left, the transport in the middle and the volume on the right (552 x 52).
// A Free account dims the transport and volume to 35% and disables them.
import QtQuick

Shifted {
    id: row

    property bool showKeys: false
    property bool premiumBlocked: false
    property bool live: true
    property real restingOpacity: 1
    readonly property alias shortcuts: shortcuts
    readonly property alias transport: transport
    readonly property alias volume: volume

    signal browse(string section)
    signal openLyrics

    width: 552
    height: 52
    opacity: progress * restingOpacity
    enabled: shown && live

    PlayerShortcuts {
        id: shortcuts

        anchors.verticalCenter: parent.verticalCenter
        showKeys: row.showKeys
        onBrowse: section => row.browse(section)
        onOpenLyrics: row.openLyrics()
    }

    TransportControls {
        id: transport

        anchors.centerIn: parent
        showKeys: row.showKeys
        opacity: row.premiumBlocked ? 0.35 : 1
        enabled: !row.premiumBlocked

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }

    VolumeControl {
        id: volume

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        showKeys: row.showKeys
        opacity: row.premiumBlocked ? 0.35 : 1
        enabled: !row.premiumBlocked
    }
}
