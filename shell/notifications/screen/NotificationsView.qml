pragma ComponentBehavior: Bound

// The notifications screen activity: Pending, then today's history, mark all read and Clear history (with Undo), the cleared note, and a back chevron to the panel.
import "../../services/i18n/fill.js" as Fill
import QtQuick
import qs.notifications.undo
import qs.control.parts
import qs.notifications
import qs.pill
import qs.services.island
import qs.services.state
import qs.ui

// Gestures SPEC 2.2 (mock `x_pending`): 420 wide, radius 34, padding 14
// 12 12, sections 10 apart. Opened from the panel's Notifications header
// or the Control center's Do not disturb chevron, the head has a chevron
// back there (DeckPanel's backLabel); from the Pending glance or
// the quick actions it has none. Up to four Pending (the rest counted
// on the foot), then up to three of today's others, then Mark all as
// read and Clear history, which clears at once and offers Undo in a toast
// for 5.6 s; with nothing left, the cleared note. A click on a row opens
// it and closes the island; Reply answers in place (the activity always
// holds the keyboard).
Activity {
    id: view

    required property var deck
    required property string screenName

    // The view the deck showed before this one opened, whether the head
    // goes back to the panel or the Control center, and its words.
    property string lastView: ""
    property bool fromPanel: false
    property bool fromHub: false
    readonly property string backLabel: fromHub ? deck.hub.backLabel : qsTrId("notifications.notificationsView.backToPanel")
    // The notification whose row shows its ReplyField.
    property var replying: null
    property var now: new Date()

    readonly property var pending: Pending.items
    readonly property var today: NotificationCenter.history.filter(n => NotificationCenter.arrivedAt(n).toDateString() === now.toDateString())
    readonly property var pendingShown: pending.slice(0, 4)
    readonly property var older: today.filter(n => !pending.includes(n)).slice(0, fromPanel ? 3 : 2)
    readonly property int more: pending.length - pendingShown.length
    readonly property bool cleared: NotificationCenter.history.length === 0 && pending.length === 0

    function subLine() {
        if (cleared)
            return qsTrId("notifications.notificationsView.allRead");
        const p = pending.length;
        const waiting = p === 0 ? qsTrId("notifications.notificationsView.nothingPending") : qsTrId("notifications.notificationsView.nPending", p);
        return Fill.fill(qsTrId("notifications.notificationsView.text"), [waiting, qsTrId("notifications.notificationsView.nToday", today.length)]);
    }

    function clearAll() {
        NotificationCenter.clearHistory(true);
        ToastBus.show(screenName, qsTrId("notifications.notificationsView.historyCleared"), qsTrId("notifications.notificationsView.undo"), NotificationCenter.clearing.undo);
    }

    function openRow(n) {
        Pending.remove(n);
        NotificationCenter.open(n);
        deck.close("action");
    }

    function closeReply(n) {
        if (replying === n)
            replying = null;
        keys.forceActiveFocus();
    }

    // The head's chevron: back where it came from (the deck's own back
    // when it opened from a view, else the panel it sat over).
    function goBack() {
        if (deck.fromPanel)
            deck.close("card");
        else
            deck.openScreen("panel");
    }

    name: "notifications" // i18n: not text
    priority: 50
    wanted: deck.openView === "notifications"
    keyboard: true
    radius: 34
    implicitWidth: 420
    implicitHeight: 14 + column.implicitHeight + 12
    onDismissRequested: deck.close("outside")
    onShownChanged: {
        replying = null;
        now = new Date();
        if (shown)
            keys.forceActiveFocus();
    }
    Component.onCompleted: lastView = deck.openView

    Connections {
        target: view.deck

        function onOpenViewChanged() {
            if (view.deck.openView === "notifications") {
                view.fromPanel = view.deck.fromPanel || view.lastView === "panel";
                view.fromHub = view.deck.fromPanel;
            }
            view.lastView = view.deck.openView;
        }
    }

    Timer {
        running: view.shown
        repeat: true
        interval: 30000
        onTriggered: view.now = new Date()
    }

    // A plain Item, not a FocusScope: focusing it must not hand the keys
    // back to a ReplyField that just closed. Esc from a row bubbles here.
    Item {
        id: keys

        anchors.fill: parent
        Keys.onEscapePressed: view.deck.pressEscape()

        NotificationsColumn {
            id: column

            view: view
        }
    }
}
