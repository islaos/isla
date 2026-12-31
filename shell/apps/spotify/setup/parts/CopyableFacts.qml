pragma ComponentBehavior: Bound
// Setup values the Spotify dashboard and the client id file need, each row click-to-copy.
import QtQuick
import Quickshell
import qs.apps.spotify
import qs.services.state
import qs.ui

Rectangle {
    id: box

    property string copied: ""

    function copy(text) {
        Quickshell.clipboardText = text;
        copied = text;
        copiedTimer.restart();
    }

    height: facts.implicitHeight + 8
    radius: 14
    color: Theme.raised

    Timer {
        id: copiedTimer

        interval: 1600
        onTriggered: box.copied = ""
    }

    Column {
        id: facts

        y: 4
        width: parent.width

        Repeater {
            model: [
                {
                    label: qsTrId("spotify.copyableFacts.redirectUri"),
                    value: Spotify.redirectUri
                },
                {
                    label: qsTrId("spotify.copyableFacts.clientIdFile"),
                    value: Spotify.configPath.replace(Quickshell.env("HOME"), "~") // i18n: not text
                }
            ]

            delegate: Item {
                id: fact

                required property var modelData

                width: facts.width
                height: 32

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    radius: 11
                    color: Theme.fillHover
                    opacity: factMouse.containsMouse ? 1 : 0
                }
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: fact.modelData.label
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
                Text {
                    x: 108
                    width: parent.width - x - 64
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideMiddle
                    text: fact.modelData.value
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                CopyBadge {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    copied: box.copied === fact.modelData.value
                }
                MouseArea {
                    id: factMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: box.copy(fact.modelData.value)
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTrId("spotify.copyableFacts.copy").arg(fact.modelData.label)
                }
            }
        }
    }
}
