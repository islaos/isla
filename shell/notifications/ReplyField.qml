// A reply composer for one notification: Enter sends, Shift+Enter breaks the line, Esc cancels; shows sending, sent and failed.
import QtQuick
import qs.notifications.notice
import qs.services.state
import qs.ui
import qs.ui.scroll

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
    property string placeholder: "Reply"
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
        input.forceActiveFocus();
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
        color: input.activeFocus ? Theme.fillHover : Theme.fill
        border.width: field.status === "failed" ? 1 : 0
        border.color: Theme.danger
    }

    Flickable {
        id: scroller

        x: Math.round(14 * field.k)
        y: field.padY
        width: statusLabel.x - x - Math.round(8 * field.k)
        height: field.height - 2 * field.padY
        contentWidth: width
        contentHeight: input.contentHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        TextEdit {
            id: input

            width: scroller.width
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            readOnly: field.status === "sending" || field.status === "sent"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13 * field.k)
            color: Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
            }
            Accessible.name: field.placeholder

            onTextChanged: {
                if (field.status === "failed")
                    field.status = "editing";
            }
            // Keeps the caret in view once the text outgrows maxLines.
            onCursorRectangleChanged: {
                const r = cursorRectangle;
                if (r.y < scroller.contentY)
                    scroller.contentY = r.y;
                else if (r.y + r.height > scroller.contentY + scroller.height)
                    scroller.contentY = r.y + r.height - scroller.height;
            }

            Keys.onPressed: event => {
                const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
                if (event.key === Qt.Key_Escape)
                    field.cancelled();
                else if (enter && !(event.modifiers & Qt.ShiftModifier))
                    field.send();
                else
                    return;
                event.accepted = true;
            }

            Text {
                visible: input.text === ""
                text: field.placeholder
                font: input.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        EdgeScroll {}
    }

    Text {
        id: statusLabel

        anchors.right: sendButton.left
        anchors.rightMargin: text === "" ? 0 : Math.round(8 * field.k)
        anchors.verticalCenter: sendButton.verticalCenter
        text: ({
                sending: "Sending",
                sent: "Sent",
                failed: "Not sent"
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
        label: field.status === "failed" ? "Try again" : "Send reply"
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
            onRunningChanged: if (!running) sendButton.rotation = 0
        }
    }

    Timer {
        id: linger

        interval: 700
        onTriggered: field.sent()
    }
}
