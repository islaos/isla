// A web app's page failed to load (offline, DNS): says so and offers a retry instead of Chromium's error page.
import QtQuick
import qs.services.state

Rectangle {
    id: card

    // The app's name, as the title says it.
    property string appName
    signal retry

    color: Theme.pill

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 360)
        spacing: 10

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: card.appName + " didn\u2019t load"
            font.family: Theme.font
            font.pixelSize: 17
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "Check the internet connection, then try again."
            font.family: Theme.font
            font.pixelSize: 13
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
        Item {
            width: parent.width
            height: 34 + 8

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: retryLabel.implicitWidth + 32
                height: 34
                radius: height / 2
                color: Theme.accent
                scale: retryMouse.pressed ? 0.96 : 1
                border.width: retryMouse.activeFocus ? 2 : 0
                border.color: Theme.ink
                Accessible.role: Accessible.Button
                Accessible.name: retryLabel.text

                Text {
                    id: retryLabel

                    anchors.centerIn: parent
                    text: "Try again"
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.inkOnAccent
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: retryMouse

                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    activeFocusOnTab: true
                    onClicked: card.retry()
                    Keys.onReturnPressed: card.retry()
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 140
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }
}
