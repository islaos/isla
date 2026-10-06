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
                { label: "Redirect URI", value: Spotify.redirectUri },
                { label: "Client ID file", value: Spotify.configPath.replace(Quickshell.env("HOME"), "~") }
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
                Row {
                    id: copyState

                    readonly property bool copied: box.copied === fact.modelData.value

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    onCopiedChanged: if (copied && !Theme.reducedMotion) pop.restart()

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: copyState.copied
                        size: 12
                        color: Theme.accent
                        text: Icons.check
                    }
                    Text {
                        id: copyLabel

                        anchors.verticalCenter: parent.verticalCenter
                        text: copyState.copied ? "Copied" : "Copy"
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: copyState.copied ? Theme.accent : Theme.inkFaint
                        renderType: Theme.textRendering
                        transform: Translate {
                            id: lift
                        }
                    }

                    ParallelAnimation {
                        id: pop

                        NumberAnimation {
                            target: copyLabel
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 220
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: lift
                            property: "y"
                            from: 4
                            to: 0
                            duration: 220
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                MouseArea {
                    id: factMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: box.copy(fact.modelData.value)
                    Accessible.role: Accessible.Button
                    Accessible.name: "Copy " + fact.modelData.label
                }
            }
        }
    }
}
