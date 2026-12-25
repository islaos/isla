pragma ComponentBehavior: Bound

// Notification banner view: the island opens into one notification with its actions and the reply field.
import QtQuick
import qs.notifications.banner
import qs.notifications.notice
import qs.pill
import qs.services.state
import qs.ui

// The deck's "notification" screen (gestures SPEC 2.2), opened by a click
// on a notification glance, its ear, a Pending row or Reply: the
// pill grows into a banner with the sender's picture, the summary, two
// lines of body and its actions, until Esc, a click outside or an action
// closes it. One its app can answer (NotificationCenter.replyTarget) has
// Reply, which turns the actions into a ReplyField (focused at once
// when opened from the quick actions); the banner closes once the reply
// is sent. At 100% notification size it is 440 wide, padding 14, radius
// 30, the picture 40 and 12 from the text, lines of 17 and a 30 tall
// action row 10 under them; every metric is multiplied by k (Theme.notice).
Activity {
    id: banner

    // This island's Deck: the open entry carries the notification.
    required property var deck
    required property string screenName

    // Last opened notification, kept while the banner fades out so the
    // content does not blank under the closing pill.
    property var n: null
    readonly property var buttons: NotificationCenter.buttonsFor(n)
    readonly property bool canReply: NoticeReplies.replyTarget(n) !== ""
    readonly property bool hasActions: buttons.length > 0 || canReply
    property bool replying: false
    readonly property real k: Theme.notice
    readonly property int pad: Math.round(14 * k)
    readonly property int gap: Math.round(10 * k)
    // One text line: the title's box and each body line.
    readonly property int line: Math.round(17 * Theme.text * k)

    name: "notification" // i18n: not text
    priority: 90
    wanted: deck.openView === "notification"
    keyboard: true
    radius: Math.round(30 * k)
    implicitWidth: Math.round(440 * k)
    implicitHeight: content.wantedHeight

    function startReply() {
        content.clearReply();
        replying = true;
        content.focusReply();
    }

    // Done with it: the island closes back to the glance under it.
    function finish() {
        replying = false;
        deck.close("action");
    }

    onDismissRequested: finish()
    onShownChanged: if (shown && !replying)
        forceActiveFocus()
    // Esc: back to where it opened from (the panel, when its chip did).
    Keys.onEscapePressed: {
        replying = false;
        deck.close("esc");
    }

    Connections {
        target: banner.deck

        function onOpened(view) {
            const e = banner.deck.openEntry;
            if (view !== "notification" || !e || !e.data)
                return;
            // Another one replacing the one on screen cross-fades in place.
            if (banner.n !== null && banner.shown && banner.n !== e.data.n)
                content.fade();
            banner.n = e.data.n;
            banner.replying = false;
            if (e.data.reply && banner.canReply)
                Qt.callLater(banner.startReply);
        }
    }

    HoverHandler {
        id: hover

        // Hidden, the banner still sits over the resting pill: it must
        // not take the pointer from what is drawn there.
        enabled: banner.shown
    }

    Reveal {
        id: reveal

        anchors.fill: parent
        shown: banner.shown
        delay: 90
        fromScale: 0.96

        BannerContent {
            id: content

            anchors.fill: parent
            note: banner.n
            k: banner.k
            pad: banner.pad
            gap: banner.gap
            line: banner.line
            buttons: banner.buttons
            canReply: banner.canReply
            hasActions: banner.hasActions
            replying: banner.replying
            hovered: hover.hovered
            onFinished: banner.finish()
            onReplyStarted: banner.startReply()
            onReplyCancelled: {
                banner.replying = false;
                banner.forceActiveFocus();
            }
        }
    }
}
