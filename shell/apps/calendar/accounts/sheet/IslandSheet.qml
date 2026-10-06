// The island panel's sheet layer: dims the panel and holds the disconnect card over it, popping in.
import QtQuick
import qs.services.state

// Fills the panel. Open while `accountId` is set; a click on the dim area
// closes it like Cancelar.
Item {
    id: layer

    property string accountId: ""
    property real progress: accountId !== "" ? 1 : 0
    // The last account asked about, so the card keeps its text while it fades out.
    property string held: ""

    signal closed

    visible: progress > 0.01
    onAccountIdChanged: {
        if (accountId !== "")
            held = accountId;
    }
    z: 20

    Behavior on progress {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 34
        color: Theme.scrim
        opacity: layer.progress

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: layer.closed()
            onWheel: wheel => wheel.accepted = true
        }
    }

    DisconnectSheet {
        anchors.centerIn: parent
        width: parent.width - 28
        pad: 18
        accountId: layer.held
        opacity: layer.progress
        scale: 0.96 + 0.04 * layer.progress
        onClosed: layer.closed()
    }
}
