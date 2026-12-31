pragma ComponentBehavior: Bound

// The banner's action row: one button per notification action plus Reply, sharing the width.
import QtQuick
import qs.notifications
import qs.services.state
import qs.ui

Row {
    id: actions

    property real k: 1
    property var buttons: []
    property bool canReply: false
    readonly property real replyHeight: replyButton.height

    // An action button was pressed, or Reply.
    signal invoked(var action)
    signal replyClicked

    // Every button gets an equal share of the row.
    readonly property int slots: actions.buttons.length + (actions.canReply ? 1 : 0)
    readonly property real slotWidth: slots > 0 ? (width - spacing * (slots - 1)) / slots : width

    spacing: Math.round(6 * k)

    Repeater {
        model: actions.buttons

        delegate: BannerButton {
            required property var modelData

            k: actions.k
            width: actions.slotWidth
            text: modelData.text
            onClicked: actions.invoked(modelData)
        }
    }

    BannerButton {
        id: replyButton

        k: actions.k
        visible: actions.canReply
        width: actions.slotWidth
        text: qsTrId("notifications.bannerActions.reply")
        glyph: Theme.glyph.reply
        onClicked: actions.replyClicked()
    }
}
