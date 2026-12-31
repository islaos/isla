// One Spotify Connect device in the drawer: icon disc, name and state, volume and check when active, a spinner while moving playback there.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.ui.motion

Item {
    id: row

    // { id, name, type, volume, supportsVolume, isActive, isRestricted }
    required property var device
    // This machine's Connect device (spotifyd).
    property bool here: false
    property bool selected: false
    // Selected with the keyboard: the selected surface (text one level up)
    // instead of the hover fill.
    property bool byKeyboard: false
    // A transfer is in flight to this row; `anyBusy` to any row.
    property bool busy: false
    property bool anyBusy: false

    readonly property bool active: device.isActive
    readonly property bool lit: selected && byKeyboard
    readonly property string sub: device.isRestricted ? qsTrId("spotify.deviceRow.cantBeControlled") : active ? (here ? qsTrId("spotify.deviceRow.playingHere") : qsTrId("spotify.deviceRow.playingNow")) : busy ? qsTrId("spotify.deviceRow.connecting") : here ? qsTrId("spotify.deviceRow.thisComputer") : ({
            Smartphone: qsTrId("spotify.deviceRow.phone"),
            Speaker: qsTrId("spotify.deviceRow.speaker"),
            TV: qsTrId("spotify.deviceRow.tv"),
            Computer: qsTrId("spotify.deviceRow.computer")
        })[device.type] || device.type

    signal picked
    signal hovered

    height: 52
    opacity: device.isRestricted ? 0.45 : 1
    Accessible.role: Accessible.Button
    Accessible.name: device.name + ", " + sub

    // The hover fill and the keyboard's selected surface as two layers, so
    // neither fade passes through a darker colour than its ends.
    HoverFill {
        anchors.fill: parent
        radius: 14
        color: Theme.fillHover
        on: row.selected && !row.byKeyboard
    }
    HoverFill {
        anchors.fill: parent
        radius: 14
        color: Theme.selected
        on: row.lit
    }

    DeviceDisc {
        active: row.active
        type: row.device.type
    }

    Column {
        x: 54
        anchors.verticalCenter: parent.verticalCenter
        width: side.x - x - 12
        // Qt's line boxes are taller than CSS 18/16: pull the sub up to the mock's 17 px baseline gap.
        spacing: -3

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.device.name
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: row.active ? Font.Bold : Font.Normal
            color: row.active ? Theme.accent : Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: row.sub
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: row.lit ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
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
            text: row.device.supportsVolume ? row.device.volume + "%" : qsTrId("spotify.deviceRow.fixedVolume")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: row.lit ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.active && !row.anyBusy
            size: 18
            color: Theme.accent
            text: Icons.check
        }
    }

    MotionArea {
        anchors.fill: parent
        cursorShape: row.device.isRestricted ? Qt.ArrowCursor : Qt.PointingHandCursor
        onMoved: row.hovered()
        onClicked: row.picked()
    }
}
