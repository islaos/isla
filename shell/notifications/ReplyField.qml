// A reply composer for one notification: Enter sends, Shift+Enter breaks the line, Esc cancels; shows sending, sent and failed.
import QtQuick
import qs.notifications.notice
import qs.services.state
import qs.notifications.banner
import qs.ui

// The reply to `notification` (one with a NoticeReplies.replyTarget),
// sent through NoticeReplies.reply. One line that grows to
// `maxLines` as the text wraps or breaks. The send button turns into a
// spinner while sending, a check once sent, a retry after a failure (the
// text stays, so Enter tries again). `sent` fires a moment after the check
// shows, for the host to close; `cancelled` on Esc. The host gives it the
// keyboard (an Activity with `keyboard`) and calls focusInput(). At k 1
// (the banner passes Theme.notice) one line is 36 tall, the text 13 at 14
// in, the send button 26.
Item {
    id: field

    property var notification: null
    property string placeholder: qsTrId("notifications.replyField.reply")
    // Size multiplier: the sizes in the comment above are at 1.
    property real k: 1
    readonly property int maxLines: 4
    // "editing", "sending", "sent" or "failed"; read only.
    property string status: "editing"

    // Bumped by clear(), so a reply still in flight reports to no one.
    property int attempt: 0
    readonly property bool ready: input.text.trim() !== "" && status !== "sending" && status !== "sent"
    readonly property int lineBox: Math.round(36 * k)
    readonly property int padY: Math.round((lineBox - metrics.lineSpacing) / 2)

    signal sent
    signal cancelled

    implicitHeight: Math.round(Math.min(Math.max(input.contentHeight, metrics.lineSpacing), metrics.lineSpacing * maxLines)) + 2 * padY

    function focusInput() {
        input.focusInput();
    }

    function clear() {
        attempt++;
        linger.stop();
        status = "editing";
        input.text = "";
    }

    function send() {
        if (!ready)
            return;
        const mine = ++attempt;
        status = "sending";
        NoticeReplies.reply(notification, input.text, ok => {
            if (mine !== field.attempt)
                return;
            field.status = ok ? "sent" : "failed";
            if (ok)
                linger.start();
        });
    }

    FontMetrics {
        id: metrics

        font: input.font
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.min(Math.round(18 * field.k), height / 2)
        color: input.focused ? Theme.fillHover : Theme.fill
        border.width: field.status === "failed" ? 1 : 0
        border.color: Theme.danger
    }

    ReplyInput {
        id: input

        x: Math.round(14 * field.k)
        y: field.padY
        width: statusLabel.x - x - Math.round(8 * field.k)
        height: field.height - 2 * field.padY
        k: field.k
        placeholder: field.placeholder
        readOnly: field.status === "sending" || field.status === "sent"
        onEdited: {
            if (field.status === "failed")
                field.status = "editing";
        }
        onSubmitted: field.send()
        onCancelled: field.cancelled()
    }

    Text {
        id: statusLabel

        anchors.right: sendButton.left
        anchors.rightMargin: text === "" ? 0 : Math.round(8 * field.k)
        anchors.verticalCenter: sendButton.verticalCenter
        text: ({
                sending: qsTrId("notifications.replyField.sending"),
                sent: qsTrId("notifications.replyField.sent"),
                failed: qsTrId("notifications.replyField.notSent")
            })[field.status] ?? ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(12 * field.k)
        font.weight: Font.Bold
        color: field.status === "failed" ? Theme.danger : Theme.inkDim
        renderType: Theme.textRendering
    }

    CircleButton {
        id: sendButton

        anchors.right: parent.right
        anchors.rightMargin: Math.round(5 * field.k)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round((field.lineBox - diameter) / 2)
        diameter: Math.round(26 * field.k)
        glyphSize: Math.round(14 * field.k)
        label: field.status === "failed" ? qsTrId("notifications.replyField.tryAgain") : qsTrId("notifications.replyField.sendReply")
        on: field.ready || field.status === "sent"
        available: field.ready || field.status !== "editing"
        glyph: ({
                sending: "",
                sent: Theme.glyph.check,
                failed: Theme.glyph.reload
            })[field.status] ?? Theme.glyph.send
        level: field.status === "sending" ? 0.3 : -1
        onClicked: field.send()

        RotationAnimator on rotation {
            running: field.status === "sending"
            from: 0
            to: 360
            duration: 900
            loops: Animation.Infinite
            onRunningChanged: if (!running)
                sendButton.rotation = 0
        }
    }

    Timer {
        id: linger

        interval: 700
        onTriggered: field.sent()
    }
}
