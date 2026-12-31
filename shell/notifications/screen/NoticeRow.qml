// One notification on the notifications screen: picture, summary, body, app and time; a click opens it, Reply answers in place.
import QtQuick
import qs.notifications.screen.row
import qs.notifications
import qs.notifications.notice
import qs.services.state
import qs.ui

// 52 tall on the raised group, radius 18 (gestures mock `.x-pitem`): the picture
// 36 at x 8, summary 13 bold and body 12 dim, the app 12 dim over the
// relative time 11 faint at the right. One its app can answer
// (NotificationCenter.replyTarget) shows Reply on hover or keyboard
// focus; the row then grows a ReplyField under the text. Keys: Enter opens,
// R answers, Delete dismisses.
Item {
    id: row

    required property var n
    // For the relative time; the screen bumps it every half minute.
    property var now: new Date()
    // Earlier rows sit a step back: their summary in dim ink.
    property bool faded: false
    // The screen says which row shows its ReplyField.
    property bool replying: false

    readonly property bool canReply: NoticeReplies.replyTarget(n) !== ""
    readonly property bool lit: mouse.containsMouse || side.buttonHovered || activeFocus
    readonly property int textX: 8 + 36 + 12
    // The sender may close it while the list still holds the row.
    readonly property string summary: NotificationCenter.summaryOf(n)
    readonly property string body: NotificationCenter.bodyOf(n).replace(/\s+/g, " ")
    readonly property string app: n ? n.appName : ""

    signal openRequested
    signal replyRequested
    signal replyClosed

    implicitHeight: 52 + (replying ? field.implicitHeight + 10 : 0)
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: summary + ": " + body

    Keys.onReturnPressed: openRequested()
    Keys.onEnterPressed: openRequested()
    Keys.onDeletePressed: NotificationCenter.dismiss(n)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_R && canReply) {
            replyRequested();
            event.accepted = true;
        }
    }

    onReplyingChanged: {
        if (!replying)
            return;
        field.clear();
        field.focusInput();
    }

    // "now", "5 min ago", else the time it arrived.
    function when() {
        if (!n)
            return "";
        const at = NotificationCenter.arrivedAt(n);
        const min = Math.floor((now - at) / 60000);
        if (min < 1)
            return qsTrId("notifications.noticeRow.now");
        if (min < 60)
            return qsTrId("notifications.noticeRow.minAgo").arg(min);
        return Qt.formatTime(at, "HH:mm"); // i18n: not text
    }

    Rectangle {
        anchors.fill: parent
        radius: 18
        // Lit: one fill step over the raised row.
        color: row.lit ? Qt.tint(Theme.raised, Theme.fill) : Theme.raised

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 20
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: row.activeFocus
    }

    SenderAvatar {
        x: 8
        y: 8
        size: 36
        note: row.n
    }

    NoticeText {
        x: row.textX
        y: 10
        edge: side.edge
        summary: row.summary
        body: row.body
        faded: row.faded && !row.lit && !row.replying
    }

    MouseArea {
        id: mouse

        width: parent.width
        height: 52
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton)
                NotificationCenter.dismiss(row.n);
            else
                row.openRequested();
        }
    }

    // The app over the time; Reply takes its place while lit.
    NoticeSide {
        id: side

        row: row
    }

    ReplyField {
        id: field

        x: row.textX
        y: 52
        width: row.width - x - 12
        visible: row.replying
        notification: row.n
        placeholder: qsTrId("notifications.noticeRow.reply")
        onCancelled: row.replyClosed()
        onSent: {
            NotificationCenter.dismiss(row.n);
            row.replyClosed();
        }
    }
}
