// The drawer's "Always play on Isla" row: a switch for Spotify.playHere.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui.motion

Item {
    id: row

    readonly property bool on: Spotify.playHere

    height: 52
    Accessible.role: Accessible.CheckBox
    Accessible.name: qsTrId("spotify.playHereSwitch.alwaysPlayOn").arg(Spotify.deviceName)
    Accessible.checkable: true
    Accessible.checked: on

    HoverFill {
        anchors.fill: parent
        radius: 14
        color: Theme.fillHover
        on: mouse.containsMouse
    }

    Column {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: track.x - x - 12
        spacing: -4

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: qsTrId("spotify.playHereSwitch.alwaysPlayOn").arg(Spotify.deviceName)
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: qsTrId("spotify.playHereSwitch.whenYouPressPlayWith")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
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
        color: Theme.fillHover

        // The accent laid over the track, so the switch never fades
        // through a darker colour than both ends.
        HoverFill {
            anchors.fill: parent
            radius: parent.radius
            color: Theme.accent
            on: row.on
            duration: 160
        }

        Rectangle {
            x: row.on ? 18 : 2
            y: 2
            width: 16
            height: 16
            radius: 8
            color: row.on ? Theme.inkOnAccent : Theme.inkDim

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
