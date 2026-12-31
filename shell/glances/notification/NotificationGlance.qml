// The notification glance: a new notification as a temporary row; a click opens its banner, right click its quick actions.
import QtQuick
import qs.glances.kit
import qs.notifications
import qs.notifications.notice
import qs.services.state

// Entries come from NotificationCenter.present ({ key: "notif:<id>", id:
// "notification", kind: "temp", data: { n } }). Its card is the banner
// (NotificationView), opened as the deck's "notification" screen.
GlanceDef {
    name: "notification" // i18n: not text
    label: qsTrId("glances.notificationGlance.notification")
    glyph: Theme.glyph.bell
    bubbleable: false
    hideable: false
    row: Component {
        NotificationRow {}
    }

    function notificationOf(entry) {
        return entry && entry.data ? entry.data.n : null;
    }

    function menuHead(entry) {
        const n = notificationOf(entry);
        if (!n)
            return {
                glyph: glyph,
                text: label
            };
        const who = NotificationCenter.summaryOf(n);
        return {
            glyph: glyph,
            text: "",
            bold: who,
            tail: who !== n.appName && n.appName ? ", " + n.appName : ""
        };
    }

    // SPEC 4.4: Reply (only when its app can answer it here), Mark as
    // read, Mute the app for 1 h.
    function actions(entry) {
        const n = notificationOf(entry);
        if (!n)
            return [];
        const rows = [];
        if (NoticeReplies.replyTarget(n) !== "")
            rows.push({
                label: qsTrId("glances.notificationGlance.reply"),
                glyph: Theme.glyph.reply,
                run: deck => NotificationCenter.show(deck, n, true)
            });
        rows.push({
            label: qsTrId("glances.notificationGlance.markAsRead"),
            glyph: String.fromCodePoint(0xF0139),
            run: () => NotificationCenter.markRead(n)
        });
        rows.push({
            label: n.appName ? qsTrId("glances.notificationGlance.muteFor1H").arg(n.appName) : qsTrId("glances.notificationGlance.muteTheAppFor1"),
            glyph: Theme.glyph.bellOff,
            keep: true,
            on: NoticeMute.isMuted(n),
            run: () => NoticeMute.mute(n, 3600000)
        });
        return rows;
    }

    function activate(deck, entry) {
        const n = notificationOf(entry);
        if (n)
            NotificationCenter.show(deck, n, false);
        return true;
    }
}
