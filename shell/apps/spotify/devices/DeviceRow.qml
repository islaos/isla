// One Spotify Connect device in the drawer: icon disc, name and state, volume and check when active, a spinner while moving playback there.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

Item {
    id: row

    // { id, name, type, volume, supportsVolume, isActive, isRestricted }
    required property var device
    // This machine's Connect device (spotifyd).
    property bool here: false
    property bool selected: false
    // Selected with the keyboard: accent tint instead of the hover fill.
    property bool byKeyboard: false
    // A transfer is in flight to this row; `anyBusy` to any row.
    property bool busy: false
    property bool anyBusy: false

    readonly property bool active: device.isActive
    readonly property string sub: device.isRestricted ? "Can\u2019t be controlled"
        : active ? (here ? "Playing here" : "Playing now")
        : busy ? "Connecting\u2026"
        : here ? "This computer"
        : ({ Smartphone: "Phone", Speaker: "Speaker", TV: "TV", Computer: "Computer" })[device.type] || device.type

    signal picked
    signal hovered

    height: 52
    opacity: device.isRestricted ? 0.45 : 1
    Accessible.role: Accessible.Button
    Accessible.name: device.name + ", " + sub

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: !row.selected ? "transparent" : row.byKeyboard ? Theme.accentTint : Theme.fill

        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: row.active ? Theme.accent : Theme.fill

        Behavior on color {
            ColorAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Glyph {
            anchors.centerIn: parent
            size: 17
            color: row.active ? Theme.onAccent : Theme.ink
            text: row.device.type === "TV" ? Icons.television : Icons.forDevice(row.device.type)
        }
    }

    Column {
        x: 54
        anchors.verticalCenter: parent.verticalCenter
        width: side.x - x - 12
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.device.name
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: row.active ? Font.Bold : Font.Normal
            lineHeight: 18
            lineHeightMode: Text.FixedHeight
            color: row.active ? Theme.accent : Theme.ink
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.sub
            font.family: Theme.font
            font.pixelSize: 13
            lineHeight: 16
            lineHeightMode: Text.FixedHeight
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }

    Row {
        id: side

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Spinner {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.busy
            size: 18
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.active && !row.busy
            text: row.device.supportsVolume ? row.device.volume + "%" : "Fixed volume"
            font.family: Theme.font
            font.pixelSize: 12
            font.features: { "tnum": 1 }
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.active && !row.anyBusy
            size: 18
            color: Theme.accent
            text: Icons.check
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: row.device.isRestricted ? Qt.ArrowCursor : Qt.PointingHandCursor
        onPositionChanged: row.hovered()
        onEntered: row.hovered()
        onClicked: row.picked()
    }
}
