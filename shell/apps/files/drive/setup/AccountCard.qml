// One Google account to back up to: its name, free space, and the share this backup will take.
import QtQuick
import qs.apps.files
import qs.apps.files.drive
import qs.services.state
import qs.ui.motion

Rectangle {
    id: card

    // A `cloud` place.
    required property var place
    // Bytes this backup will take (0 while unknown).
    property real need: 0
    property bool selected: false
    readonly property real total: place.total || 0
    readonly property real usedShare: total > 0 ? Math.min(1, (total - (place.free || 0)) / total) : 0
    readonly property real needShare: total > 0 ? Math.min(1 - usedShare, need / total) : 0
    readonly property bool short: total > 0 && need > (place.free || 0)
    readonly property bool signedOut: place.state === "signedOut"

    signal clicked

    implicitHeight: 78
    radius: 14
    color: selected ? Theme.accentTint : Theme.fill
    border.width: selected ? 2 : 0
    border.color: Theme.accent

    HoverFill {
        color: Theme.fillHover
        under: Theme.fill
        radius: parent.radius
        on: mouse.containsMouse && !card.selected
    }

    Avatar {
        id: avatar

        x: 12
        y: 12
        label: card.place.name
        remote: card.place.device
        off: card.signedOut
        size: 20
    }
    Text {
        anchors.left: avatar.right
        anchors.leftMargin: 8
        anchors.right: free.left
        anchors.rightMargin: 8
        anchors.verticalCenter: avatar.verticalCenter
        text: card.place.name
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        id: free

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: avatar.verticalCenter
        text: card.total > 0 ? qsTrId("files.accountCard.free").arg(Files.formatSize(card.place.free)) : ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Rectangle {
        id: track

        x: 12
        y: 40
        width: parent.width - 24
        height: 5
        radius: 2.5
        color: Theme.fillHover
        clip: true

        Rectangle {
            width: track.width * card.usedShare
            height: parent.height
            color: Theme.inkDim
        }
        Rectangle {
            x: track.width * card.usedShare
            width: Math.max(card.need > 0 ? 2 : 0, track.width * card.needShare)
            height: parent.height
            color: card.short ? Theme.danger : Theme.accent
        }
    }

    Text {
        x: 12
        anchors.top: track.bottom
        anchors.topMargin: 8
        width: parent.width - 24
        text: card.signedOut ? qsTrId("files.accountCard.signedOut") : (card.short ? qsTrId("files.accountCard.notEnoughSpaceForThis") : (card.place.used !== undefined ? qsTrId("files.accountCard.driveUses").arg(Files.formatSize(card.place.used)) : ""))
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: card.signedOut || card.short ? Theme.danger : Theme.inkFaint
        renderType: Theme.textRendering
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
