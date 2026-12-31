// The right edge of a notice row: the app over its time, or Reply while the row is lit.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

// Both the app and the time give way to Reply (a BannerButton) on hover or
// keyboard focus of a row its app can answer.
Item {
    id: part

    required property var row
    readonly property bool replyShown: row.canReply && row.lit && !row.replying
    // The left edge of the text on the right, for the row's text to stop short of.
    readonly property real edge: side.x
    readonly property bool buttonHovered: hover.hovered

    anchors.fill: parent

    Column {
        id: side

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 10
        width: Math.max(appName.implicitWidth, time.implicitWidth, part.replyShown ? replyButton.width : 0)
        spacing: 2
        opacity: part.replyShown ? 0 : 1

        Text {
            id: appName

            anchors.right: parent.right
            text: part.row.app
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            id: time

            anchors.right: parent.right
            text: part.row.when()
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    BannerButton {
        id: replyButton

        readonly property bool containsMouse: hover.hovered

        anchors.right: parent.right
        anchors.rightMargin: 11
        y: 11
        width: 108
        visible: part.replyShown
        text: qsTrId("notifications.noticeSide.reply")
        glyph: Theme.glyph.reply
        onClicked: part.row.replyRequested()

        HoverHandler {
            id: hover
        }
    }
}
