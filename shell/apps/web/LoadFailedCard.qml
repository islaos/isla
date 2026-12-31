// A web app's page failed to load (offline, DNS): says so and offers a retry instead of Chromium's error page.
import QtQuick
import qs.services.state

Rectangle {
    id: card

    // The app's name, as the title says it.
    property string appName
    // The page's zoom (WebFrame.webZoom): the card reads at the size of
    // the page it stands in for. Sizes stay whole pixels.
    property real zoom: 1

    signal retry

    function px(size) {
        return Math.round(size * zoom);
    }

    color: Theme.sheet

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - card.px(64), card.px(360))
        spacing: card.px(10)

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: qsTrId("web.loadFailedCard.didntLoad").arg(card.appName)
            font.family: Theme.font
            font.pixelSize: Theme.fs(card.px(17))
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTrId("web.loadFailedCard.checkTheInternetConnectionThen")
            font.family: Theme.font
            font.pixelSize: Theme.fs(card.px(13))
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Item {
            width: parent.width
            height: card.px(34 + 8)

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: retryLabel.implicitWidth + card.px(32)
                height: card.px(34)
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
                    text: qsTrId("web.loadFailedCard.tryAgain")
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(card.px(14))
                    font.weight: Font.Bold
                    color: Theme.inkOnAccent
                    renderType: Theme.textRendering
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
