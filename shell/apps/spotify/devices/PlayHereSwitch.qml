// The drawer's "Always play on Isla" row: a switch for Spotify.playHere, moved here from the player.
import QtQuick
import qs.apps.spotify
import qs.services.state

Item {
    id: row

    readonly property bool on: Spotify.playHere

    height: 52
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Always play on " + Spotify.deviceName
    Accessible.checkable: true
    Accessible.checked: on

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: mouse.containsMouse ? Theme.fill : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    Column {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: track.x - x - 12

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: "Always play on " + Spotify.deviceName
            font.family: Theme.font
            font.pixelSize: 14
            lineHeight: 18
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: "When you press play with no device active"
            font.family: Theme.font
            font.pixelSize: 13
            lineHeight: 16
            lineHeightMode: Text.FixedHeight
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }

    Rectangle {
        id: track

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 20
        radius: 10
        color: row.on ? Theme.accent : Theme.fillHover

        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }

        Rectangle {
            x: row.on ? 18 : 2
            y: 2
            width: 16
            height: 16
            radius: 8
            color: row.on ? "#ffffff" : Theme.inkDim

            Behavior on x {
                enabled: !Theme.reducedMotion

                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutBack
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 160
                }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Spotify.setPlayHere(!row.on)
    }
}
